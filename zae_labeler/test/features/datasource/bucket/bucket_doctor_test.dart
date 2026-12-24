import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zae_labeler/src/features/datasource/application/bucket_doctor.dart';
import 'package:zae_labeler/src/features/datasource/domain/bucket_ref.dart';

String s3List(List<(String, int)> items, {String? next}) =>
    '<?xml version="1.0"?><ListBucketResult>'
    '${items.map((e) => '<Contents><Key>${e.$1}</Key><Size>${e.$2}</Size></Contents>').join()}'
    '<IsTruncated>${next != null}</IsTruncated>${next == null ? '' : '<NextContinuationToken>$next</NextContinuationToken>'}'
    '</ListBucketResult>';

Future<DoctorReport> runDoctor(BucketDoctor d, DoctorTarget t) => d.run(t).last;

void main() {
  final now = DateTime.utc(2026, 12, 20);

  test('S3 공개 버킷: 여러 쪽 목록 → 형식 확인 → 가장 작은 파일 내려받기', () async {
    final gets = <String>[];
    final client = MockClient((req) async {
      gets.add(req.url.toString());
      if (req.url.queryParameters['list-type'] == '2') {
        return req.url.queryParameters['continuation-token'] == null
            ? http.Response(s3List([('img/', 0), ('img/a&amp;b.png', 300), ('img/notes.docx', 10)], next: 'T2'), 200)
            : http.Response(s3List([('img/c.jpg', 100)]), 200);
      }
      return http.Response('ok', 200);
    });
    final d = BucketDoctor(client: client, probe: (_) async => true, now: () => now);
    final steps = await d.run(BucketTarget(parseBucketAddress('s3://my-data/img/')!)).toList();
    expect(steps.first.done, isFalse);
    final r = steps.last;
    expect(r.ready, isTrue);
    expect(r.of(DoctorStep.list).count, 3);
    expect(r.of(DoctorStep.files).state, CheckState.warn);
    expect(r.of(DoctorStep.files).problem, DoctorProblem.unsupported);
    expect(r.urls.map((u) => u.path), ['/img/a%26b.png', '/img/c.jpg']);
    expect(r.totalBytes, 400);
    expect(gets.last, 'https://my-data.s3.amazonaws.com/img/c.jpg');
    expect(r.of(DoctorStep.expiry).state, CheckState.skipped);
  });

  test('비공개(403)면 공개·서명 주소 해결 버튼', () async {
    final client = MockClient((_) async => http.Response('<Error><Code>AccessDenied</Code></Error>', 403));
    final r = await runDoctor(BucketDoctor(client: client, probe: (_) async => true), BucketTarget(parseBucketAddress('s3://x-data')!));
    final c = r.of(DoctorStep.list);
    expect((c.state, c.problem), (CheckState.fail, DoctorProblem.denied));
    expect(c.fixes, [DoctorFix.makePublic, DoctorFix.signedUrls]);
    expect(r.ready, isFalse);
    expect(r.urls, isEmpty);
    expect(r.of(DoctorStep.download).state, CheckState.waiting);
    expect(r.passed, 1);
  });

  test('읽기 실패: 서버가 응답하면 CORS, 아니면 연결 안 됨', () async {
    final client = MockClient((_) async => throw http.ClientException('XMLHttpRequest error'));
    final ref = parseBucketAddress('https://nas.local:9000/photos/')!;
    var r = await runDoctor(BucketDoctor(client: client, probe: (_) async => true), BucketTarget(ref));
    expect(r.of(DoctorStep.list).problem, DoctorProblem.blocked);
    expect(r.of(DoctorStep.list).fixes, contains(DoctorFix.cors));
    r = await runDoctor(BucketDoctor(client: client, probe: (_) async => false), BucketTarget(ref));
    expect(r.of(DoctorStep.list).problem, DoctorProblem.unreachable);
    expect(r.of(DoctorStep.list).fixes, [DoctorFix.folderLink]);
  });

  test('리전이 다르면 알려 준 리전으로 다시 시도', () async {
    final client = MockClient((req) async {
      if (!req.url.host.contains('eu-west-1')) {
        return http.Response('<Error><Code>PermanentRedirect</Code><Endpoint>my-data.s3.eu-west-1.amazonaws.com</Endpoint></Error>', 301);
      }
      if (req.url.queryParameters.containsKey('list-type')) return http.Response(s3List([('a.png', 5)]), 200);
      return http.Response('ok', 200);
    });
    final r = await runDoctor(BucketDoctor(client: client, probe: (_) async => true), BucketTarget(parseBucketAddress('s3://my-data')!));
    expect(r.ready, isTrue);
    expect(r.ref!.region, 'eu-west-1');
    expect(r.urls.single.toString(), 'https://my-data.s3.eu-west-1.amazonaws.com/a.png');
  });

  test('GCS: 목록은 되는데 파일이 막히면 CORS', () async {
    final client = MockClient((req) async {
      if (req.url.path.startsWith('/storage/v1/')) {
        return http.Response('{"items":[{"name":"img/a.png","size":"12"}]}', 200);
      }
      throw http.ClientException('cors');
    });
    final r = await runDoctor(BucketDoctor(client: client, probe: (_) async => true), BucketTarget(parseBucketAddress('gs://g-data/img/')!));
    expect(r.of(DoctorStep.list).state, CheckState.ok);
    final c = r.of(DoctorStep.download);
    expect((c.state, c.problem), (CheckState.fail, DoctorProblem.blocked));
    expect(c.fixes, [DoctorFix.cors]);
  });

  test('서명 주소 목록: 만료 확인', () async {
    final client = MockClient((_) async => http.Response('ok', 200));
    Uri signed(String date, int secs) => Uri.parse('https://my-b.s3.amazonaws.com/img/a.png?X-Amz-Date=$date&X-Amz-Expires=$secs&X-Amz-Signature=x');
    final d = BucketDoctor(client: client, probe: (_) async => true, now: () => now);

    var r = await runDoctor(d, UrlsTarget([signed('20261219T000000Z', 604800)]));
    expect(r.ready, isTrue);
    expect(r.of(DoctorStep.expiry).state, CheckState.ok);
    expect((r.ref!.bucket, r.ref!.prefix), ('my-b', 'img/'));

    r = await runDoctor(d, UrlsTarget([signed('20261219T230000Z', 7200)]));
    expect((r.of(DoctorStep.expiry).state, r.of(DoctorStep.expiry).problem), (CheckState.warn, DoctorProblem.expiresSoon));
    expect(r.ready, isTrue);

    final expiredClient = MockClient((_) async => http.Response('<Error><Code>AccessDenied</Code></Error>', 403));
    r = await runDoctor(BucketDoctor(client: expiredClient, probe: (_) async => true, now: () => now), UrlsTarget([signed('20261201T000000Z', 3600)]));
    expect(r.of(DoctorStep.download).problem, DoctorProblem.expired);
    expect(r.ready, isFalse);

    r = await runDoctor(d, const UrlsTarget([]));
    expect(r.of(DoctorStep.address).problem, DoctorProblem.badAddress);
  });

  test('지원하는 파일이 없으면 실패', () async {
    final client = MockClient((_) async => http.Response(s3List([('a.docx', 3)]), 200));
    final r = await runDoctor(BucketDoctor(client: client, probe: (_) async => true), BucketTarget(parseBucketAddress('s3://my-data')!));
    expect(r.of(DoctorStep.files).problem, DoctorProblem.noFiles);
  });
}

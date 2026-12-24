import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/features/datasource/domain/bucket_ref.dart';

void main() {
  group('parseBucketAddress', () {
    void expectRef(String input, BucketKind kind, String bucket, String prefix, {String? region, BucketKind hint = BucketKind.s3}) {
      final r = parseBucketAddress(input, hint: hint);
      expect(r, isNotNull, reason: input);
      expect((r!.kind, r.bucket, r.prefix, r.region), (kind, bucket, prefix, region), reason: input);
    }

    test('스킴·ARN', () {
      expectRef('s3://my-data/images/cats/', BucketKind.s3, 'my-data', 'images/cats/');
      expectRef('gs://my-data', BucketKind.gcs, 'my-data', '');
      expectRef('arn:aws:s3:::my-data/x/', BucketKind.s3, 'my-data', 'x/');
    });

    test('S3 주소', () {
      expectRef('https://my-data.s3.amazonaws.com/a/b/', BucketKind.s3, 'my-data', 'a/b/');
      expectRef('https://my-data.s3.ap-northeast-2.amazonaws.com/a/', BucketKind.s3, 'my-data', 'a/', region: 'ap-northeast-2');
      expectRef('https://my-data.s3-us-west-2.amazonaws.com/', BucketKind.s3, 'my-data', '', region: 'us-west-2');
      expectRef('https://s3.eu-west-1.amazonaws.com/my-data/p%20q/', BucketKind.s3, 'my-data', 'p q/', region: 'eu-west-1');
      expectRef(
        'https://ap-northeast-2.console.aws.amazon.com/s3/buckets/my-data?region=ap-northeast-2&prefix=img/train/&showversions=false',
        BucketKind.s3,
        'my-data',
        'img/train/',
        region: 'ap-northeast-2',
      );
      expectRef('https://s3.console.aws.amazon.com/s3/object/my-data?region=us-east-1&prefix=img/a.png', BucketKind.s3, 'my-data', 'img/', region: 'us-east-1');
    });

    test('GCS 주소', () {
      expectRef('https://storage.googleapis.com/my-data/img/', BucketKind.gcs, 'my-data', 'img/');
      expectRef('https://storage.cloud.google.com/my-data/img/a.png', BucketKind.gcs, 'my-data', 'img/a.png');
      expectRef('https://console.cloud.google.com/storage/browser/my-data/img/train;tab=objects?project=x', BucketKind.gcs, 'my-data', 'img/train/');
      expectRef('https://console.cloud.google.com/storage/browser/_details/my-data/img/a.png', BucketKind.gcs, 'my-data', 'img/');
      expectRef('https://my-data.storage.googleapis.com/x/', BucketKind.gcs, 'my-data', 'x/');
    });

    test('S3 호환(NAS) · 이름만', () {
      final r = parseBucketAddress('https://nas.local:9000/photos/2024/')!;
      expect((r.kind, r.bucket, r.prefix, r.endpoint.toString()), (BucketKind.compatible, 'photos', '2024/', 'https://nas.local:9000'));
      expectRef('my-data/img', BucketKind.gcs, 'my-data', 'img', hint: BucketKind.gcs);
      expect(parseBucketAddress(''), isNull);
      expect(parseBucketAddress('https://example.com/'), isNull);
      expect(parseBucketAddress('a b'), isNull);
    });
  });

  test('목록·파일 주소', () {
    final s3 = parseBucketAddress('s3://my-data/img/')!;
    expect(s3.listUrl().toString(), 'https://my-data.s3.amazonaws.com/?list-type=2&prefix=img%2F&max-keys=1000');
    expect(s3.objectUrl('img/a b#1.png').toString(), 'https://my-data.s3.amazonaws.com/img/a%20b%231.png');
    final dotted = parseBucketAddress('s3://my.data/')!.copyWith(region: 'eu-west-1');
    expect(dotted.objectUrl('a.png').toString(), 'https://s3.eu-west-1.amazonaws.com/my.data/a.png');
    final gcs = parseBucketAddress('gs://my-data/img/')!;
    expect(gcs.listUrl(pageToken: 't').queryParameters, containsPair('pageToken', 't'));
    expect(gcs.listUrl().path, '/storage/v1/b/my-data/o');
    expect(gcs.objectUrl('img/a.png').toString(), 'https://storage.googleapis.com/my-data/img/a.png');
    final nas = parseBucketAddress('http://192.168.0.10:9000/photos/')!;
    expect(nas.objectUrl('a.jpg').toString(), 'http://192.168.0.10:9000/photos/a.jpg');
  });

  test('붙여 넣은 글에서 주소 뽑기 · 만료', () {
    const text = '''
signed_url: https://storage.googleapis.com/b/a.png?X-Goog-Algorithm=GOOG4-RSA-SHA256&X-Goog-Date=20261220T000000Z&X-Goog-Expires=604800&X-Goog-Signature=ab
"https://b.s3.amazonaws.com/c.png?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Date=20261219T120000Z&X-Amz-Expires=3600&X-Amz-Signature=cd",
https://b.s3.amazonaws.com/c.png?X-Amz-Algorithm=AWS4-HMAC-SHA256&X-Amz-Date=20261219T120000Z&X-Amz-Expires=3600&X-Amz-Signature=cd
''';
    final urls = extractUrls(text);
    expect(urls, hasLength(2));
    expect(signedUrlExpiry(urls[0]), DateTime.utc(2026, 12, 27));
    expect(signedUrlExpiry(urls[1]), DateTime.utc(2026, 12, 19, 13));
    expect(signedUrlExpiry(Uri.parse('https://x.com/a.png')), isNull);
    expect(looksLikeUrlList(text), isTrue);
    expect(looksLikeUrlList('https://my-data.s3.amazonaws.com/img/'), isFalse);
  });

  test('설정 명령', () {
    final origins = appOrigins('http://localhost:5000');
    expect(origins.first, 'http://localhost:5000');
    expect(appOrigins('https://zae-labeler.web.app').where((o) => o == 'https://zae-labeler.web.app'), hasLength(1));
    final s3 = parseBucketAddress('s3://my-data/img/')!;
    expect(corsCommand(s3, origins), allOf(contains('put-bucket-cors --bucket my-data'), contains('"http://localhost:5000"')));
    expect(publicReadCommand(s3), allOf(contains('put-public-access-block'), contains('arn:aws:s3:::my-data/img/*'), contains('"s3:prefix":"img/*"')));
    expect(signedUrlsCommand(s3), allOf(contains("--prefix 'img/'"), contains('aws s3 presign')));
    final gcs = parseBucketAddress('gs://my-data/img/')!;
    expect(corsCommand(gcs, origins), contains('gcloud storage buckets update gs://my-data --cors-file'));
    expect(publicReadCommand(gcs), contains('allUsers'));
    expect(signedUrlsCommand(gcs), contains('gs://my-data/img/**'));
    final nas = parseBucketAddress('https://nas.local:9000/photos/')!;
    expect(corsCommand(nas, origins), contains('--endpoint-url https://nas.local:9000'));
    expect(publicReadCommand(nas), isNot(contains('put-public-access-block')));
    expect(cloudShellUrl(nas), isNull);
    expect(consolePermissionsUrl(gcs).toString(), contains('my-data;tab=permissions'));
  });
}

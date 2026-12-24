// test/features/datasource/bucket/bucket_connect_dialog_test.dart
//
// 클라우드 저장소 연결 마법사: 주소 입력 → 점검 → 해결 버튼 → 가져오기.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/features/datasource/application/bucket_doctor.dart';
import 'package:zae_labeler/src/features/datasource/presentation/bucket_connect_dialog.dart';

const _delegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

const _list =
    '<ListBucketResult><Contents><Key>img/a.png</Key><Size>10</Size></Contents>'
    '<Contents><Key>img/b.jpg</Key><Size>20</Size></Contents><IsTruncated>false</IsTruncated></ListBucketResult>';

Future<BucketConnectResult?> Function() _harness(WidgetTester tester, http.Client client, {bool canLinkFolder = false, List<Uri>? checkOnly}) {
  BucketConnectResult? result;
  var closed = false;
  return () async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [bucketDoctorProvider.overrideWithValue(BucketDoctor(client: client, probe: (_) async => true, now: () => DateTime.utc(2026, 12, 20)))],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: _delegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  if (checkOnly != null) {
                    await showUrlDoctorDialog(context, checkOnly);
                  } else {
                    result = await showBucketConnectDialog(context, canLinkFolder: canLinkFolder);
                  }
                  closed = true;
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return closed ? result : null;
  };
}

void main() {
  late String? clipboard;
  setUp(() {
    clipboard = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map)['text'] as String?;
      if (call.method == 'Clipboard.getData') return {'text': clipboard};
      return null;
    });
  });

  testWidgets('공개 버킷: 주소 입력 → 점검 통과 → 가져오기', (tester) async {
    final client = MockClient((req) async => req.url.queryParameters.containsKey('list-type') ? http.Response(_list, 200) : http.Response('x', 200));
    BucketConnectResult? result;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [bucketDoctorProvider.overrideWithValue(BucketDoctor(client: client, probe: (_) async => true))],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: _delegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(onPressed: () async => result = await showBucketConnectDialog(context), child: const Text('open')),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final import = find.byKey(const ValueKey('bucket-import'));
    expect(tester.widget<FilledButton>(import).onPressed, isNull);

    await tester.enterText(find.byKey(const ValueKey('bucket-input')), 'https://s3.console.aws.amazon.com/s3/buckets/my-data?region=us-west-2&prefix=img/');
    await tester.tap(find.byKey(const ValueKey('bucket-check')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('doctor-list-ok')), findsOneWidget);
    expect(find.byKey(const ValueKey('doctor-download-ok')), findsOneWidget);
    expect(find.text('5 of 5 checks passed'), findsOneWidget);
    expect(find.text('Import 2'), findsOneWidget);

    await tester.tap(import);
    await tester.pumpAndSettle();
    expect(result!.urls.map((u) => u.toString()), [
      'https://my-data.s3.us-west-2.amazonaws.com/img/a.png',
      'https://my-data.s3.us-west-2.amazonaws.com/img/b.jpg',
    ]);
  });

  testWidgets('비공개 버킷: 해결 버튼이 명령을 복사하고, 서명 주소를 붙여 넣으면 다시 점검', (tester) async {
    final client = MockClient((req) async {
      if (req.url.queryParameters.containsKey('X-Amz-Signature')) return http.Response('x', 200);
      return http.Response('<Error><Code>AccessDenied</Code></Error>', 403);
    });
    await _harness(tester, client)();

    await tester.enterText(find.byKey(const ValueKey('bucket-input')), 's3://my-data/img/');
    await tester.tap(find.byKey(const ValueKey('bucket-check')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('doctor-list-fail')), findsOneWidget);
    expect(find.text('No permission (private bucket). Make it public or create signed URLs.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('fix-makePublic')));
    await tester.tap(find.byKey(const ValueKey('fix-makePublic')));
    await tester.pumpAndSettle();
    expect(clipboard, contains('put-bucket-policy --bucket my-data'));
    expect(find.byKey(const ValueKey('fix-makePublic-command')), findsOneWidget);
    expect(find.byKey(const ValueKey('bucket-notice')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('fix-signedUrls')));
    await tester.tap(find.byKey(const ValueKey('fix-signedUrls')));
    await tester.pumpAndSettle();
    expect(clipboard, contains('aws s3 presign'));

    // 사용자가 터미널 결과를 복사해 왔다고 가정
    clipboard =
        'https://my-data.s3.amazonaws.com/img/a.png?X-Amz-Date=20261220T000000Z&X-Amz-Expires=604800&X-Amz-Signature=1\n'
        'https://my-data.s3.amazonaws.com/img/b.png?X-Amz-Date=20261220T000000Z&X-Amz-Expires=604800&X-Amz-Signature=2';
    await tester.ensureVisible(find.byKey(const ValueKey('fix-signed-paste')));
    await tester.tap(find.byKey(const ValueKey('fix-signed-paste')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('doctor-download-ok')), findsOneWidget);
    expect(find.byKey(const ValueKey('doctor-expiry-ok')), findsOneWidget);
    expect(find.text('Import 2'), findsOneWidget);
  });

  testWidgets('NAS: 연결된 폴더로 가져오기 버튼', (tester) async {
    final open = _harness(tester, MockClient((_) async => http.Response('', 500)), canLinkFolder: true);
    await open();
    await tester.tap(find.text('NAS · other'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('bucket-link-folder')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bucket-input')), findsNothing);
  });

  testWidgets('URL 데이터 점검: 만료된 주소', (tester) async {
    final client = MockClient((_) async => http.Response('<Error><Code>AccessDenied</Code></Error>', 403));
    await _harness(
      tester,
      client,
      checkOnly: [Uri.parse('https://my-data.s3.amazonaws.com/img/a.png?X-Amz-Date=20261201T000000Z&X-Amz-Expires=3600&X-Amz-Signature=1')],
    )();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bucket-input')), findsNothing);
    expect(find.byKey(const ValueKey('doctor-download-fail')), findsOneWidget);
    expect(find.text('The links have expired. Create new signed URLs.'), findsOneWidget);
    expect(find.byKey(const ValueKey('fix-signedUrls')), findsOneWidget);
    expect(find.byKey(const ValueKey('fix-signed-paste')), findsNothing);
  });

  testWidgets('휴대폰 폭에서도 넘치지 않음(한국어)', (tester) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final client = MockClient((_) async => http.Response('<Error><Code>AccessDenied</Code></Error>', 403));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [bucketDoctorProvider.overrideWithValue(BucketDoctor(client: client, probe: (_) async => true))],
        child: MaterialApp(
          locale: const Locale('ko'),
          localizationsDelegates: _delegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(onPressed: () => showBucketConnectDialog(context, canLinkFolder: true), child: const Text('open')),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('bucket-input')), 'gs://my-data/img/');
    await tester.ensureVisible(find.byKey(const ValueKey('bucket-check')));
    await tester.tap(find.byKey(const ValueKey('bucket-check')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('fix-signedUrls-show')));
    await tester.tap(find.byKey(const ValueKey('fix-signedUrls-show')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('fix-signedUrls-command')), findsOneWidget);
    await tester.tap(find.text('NAS·기타'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('bucket-guide')));
    await tester.tap(find.byKey(const ValueKey('bucket-guide')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Amazon S3'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('주소 찾는 법 안내: 저장소 종류마다 단계와 콘솔 버튼', (tester) async {
    await _harness(tester, MockClient((_) async => http.Response('', 500)))();
    expect(find.byKey(const ValueKey('bucket-guide-panel')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('bucket-guide')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Copy S3 URI'), findsOneWidget);
    expect(find.text('Open S3 console'), findsOneWidget);
    expect(find.byKey(const ValueKey('bucket-region-tip')), findsOneWidget);

    await tester.tap(find.text('Google Cloud'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cloud Storage → Buckets'), findsOneWidget);
    expect(find.text('Open Cloud Storage console'), findsOneWidget);
    expect(find.byKey(const ValueKey('bucket-region-tip')), findsNothing);

    await tester.tap(find.text('NAS · other'));
    await tester.pumpAndSettle();
    expect(find.textContaining('MinIO'), findsOneWidget);
    expect(find.byKey(const ValueKey('bucket-open-console')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('bucket-guide')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bucket-guide-panel')), findsNothing);
  });
}

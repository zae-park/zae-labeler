// test/features/datasource/drive/drive_import_dialog_test.dart
//
// Google Drive 가져오기: 단계 점검과 해결 버튼(가짜 Google 구성 요소).
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/features/datasource/data/drive_gateway.dart';
import 'package:zae_labeler/src/features/datasource/application/drive_import.dart';
import 'package:zae_labeler/src/features/datasource/presentation/drive_import_dialog.dart';

class FakeGateway implements DriveGateway {
  Object? prepareError;
  final tokenErrors = <DriveProblem>[];
  List<DriveFile>? picked = const [DriveFile(id: 'a', name: 'a.png', mimeType: 'image/png'), DriveFile(id: 'b', name: 'b.csv')];
  int tokens = 0;
  final consents = <bool>[];
  String? pickedToken;

  @override
  bool get supported => true;

  @override
  Future<void> prepare({required String clientId}) async {
    if (prepareError != null) throw prepareError!;
  }

  @override
  Future<String> requestToken({bool consent = false}) async {
    consents.add(consent);
    if (tokenErrors.isNotEmpty) throw DriveException(tokenErrors.removeAt(0));
    tokens++;
    return 'tok$tokens';
  }

  @override
  Future<List<DriveFile>?> pick({
    required String token,
    required String apiKey,
    required String appId,
    required List<String> mimeTypes,
    String? locale,
    String? parentId,
  }) async {
    pickedToken = token;
    return picked;
  }
}

const _delegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

void main() {
  setUp(clearDriveTokenCache);

  Future<List<DriveDownloaded>?> Function() open(WidgetTester tester, FakeGateway gw, {String clientId = 'cid', http.Client? client}) {
    List<DriveDownloaded>? result;
    return () async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            driveGatewayProvider.overrideWithValue(gw),
            driveConfigProvider.overrideWithValue(DriveConfig(clientId: clientId, apiKey: 'key', appId: '123')),
            driveImporterProvider.overrideWithValue(DriveImporter(client: client ?? MockClient((_) async => http.Response('data', 200)))),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: _delegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(onPressed: () async => result = await showDriveImportDialog(context), child: const Text('open')),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return result;
    };
  }

  testWidgets('고르기 → 내려받기 → 가져오기, 두 번째는 토큰 재사용', (tester) async {
    final gw = FakeGateway();
    List<DriveDownloaded>? result;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          driveGatewayProvider.overrideWithValue(gw),
          driveConfigProvider.overrideWithValue(const DriveConfig(clientId: 'cid', apiKey: 'key', appId: '123')),
          driveImporterProvider.overrideWithValue(DriveImporter(client: MockClient((_) async => http.Response('data', 200)))),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: _delegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(onPressed: () async => result = await showDriveImportDialog(context), child: const Text('open')),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('drive-load-ok')), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const ValueKey('drive-import'))).onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('drive-pick')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('drive-download-ok')), findsOneWidget);
    expect(find.text('5 of 5 checks passed'), findsOneWidget);
    expect(gw.pickedToken, 'tok1');

    await tester.tap(find.byKey(const ValueKey('drive-pick')));
    await tester.pumpAndSettle();
    expect(gw.tokens, 1, reason: '토큰 재사용');

    await tester.tap(find.byKey(const ValueKey('drive-import')));
    await tester.pumpAndSettle();
    expect(result!.map((f) => f.name), ['a.png', 'b.csv']);
  });

  testWidgets('운영자 설정이 없으면 막고 안내', (tester) async {
    await open(tester, FakeGateway(), clientId: '')();
    expect(find.byKey(const ValueKey('drive-config-fail')), findsOneWidget);
    expect(find.byKey(const ValueKey('drive-admin-hint')), findsOneWidget);
    expect(find.byKey(const ValueKey('drive-enable-picker')), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const ValueKey('drive-pick'))).onPressed, isNull);
  });

  testWidgets('스크립트 실패 → 다시 불러오기', (tester) async {
    final gw = FakeGateway()..prepareError = const DriveException(DriveProblem.scriptFailed);
    await open(tester, gw)();
    expect(find.byKey(const ValueKey('drive-load-fail')), findsOneWidget);
    gw.prepareError = null;
    await tester.tap(find.byKey(const ValueKey('drive-retry-load')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('drive-load-ok')), findsOneWidget);
  });

  testWidgets('팝업 막힘 안내, 권한 거부 → 권한 다시 받기', (tester) async {
    final gw = FakeGateway()..tokenErrors.addAll([DriveProblem.popupBlocked, DriveProblem.consentDenied]);
    await open(tester, gw)();
    await tester.tap(find.byKey(const ValueKey('drive-pick')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('drive-auth-fail')), findsOneWidget);
    expect(find.textContaining('pop-up was blocked'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('drive-pick')));
    await tester.pumpAndSettle();
    expect(find.textContaining("Permission wasn't granted"), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('drive-consent')));
    await tester.pumpAndSettle();
    expect(gw.consents.last, isTrue);
    expect(find.byKey(const ValueKey('drive-download-ok')), findsOneWidget);
  });

  testWidgets('Drive API가 꺼져 있으면 운영자 버튼', (tester) async {
    final client = MockClient((_) async => http.Response('{"error":{"errors":[{"reason":"accessNotConfigured"}]}}', 403));
    await open(tester, FakeGateway(), client: client)();
    await tester.tap(find.byKey(const ValueKey('drive-pick')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('drive-download-fail')), findsOneWidget);
    expect(find.byKey(const ValueKey('drive-enable-api')), findsOneWidget);
    expect(find.byKey(const ValueKey('drive-admin-hint')), findsOneWidget);
  });

  testWidgets('요청 한도에 걸리면 다시 시도한 뒤 다시 고르기 버튼', (tester) async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return http.Response('', 429);
    });
    await open(tester, FakeGateway(), client: client)();
    await tester.tap(find.byKey(const ValueKey('drive-pick')));
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(calls, 8, reason: '파일 2개 × (처음 + 다시 3번)');
    expect(find.byKey(const ValueKey('drive-download-fail')), findsOneWidget);
    expect(find.textContaining('limiting requests'), findsOneWidget);
    expect(find.byKey(const ValueKey('drive-pick-again')), findsOneWidget);
  });

  testWidgets('고르지 않고 닫으면 경고만, 다시 고를 수 있음', (tester) async {
    final gw = FakeGateway()..picked = null;
    await open(tester, gw)();
    await tester.tap(find.byKey(const ValueKey('drive-pick')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('drive-pick-warn')), findsOneWidget);
    expect(find.text('No files were picked.'), findsOneWidget);
    expect(find.text('Pick again'), findsOneWidget);
  });

  testWidgets('휴대폰 폭(한국어)에서 넘치지 않음', (tester) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final client = MockClient((_) async => http.Response('{"error":{"errors":[{"reason":"accessNotConfigured"}]}}', 403));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          driveGatewayProvider.overrideWithValue(FakeGateway()),
          driveConfigProvider.overrideWithValue(const DriveConfig(clientId: 'cid', apiKey: 'key', appId: '123')),
          driveImporterProvider.overrideWithValue(DriveImporter(client: client)),
        ],
        child: MaterialApp(
          locale: const Locale('ko'),
          localizationsDelegates: _delegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(onPressed: () => showDriveImportDialog(context), child: const Text('open')),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('drive-pick')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

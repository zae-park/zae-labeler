// test/features/onboarding/splash_onboarding_test.dart
//
// 5단계: 시작 화면(로그인 / 로그인 없이 시작), 라우터의 게스트 통과, 라벨링 첫 사용 팁.
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/auth/application/auth_provider.dart';
import 'package:zae_labeler/src/features/label/presentation/pages/labeling_page.dart';
import 'package:zae_labeler/src/features/onboarding/presentation/splash_page.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/fake_auth.dart';
import '../../support/in_memory_storage_helper.dart';

void main() {
  late SharedPreferences prefs;
  late FakeAuth auth;

  Future<void> pump(WidgetTester tester, Widget home, {Map<String, Object> initialPrefs = const {}, Size size = const Size(1200, 1000)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(initialPrefs);
    prefs = await SharedPreferences.getInstance();
    auth = FakeAuth();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageHelperProvider.overrideWithValue(InMemoryStorageHelper()),
          localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
          sharedPreferencesProvider.overrideWithValue(prefs),
          authProvider.overrideWith(() => auth),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
          routes: {'/project_list': (_) => const Scaffold(body: Text('HOME'))},
        ),
      ),
    );
    await tester.pump();
  }

  group('시작 화면', () {
    testWidgets('기다림 없이 로그인 버튼이 바로 보이고, 로그인하면 목록으로', (tester) async {
      await pump(tester, const SplashScreen());
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue without signing in'), findsOneWidget);

      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      expect(auth.googleCalls, 1);
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('좁은 화면에서는 기능 알약 일부만 보이고 +N으로 펼친다', (tester) async {
      await pump(tester, const SplashScreen(), size: const Size(390, 1400));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('COCO/YOLO format support'), findsNothing);
      await tester.tap(find.text('5'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('COCO/YOLO format support'), findsOneWidget);
    });

    testWidgets('넓은 화면에서는 기능 알약이 모두 보인다', (tester) async {
      await pump(tester, const SplashScreen());
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('COCO/YOLO format support'), findsOneWidget);
    });

    testWidgets('로그인 없이 시작: 앱 안에서 목록으로 가고 선택을 기억한다', (tester) async {
      await pump(tester, const SplashScreen());
      await tester.tap(find.text('Continue without signing in'));
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      expect(prefs.getBool('guest_mode'), isTrue);
    });
  });

  group('라벨링 첫 사용 팁', () {
    final project = Project(
      id: 'p1',
      name: 'P',
      mode: LabelingMode.singleClassification,
      classes: const ['a'],
      dataInfos: const [DataInfo(id: 'd1', fileName: 'x.json', base64Content: 'data:application/json;base64,e30=')],
    );

    testWidgets('처음에는 보이고, 확인을 누르면 저장되어 다시 보이지 않는다', (tester) async {
      await pump(tester, LabelingPage(project: project));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tip: pick a class below'), findsOneWidget);

      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tip: pick a class below'), findsNothing);
      expect(prefs.getBool('labeling_tip_seen'), isTrue);
    });

    testWidgets('이미 닫았으면 보이지 않는다', (tester) async {
      await pump(tester, LabelingPage(project: project), initialPrefs: {'labeling_tip_seen': true});
      await tester.pumpAndSettle();
      expect(find.textContaining('Tip: pick a class below'), findsNothing);
    });

    testWidgets('키보드 환경(넓은 데스크톱)에서는 단축키 팁', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await pump(tester, LabelingPage(project: project));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tip: press 1–9'), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });
  });
}

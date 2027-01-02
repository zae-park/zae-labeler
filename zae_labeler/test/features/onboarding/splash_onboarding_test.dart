// test/features/onboarding/splash_onboarding_test.dart
//
// 5단계: 시작 화면(로그인 / 로그인 없이 시작), 라우터의 게스트 통과, 라벨링 첫 사용 팁.
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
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

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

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
      expect(find.text('Export to COCO & YOLO'), findsNothing);
      await tester.tap(find.text('5'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Export to COCO & YOLO'), findsOneWidget);
    });

    testWidgets('넓은 화면에서는 기능 알약이 모두 보인다', (tester) async {
      await pump(tester, const SplashScreen());
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Export to COCO & YOLO'), findsOneWidget);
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

    testWidgets('처음 쓰는 종류에서만 사용법 띠: 사용법 보기를 누르면 안내가 열리고, 다시 보이지 않는다', (tester) async {
      await pump(tester, LabelingPage(project: project));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('guide-banner')), findsOneWidget);

      await tester.tap(find.byKey(const Key('guide-banner-open')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('guide-dialog')), findsOneWidget);
      expect(prefs.getStringList('labeling_guide_seen'), ['item']);
      // 분류는 "클래스 고르기 → 다음 항목 → 작업 흐름" 세 장
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byKey(const Key('guide-next')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(find.text('Get started'), findsOneWidget);
      await tester.tap(find.byKey(const Key('guide-next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('guide-dialog')), findsNothing);
      expect(find.byKey(const Key('guide-banner')), findsNothing);
    });

    testWidgets('다른 종류를 이미 봤어도 이 종류는 처음이면 띠가 보이고, 닫으면 사라진다', (tester) async {
      await pump(
        tester,
        LabelingPage(project: project),
        initialPrefs: {
          'labeling_guide_seen': const ['box'],
        },
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('guide-banner')), findsOneWidget);
      await tester.tap(find.descendant(of: find.byKey(const Key('guide-banner')), matching: find.byIcon(LucideIcons.x)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('guide-banner')), findsNothing);
      expect(prefs.getStringList('labeling_guide_seen'), ['box', 'item']);
    });

    testWidgets('머리말의 사용법 버튼은 언제든 안내를 연다', (tester) async {
      await pump(
        tester,
        LabelingPage(project: project),
        initialPrefs: {
          'labeling_guide_seen': const ['item'],
        },
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('guide-banner')), findsNothing);
      await tester.tap(find.byKey(const Key('guide-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('guide-dialog')), findsOneWidget);
      expect(find.text('Pick a class'), findsOneWidget);
    });
  });
}

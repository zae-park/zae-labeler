// test/features/project/my_page_test.dart
//
// 마이페이지: 내 작업량 계산(내 기록만, 날짜 구간, 종류별)과 화면(계정 메뉴에서 열기, 작업량, 프로젝트, 기기).
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/activity/application/activity_providers.dart';
import 'package:zae_labeler/src/features/activity/domain/activity_event.dart';
import 'package:zae_labeler/src/features/auth/application/auth_provider.dart';
import 'package:zae_labeler/src/features/project/application/my_page_providers.dart';
import 'package:zae_labeler/src/features/project/presentation/pages/my_page.dart';
import 'package:zae_labeler/src/features/project/presentation/pages/project_list_page.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';

import '../../support/fake_auth.dart';
import '../../support/in_memory_storage_helper.dart';

const _me = ActivityActor(id: 'u1', name: 'Me');
const _bob = ActivityActor(id: 'u2', name: 'Bob');

ActivityEvent _ev(ActivityType t, DateTime at, {ActivityActor actor = _me, int count = 1}) => ActivityEvent.create(actor: actor, type: t, at: at, count: count);

Project _p(String id, String name, int items) => Project(
  id: id,
  name: name,
  mode: LabelingMode.singleClassification,
  classes: const ['cat', 'dog'],
  dataInfos: [for (var i = 0; i < items; i++) DataInfo(id: '$id-d$i', fileName: 'f$i.png')],
);

void main() {
  group('computeMyWork', () {
    final now = DateTime(2026, 12, 20, 15);

    test('내 기록(계정·이 기기·에이전트)만 날짜 구간과 종류별로 센다', () {
      final w = computeMyWork(
        {
          'a': [
            _ev(ActivityType.labeled, now),
            _ev(ActivityType.labeled, now.subtract(const Duration(days: 1)), actor: ActivityActor.local),
            _ev(ActivityType.reviewApproved, now.subtract(const Duration(days: 3)), count: 5),
            _ev(ActivityType.labeled, now, actor: _bob),
          ],
          'b': [
            _ev(ActivityType.agentLabeled, now.subtract(const Duration(days: 10)), actor: ActivityActor.agent, count: 4),
            _ev(ActivityType.predictionsImported, now.subtract(const Duration(days: 20)), count: 10),
            _ev(ActivityType.cleared, now.subtract(const Duration(days: 40))),
          ],
        },
        me: _me,
        now: now,
      );
      expect(w.last7, 7, reason: '1 + 1 + 검수 5건, Bob 제외');
      expect(w.last30, 21);
      expect((w.labels30, w.reviews30, w.ai30), (2, 5, 14));
      expect(w.activeDays30, 5);
      expect(w.perProject30, {'a': 7, 'b': 14});
      expect(w.daily.length, 14);
      expect(w.daily.last, 1, reason: '오늘');
      expect(w.daily[13 - 3], 5);
      expect(w.daily[13 - 10], 4);
      expect(w.lastAt, now);
      expect(w.isEmpty, isFalse);
    });

    test('기록이 없으면 비어 있다', () {
      final w = computeMyWork({'a': const []}, me: _me, now: now);
      expect(w.isEmpty, isTrue);
      expect(w.daily.every((n) => n == 0), isTrue);
    });
  });

  group('화면', () {
    Future<ProviderContainer> pump(WidgetTester tester, Widget home, {FakeAuth? auth, List<Project>? projects}) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({
        'first_steps': ['dismissed', 'tip:project', 'tip:review'],
      });
      final prefs = await SharedPreferences.getInstance();
      final storage = InMemoryStorageHelper()..projects = projects ?? [_p('a', 'Cats', 3), _p('b', 'Dogs', 2)];
      final c = ProviderContainer(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
          sharedPreferencesProvider.overrideWithValue(prefs),
          authProvider.overrideWith(() => auth ?? FakeAuth()),
        ],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
            supportedLocales: AppLocalizations.supportedLocales,
            home: home,
          ),
        ),
      );
      return c;
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('계정 메뉴에서 열고, 기록이 없으면 안내한다(로그인 전)', (tester) async {
      await pump(tester, const ProjectListPage(), projects: const []);
      await settle(tester);
      await tester.tap(find.byTooltip('Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account-my-page')));
      await settle(tester);
      expect(find.byType(MyPage), findsOneWidget);
      expect(find.text('Not signed in'), findsWidgets);
      expect(find.byKey(const Key('my-page-sign-in')), findsOneWidget);
      expect(find.byKey(const Key('my-page-no-work')), findsOneWidget);
      expect(find.text('No projects yet.'), findsOneWidget);
      expect(find.text('0 projects · 0 items'), findsOneWidget);
    });

    testWidgets('작업량·프로젝트(많이 작업한 순)·기기 정보를 보여 준다', (tester) async {
      final auth = FakeAuth(FakeUser(uid: 'u1', displayName: 'Me'));
      final c = await pump(tester, const SizedBox(), auth: auth);
      final log = c.read(activityLogProvider);
      final now = DateTime.now();
      await tester.runAsync(() async {
        await log.record('a', _ev(ActivityType.labeled, now));
        await log.record('b', _ev(ActivityType.labeled, now.subtract(const Duration(days: 2)), count: 3));
        await log.record('b', _ev(ActivityType.reviewNeedsFix, now.subtract(const Duration(days: 2))));
        await log.record('b', _ev(ActivityType.labeled, now, actor: _bob));
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const MyPage(),
          ),
        ),
      );
      await settle(tester);
      expect(find.byKey(const Key('my-page-name')), findsOneWidget);
      expect(find.text('Me'), findsOneWidget);
      expect(find.text('5'), findsNWidgets(2), reason: '최근 7일·30일 모두 5건(Bob 제외)');
      expect(find.text('Last 30 days: labels 4 · reviews 1 · AI and agent 0'), findsOneWidget);
      expect(find.text('My projects (2)'), findsOneWidget);
      final dogs = tester.getTopLeft(find.byKey(const ValueKey('my-page-project-b'))).dy;
      final cats = tester.getTopLeft(find.byKey(const ValueKey('my-page-project-a'))).dy;
      expect(dogs, lessThan(cats), reason: '최근에 더 많이 작업한 프로젝트가 위');
      expect(find.textContaining('my work 4 (30 days)'), findsOneWidget);
      expect(find.textContaining('Personal'), findsNWidgets(2));
      expect(find.text('2 projects · 5 items'), findsOneWidget);
      await tester.scrollUntilVisible(find.byKey(const Key('my-page-clear-device')), 200);
      expect(tester.widget<OutlinedButton>(find.byKey(const Key('my-page-clear-device'))).onPressed, isNull, reason: '클라우드 사본이 없으면 비우기 못 함');
      expect(find.text('Turn on cloud sync to use this, so nothing is lost.'), findsWidgets);
    });
  });
}

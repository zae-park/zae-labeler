// test/features/activity/activity_test.dart
//
// 작업 이력: 기록·합치기·달 단위 보관·진행 스냅샷·삭제, 라벨링/검수에서 자동 기록, 이력 화면.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/core/models/project/project_review.dart';
import 'package:zae_labeler/src/features/activity/activity_event.dart';
import 'package:zae_labeler/src/features/activity/activity_log.dart';
import 'package:zae_labeler/src/features/activity/activity_providers.dart';
import 'package:zae_labeler/src/features/activity/ui/activity_page.dart';
import 'package:zae_labeler/src/features/label/repository/label_repository.dart';
import 'package:zae_labeler/src/features/label/use_cases/label_use_cases.dart';
import 'package:zae_labeler/src/features/label/view_models/classification_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/view_models/labeling_data_manager.dart';
import 'package:zae_labeler/src/features/label/view_models/labeling_view_model.dart';
import 'package:zae_labeler/src/features/project/providers/project_providers.dart';
import 'package:zae_labeler/src/features/project/repository/project_repository.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

const _me = ActivityActor(id: 'u1', name: 'Alice');
const _bob = ActivityActor(id: 'u2', name: 'Bob');

ActivityEvent _ev(ActivityType type, DateTime at, {ActivityActor actor = _me, String? item, int count = 1}) =>
    ActivityEvent.create(actor: actor, type: type, itemId: item, itemName: item == null ? null : '$item.png', at: at, count: count);

Project _project({int n = 3}) => Project(
  id: 'p',
  name: 'P',
  mode: LabelingMode.singleClassification,
  classes: const ['A', 'B'],
  dataInfos: [for (var i = 0; i < n; i++) DataInfo(id: 'd$i', fileName: 'd$i.csv')],
);

void main() {
  group('ActivityLog', () {
    late MemoryLocalFileStore store;
    late ActivityLog log;
    final t0 = DateTime(2026, 12, 18, 10);

    setUp(() {
      store = MemoryLocalFileStore();
      log = ActivityLog(store, flushDelay: const Duration(hours: 1));
    });
    tearDown(() => log.dispose());

    test('같은 사람이 같은 항목을 잠깐 사이에 여러 번 고치면 한 건으로 합친다', () async {
      await log.record('p', _ev(ActivityType.labeled, t0, item: 'a'));
      await log.record('p', _ev(ActivityType.labeled, t0.add(const Duration(seconds: 30)), item: 'a'));
      await log.record('p', _ev(ActivityType.cleared, t0.add(const Duration(seconds: 60)), item: 'a'));
      await log.record('p', _ev(ActivityType.labeled, t0.add(const Duration(seconds: 70)), item: 'b'));
      await log.record('p', _ev(ActivityType.labeled, t0.add(const Duration(seconds: 80)), item: 'b', actor: _bob));
      await log.record('p', _ev(ActivityType.labeled, t0.add(const Duration(minutes: 10)), item: 'b', actor: _bob));

      final h = await log.load('p');
      expect(h.events.map((e) => '${e.actor.id}:${e.itemId}:${e.type.name}'), ['u2:b:labeled', 'u2:b:labeled', 'u1:b:labeled', 'u1:a:cleared']);
      expect(h.events.last.at, t0.add(const Duration(seconds: 60)), reason: '합친 기록은 마지막 시각');
    });

    test('에이전트 기록은 개수만 늘린다', () async {
      for (var i = 0; i < 3; i++) {
        await log.record(
          'p',
          ActivityEvent.create(
            actor: ActivityActor.agent,
            type: ActivityType.agentLabeled,
            at: t0.add(Duration(seconds: i)),
          ),
        );
      }
      final h = await log.load('p');
      expect(h.events.single.count, 3);
    });

    test('flush 후 새로 연 저장소에서도 이력·진행 추이·마지막 작업을 읽는다', () async {
      await log.record('p', _ev(ActivityType.labeled, t0, item: 'a'));
      await log.recordProgress('p', complete: 1, warning: 0, total: 10, at: t0);
      await log.recordProgress('p', complete: 3, warning: 1, total: 10, at: t0.add(const Duration(hours: 2)));
      await log.recordProgress('p', complete: 5, warning: 1, total: 10, at: t0.add(const Duration(days: 1)));
      await log.flush();

      final again = ActivityLog(store);
      addTearDown(again.dispose);
      final h = await again.load('p');
      expect(h.events.single.itemName, 'a.png');
      expect(h.events.single.actor, _me);
      expect(h.progress.map((p) => p.complete), [3, 5], reason: '하루에 마지막 값만');
      expect(h.progress.first.warning, 1);
      final last = await again.lastActivity('p');
      expect(last!.$1, t0);
      expect(last.$2?.name, 'Alice');
    });

    test('달 단위로 나눠 저장하고, 최근 달만 읽으면 hasMore', () async {
      await log.record('p', _ev(ActivityType.labeled, DateTime(2026, 11, 3), item: 'old'));
      await log.record('p', _ev(ActivityType.labeled, DateTime(2026, 12, 1), item: 'new'));
      await log.flush();
      expect(store.data.keys, containsAll([ActivityLog.monthStoreKey('p', '2026-11'), ActivityLog.monthStoreKey('p', '2026-12'), ActivityLog.indexKey('p')]));

      final again = ActivityLog(store);
      addTearDown(again.dispose);
      final recent = await again.load('p', months: 1);
      expect(recent.events.map((e) => e.itemId), ['new']);
      expect(recent.hasMore, isTrue);
      final all = await again.load('p', months: 3);
      expect(all.events.map((e) => e.itemId), ['new', 'old']);
      expect(all.hasMore, isFalse);
    });

    test('작업한 사람 목록: 기록할 때 모으고, 예전 형식 이력은 한 번 전체를 읽어 채운다', () async {
      await log.record('p', _ev(ActivityType.labeled, t0, item: 'a'));
      await log.record('p', _ev(ActivityType.labeled, t0.add(const Duration(hours: 1)), item: 'b', actor: _bob));
      expect((await log.actors('p')).map((a) => a.id).toSet(), {_me.id, _bob.id});
      await log.flush();

      // 예전 형식: 색인에 작업자 목록이 없음
      final key = ActivityLog.indexKey('p');
      final j = jsonDecode(utf8.decode(store.data[key]!)) as Map<String, dynamic>..remove('actors');
      store.data[key] = Uint8List.fromList(utf8.encode(jsonEncode(j)));
      final again = ActivityLog(store);
      addTearDown(again.dispose);
      expect((await again.actors('p')).map((a) => a.name).toSet(), {_me.name, _bob.name});
    });

    test('프로젝트를 지우면 이력도 지운다', () async {
      await log.record('p', _ev(ActivityType.labeled, t0, item: 'a'));
      await log.record('q', _ev(ActivityType.labeled, t0, item: 'a'));
      await log.flush();
      await log.deleteProject('p');
      expect(store.data.keys.where((k) => k.startsWith('activity:p:')), isEmpty);
      expect(store.data.keys.where((k) => k.startsWith('activity:q:')), isNotEmpty);
      expect((await log.load('p')).events, isEmpty);
    });
  });

  group('자동 기록', () {
    test('라벨링 VM: 라벨을 붙이고 지울 때 이전/이후 상태와 진행 상황을 알린다', () async {
      final storage = InMemoryStorageHelper();
      final useCases = LabelUseCases.from(LabelRepository(storageHelper: storage), ProjectRepository(storageHelper: storage));
      final p = _project();
      final vm = ClassificationLabelingViewModel(
        project: p,
        storageHelper: storage,
        labelUseCases: useCases,
        dataManager: LabelingDataManager(
          project: p,
          storageHelper: storage,
          initialDataList: [
            for (final d in p.dataInfos) UnifiedData(dataInfo: d, fileType: FileType.series, seriesData: const [1]),
          ],
        ),
      );
      addTearDown(vm.dispose);
      final changes = <LabelChange>[];
      final progress = <int>[];
      vm
        ..onLabelChanged = changes.add
        ..onProgress = (c, w, t) => progress.add(c);
      await vm.initialize();
      expect(progress, [0], reason: '열 때 한 번');

      await vm.toggleLabel('A'); // d0 완료(자동 다음 없음)
      await vm.toggleLabel('A'); // 해제
      expect(changes.map((c) => '${c.itemId}:${c.itemName}:${c.before.name}>${c.after.name}'), [
        'd0:d0.csv:incomplete>complete',
        'd0:d0.csv:complete>incomplete',
      ]);
      expect(progress, [0, 1, 0]);
    });

    test('검수 표시: 한 항목은 이름과 함께, 여러 항목은 종류별로 묶어 남긴다', () async {
      final storage = InMemoryStorageHelper()..projects = [_project()];
      final container = ProviderContainer(
        overrides: [storageHelperProvider.overrideWithValue(storage), localFileStoreProvider.overrideWithValue(MemoryLocalFileStore())],
      );
      addTearDown(container.dispose);
      await container.read(projectListProvider.future);
      final notifier = container.read(projectListProvider.notifier);

      await notifier.setReviewMark('p', 'd1', const ReviewMark(ReviewStatus.needsFix, 'loose'));
      await notifier.setReviewMark('p', 'd1', const ReviewMark(ReviewStatus.needsFix, 'loose')); // 그대로 → 기록 없음
      await notifier.setReviewMarks('p', {'d0': const ReviewMark.approved(), 'd2': const ReviewMark.approved(), 'd1': null});

      final h = await container.read(activityLogProvider).load('p');
      final lines = h.events.reversed.map((e) => '${e.type.name}:${e.itemName ?? '-'}:${e.count}:${e.detail ?? ''}').toList();
      expect(lines, ['reviewNeedsFix:d1.csv:1:loose', 'reviewApproved:-:2:', 'reviewCleared:-:1:']);
      expect(h.events.every((e) => e.actor.isLocal), isTrue, reason: '로그인하지 않으면 이 기기');
    });
  });

  group('화면', () {
    testWidgets('진행 추이·작업자 필터·날짜별 이력', (tester) async {
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = InMemoryStorageHelper()..projects = [_project()];
      final container = ProviderContainer(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);
      final log = container.read(activityLogProvider);
      final now = DateTime.now();
      await tester.runAsync(() async {
        await log.record('p', _ev(ActivityType.labeled, now.subtract(const Duration(days: 1)), item: 'd0'));
        await log.record('p', _ev(ActivityType.labeled, now.subtract(const Duration(minutes: 5)), item: 'd1', actor: _bob));
        await log.record('p', _ev(ActivityType.reviewApproved, now, count: 2));
        await log.recordProgress('p', complete: 1, warning: 0, total: 3, at: now.subtract(const Duration(days: 1)));
        await log.recordProgress('p', complete: 2, warning: 0, total: 3, at: now);
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ActivityPage(projectId: 'p'),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }

      expect(find.byKey(const Key('progress-trend')), findsOneWidget);
      expect(find.text('+1 today'), findsOneWidget);
      expect(find.text('2 / 3'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.text('Approved 2 items'), findsOneWidget);
      expect(find.text('Labeled d1.png'), findsOneWidget);
      expect(find.text('Alice 3'), findsOneWidget, reason: '확인 2건 + 라벨 1건');
      expect(find.text('Bob 1'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('activity-actor-u2')));
      await tester.pump();
      expect(find.text('Labeled d1.png'), findsOneWidget);
      expect(find.text('Labeled d0.png'), findsNothing);
      expect(find.text('Approved 2 items'), findsNothing);
    });
  });
}

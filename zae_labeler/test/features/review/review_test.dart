import 'package:flutter/foundation.dart';

// test/features/review/review_test.dart
//
// 검수·통계: 검수 표시 저장 형식, 통계 계산, 필터, 화면 동작.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/core/models/label/label_fingerprint.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/features/project/application/project_di.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/label/application/export/label_exporter.dart';
import 'package:zae_labeler/src/features/label/presentation/pages/labeling_page.dart';
import 'package:zae_labeler/src/features/project/application/project_providers.dart';
import 'package:zae_labeler/src/features/review/domain/project_stats.dart';
import 'package:zae_labeler/src/features/review/presentation/review_page.dart';
import 'package:zae_labeler/src/features/review/presentation/widgets/review_item_tile.dart';
import 'package:zae_labeler/src/features/review/presentation/widgets/review_gallery.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

final _t = DateTime(2026, 1, 1);

Project _bboxProject({ProjectReview review = ProjectReview.empty}) => Project(
  id: 'p',
  name: 'Street',
  mode: LabelingMode.boundingBox,
  classes: const ['car', 'person'],
  dataInfos: [for (var i = 0; i < 4; i++) DataInfo(id: 'd$i', fileName: 'img_$i.png')],
  review: review,
);

List<LabelModel> _bboxLabels() => [
  BoundingBoxLabelModel(
    dataId: 'd0',
    labeledAt: _t,
    label: const [
      BoundingBox(classLabel: 'car', x: .1, y: .1, w: .2, h: .2),
      BoundingBox(classLabel: 'car', x: .5, y: .5, w: .2, h: .2),
    ],
  ),
  BoundingBoxLabelModel(
    dataId: 'd1',
    labeledAt: _t,
    label: const [BoundingBox(classLabel: 'person', x: .1, y: .1, w: .2, h: .2)],
  ),
  // 프로젝트에서 지운 클래스 → 경고
  BoundingBoxLabelModel(
    dataId: 'd2',
    labeledAt: _t,
    label: const [BoundingBox(classLabel: 'bus', x: .1, y: .1, w: .2, h: .2)],
  ),
];

/// 편집 검증(파일 경로 필수)을 통과하도록 경로를 채웁니다.
Project withPaths(Project p) => p.copyWith(
  dataInfos: [for (final d in p.dataInfos) DataInfo(id: d.id, fileName: d.fileName, filePath: '/tmp/${d.fileName}')],
);

void main() {
  group('ProjectReview 저장 형식', () {
    test('상태별로 묶어 저장하고 그대로 읽는다', () {
      final r = ProjectReview.empty
          .set('b', const ReviewMark.approved())
          .set('a', const ReviewMark.approved())
          .set('c', const ReviewMark(ReviewStatus.needsFix, '박스가 큼'));
      expect(r.toJson(), {
        'approved': ['a', 'b'],
        'needs_fix': {'c': '박스가 큼'},
      });
      final back = ProjectReview.fromJson(r.toJson());
      expect(back['a'], const ReviewMark.approved());
      expect(back['c'], const ReviewMark(ReviewStatus.needsFix, '박스가 큼'));
      expect(back.set('a', null)['a'], isNull);
    });

    test('Project JSON: 표시가 없으면 review 키를 쓰지 않고(기존 문서와 동일), 있으면 왕복된다', () {
      expect(_bboxProject().toJson().containsKey('review'), isFalse);
      final p = _bboxProject(review: ProjectReview.empty.set('d1', const ReviewMark(ReviewStatus.needsFix, 'x')));
      final back = Project.fromJson(p.toJson());
      expect(back.review['d1']?.status, ReviewStatus.needsFix);
      expect(back.copyWith(name: 'n').review['d1']?.note, 'x', reason: 'copyWith가 검수 표시를 유지');
      expect(Project.fromJson({'id': 'x', 'name': 'x', 'mode': 'boundingBox'}).review.isEmpty, isTrue);
    });
  });

  group('통계', () {
    test('바운딩 박스: 상태·검수 수, 클래스별 항목 수와 상자 수, 프로젝트에 없는 클래스', () {
      final review = ProjectReview.empty.set('d0', const ReviewMark.approved()).set('d2', const ReviewMark(ReviewStatus.needsFix));
      final s = computeProjectStats(_bboxProject(review: review), _bboxLabels());
      expect((s.total, s.complete, s.warning, s.incomplete), (4, 2, 1, 1));
      // 미검수는 라벨이 있는 것만 셉니다(라벨 없는 항목은 검수할 것이 없음)
      expect((s.approved, s.needsFix, s.unreviewed, s.labeledUnreviewed), (1, 1, 1, 1));
      final byName = {for (final c in s.classes) c.name: c};
      expect((byName['car']!.items, byName['car']!.instances), (1, 2));
      expect((byName['person']!.items, byName['person']!.instances), (1, 1));
      expect(byName['bus']!.unknown, isTrue);
      expect(s.classes.map((c) => c.name), ['car', 'person', 'bus'], reason: '프로젝트 순서 다음에 모르는 클래스');
      expect(s.items[0].counts, {'car': 2});
    });

    test('다중 분류: 항목마다 클래스 하나씩 센다', () {
      final p = Project(
        id: 'm',
        name: 'm',
        mode: LabelingMode.multiClassification,
        classes: const ['a', 'b'],
        dataInfos: const [
          DataInfo(id: 'x', fileName: 'x'),
          DataInfo(id: 'y', fileName: 'y'),
        ],
      );
      final s = computeProjectStats(p, [
        MultiClassificationLabelModel(dataId: 'x', labeledAt: _t, label: const {'a', 'b'}),
        MultiClassificationLabelModel(dataId: 'y', labeledAt: _t, label: const {'a'}),
      ]);
      expect({for (final c in s.classes) c.name: c.items}, {'a': 2, 'b': 1});
      expect(s.complete, 2);
    });

    test('교차 분류: 쌍 단위(이름은 a ↔ b, 키는 pairId)', () {
      final p = Project(
        id: 'c',
        name: 'c',
        mode: LabelingMode.crossClassification,
        classes: const ['same', 'diff'],
        dataInfos: const [
          DataInfo(id: 'x', fileName: 'X'),
          DataInfo(id: 'y', fileName: 'Y'),
          DataInfo(id: 'z', fileName: 'Z'),
        ],
      );
      final s = computeProjectStats(p, [
        CrossClassificationLabelModel(
          dataId: 'x_y',
          labeledAt: _t,
          label: const CrossDataPair(sourceId: 'x', targetId: 'y', relation: 'same'),
        ),
      ]);
      expect(s.total, 3);
      expect(s.items.first.name, 'X ↔ Y');
      expect(s.items.first.id, 'x_y');
      expect(s.items.first.classes, {'same'});
      expect(s.complete, 1);
    });

    test('AI 초벌 정확도: 그대로 확인 / 고친 뒤 확인 / 대기, 고친 초벌 필터', () {
      final review = ProjectReview.empty
          .set('d0', const ReviewMark(ReviewStatus.aiSuggested, 'claude'))
          .set('d1', const ReviewMark(ReviewStatus.aiSuggested, 'claude', true))
          .set('d2', const ReviewMark(ReviewStatus.aiSuggested, 'claude', true))
          .set('d0', const ReviewMark.approved())
          .set('d1', const ReviewMark.approved());
      final s = computeProjectStats(_bboxProject(review: review), _bboxLabels());
      expect((s.aiAsIs, s.aiEdited, s.aiSuggested, s.aiEditedAll), (1, 1, 1, 2));
      expect(s.aiAcceptRate, 0.5);
      expect([for (final i in filterReviewItems(s.items, review: ReviewFilter.aiEdited)) i.id], ['d1', 'd2']);
    });

    test('reviewItemOf는 전체 통계의 항목과 같다', () {
      final review = ProjectReview.empty.set('d1', const ReviewMark(ReviewStatus.needsFix, 'x'));
      final p = _bboxProject(review: review);
      final labels = _bboxLabels();
      final byId = {for (final m in labels) m.dataId: m};
      final units = reviewUnitsOf(p);
      for (final it in computeProjectStats(p, labels).items) {
        final one = reviewItemOf(p, it.index, it.id, units[it.index].$2, byId[it.id]);
        expect((one.id, one.name, one.status, one.mark), (it.id, it.name, it.status, it.mark));
        expect(one.counts, it.counts);
      }
    });

    test('필터: 상태·검수·클래스·이름', () {
      final review = ProjectReview.empty.set('d1', const ReviewMark(ReviewStatus.needsFix));
      final items = computeProjectStats(_bboxProject(review: review), _bboxLabels()).items;
      List<String> ids(List<ReviewItem> l) => [for (final i in l) i.id];
      expect(ids(filterReviewItems(items, status: StatusFilter.incomplete)), ['d3']);
      expect(ids(filterReviewItems(items, status: StatusFilter.warning)), ['d2']);
      expect(ids(filterReviewItems(items, review: ReviewFilter.needsFix)), ['d1']);
      expect(ids(filterReviewItems(items, review: ReviewFilter.unreviewed, classFilter: 'car')), ['d0']);
      expect(ids(filterReviewItems(items, query: 'IMG_2')), ['d2']);
      expect(ids(filterReviewItems(items, review: ReviewFilter.disputed, disputed: {'d0', 'd2'})), ['d0', 'd2']);
      expect(filterReviewItems(items, review: ReviewFilter.disputed), isEmpty);
    });
  });

  test('내보내기: 확인한 항목만', () async {
    final p = _bboxProject(review: ProjectReview.empty.set('d1', const ReviewMark.approved()).set('d0', const ReviewMark(ReviewStatus.needsFix)));
    final exporter = LabelExporter(project: p, labels: {for (final m in _bboxLabels()) m.dataId: m}, readData: (_) async => null);
    final all = utf8.decode((await exporter.build(const ExportOptions(formats: {ExportFormat.csv}))).bytes);
    final approved = utf8.decode((await exporter.build(const ExportOptions(formats: {ExportFormat.csv}, approvedOnly: true))).bytes);
    expect(all, allOf(contains('img_0.png'), contains('img_1.png')));
    expect(approved, contains('img_1.png'));
    expect(approved, isNot(contains('img_0.png')));
    expect(approved, isNot(contains('img_2.png')));
  });

  test('내보내기·통계: 확인한 뒤 라벨이 바뀐 항목은 확인으로 치지 않음', () async {
    final labels = {for (final m in _bboxLabels()) m.dataId: m};
    // d1은 확인할 때와 지금 라벨이 다름(지문 불일치), d2는 확인할 때 그대로
    final review = ProjectReview.empty.set('d1', const ReviewMark.approved('stale000000')).set('d2', ReviewMark.approved(labelFingerprint(labels['d2'])));
    final p = _bboxProject(review: review);
    final exporter = LabelExporter(project: p, labels: labels, readData: (_) async => null);
    final approved = utf8.decode((await exporter.build(const ExportOptions(formats: {ExportFormat.csv}, approvedOnly: true))).bytes);
    expect(approved, contains('img_2.png'));
    expect(approved, isNot(contains('img_1.png')));

    final items = computeProjectStats(p, labels.values.toList()).items;
    final d1 = items.firstWhere((i) => i.id == 'd1');
    expect(d1.mark, isNull);
    expect(d1.changedSinceApproval, isTrue);
    expect([for (final i in filterReviewItems(items, review: ReviewFilter.unreviewed)) i.id], contains('d1'), reason: '다시 검수할 목록에 들어감');
  });

  test('내보내기: 검수 대기 항목 빼기(라벨 없이 남기지 않고 항목째)', () async {
    final exporter = LabelExporter(project: _bboxProject(), labels: {for (final m in _bboxLabels()) m.dataId: m}, readData: (_) async => null);
    final out = utf8.decode((await exporter.build(const ExportOptions(formats: {ExportFormat.csv}, labeledOnly: false, excludeIds: {'d1'}))).bytes);
    expect(out, contains('img_0.png'));
    expect(out, isNot(contains('img_1.png')));
  });

  group('검수 표시 저장', () {
    test('setReviewMark/setReviewMarks는 프로젝트 정보로 저장되고, 모드를 바꾸면 지워진다', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = InMemoryStorageHelper()..projects = [_bboxProject()];
      final c = ProviderContainer(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(c.dispose);
      await c.read(projectListProvider.future);
      final n = c.read(projectListProvider.notifier);

      await n.setReviewMark('p', 'd0', const ReviewMark(ReviewStatus.needsFix, 'fix'));
      await n.setReviewMarks('p', {'d1': const ReviewMark.approved(), 'd2': const ReviewMark.approved()});
      final saved = (await storage.loadProjectList()).single.review;
      expect(saved['d0']?.note, 'fix');
      expect(saved['d2']?.status, ReviewStatus.approved);

      final edited = await c
          .read(projectUseCasesProvider)
          .editor
          .changeMode(withPaths((await storage.loadProjectList()).single), LabelingMode.singleClassification);
      expect(edited.review.isEmpty, isTrue);
    });
  });

  group('화면', () {
    late ProviderContainer c;
    late InMemoryStorageHelper storage;

    Future<void> pump(WidgetTester tester, Widget home, {Size size = const Size(1200, 900), List<String> firstSteps = const ['tip:review']}) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({
        'labeling_guide_seen': const ['box', 'item', 'mask', 'pair', 'point', 'polygon', 'textSpan', 'timeSpan'],
        'first_steps': firstSteps,
      });
      final prefs = await SharedPreferences.getInstance();
      storage = InMemoryStorageHelper()
        ..projects = [_bboxProject()]
        ..seed('p', _bboxLabels());
      c = ProviderContainer(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
          sharedPreferencesProvider.overrideWithValue(prefs),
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
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
    }

    testWidgets('처음 열면 검수 안내 띠가 한 번 보이고, 검수를 해 본 것으로 기록한다', (tester) async {
      await pump(tester, const ReviewPage(projectId: 'p'), firstSteps: const []);
      expect(find.byKey(const Key('review-first-tip')), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('first_steps'), contains('review'));
      await tester.tap(find.byKey(const Key('guide-banner-close')));
      await tester.pump();
      expect(find.byKey(const Key('review-first-tip')), findsNothing);
      expect(prefs.getStringList('first_steps'), contains('tip:review'));
    });

    testWidgets('사용법(?) 버튼이 검수 안내를 연다', (tester) async {
      await pump(tester, const ReviewPage(projectId: 'p'));
      await tester.tap(find.byKey(const Key('guide-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('guide-dialog')), findsOneWidget);
      expect(find.text('Using the review screen'), findsOneWidget);
      expect(find.text('From labeling to approval'), findsWidgets, reason: '첫 장은 작업 흐름 그림');
      expect(find.byKey(const ValueKey('guide-scene-work-cycle')), findsOneWidget);
      await tester.tap(find.byKey(const Key('guide-next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('See it at a glance'), findsOneWidget);
    });

    testWidgets('요약·클래스 분포·목록을 보여주고, 수정 필요 표시와 필터가 동작한다', (tester) async {
      await pump(tester, const ReviewPage(projectId: 'p'));
      expect(find.text('Review & stats'), findsOneWidget);
      expect(find.text('img_0.png'), findsOneWidget);
      expect(find.textContaining('car ×2', findRichText: true), findsOneWidget);
      expect(find.text('1 item, 2 boxes'), findsOneWidget);
      expect(find.text('No label'), findsOneWidget);

      // img_1을 바로 수정 필요로(메모 창 없이) → 알림의 "메모 달기"로 메모는 나중에
      final row = find.ancestor(of: find.text('img_1.png'), matching: find.byType(ListTile));
      await tester.tap(find.descendant(of: row, matching: find.byIcon(LucideIcons.flag)));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing, reason: '메모 없이 바로 표시');
      expect((await storage.loadProjectList()).single.review['d1']?.status, ReviewStatus.needsFix);
      expect((await storage.loadProjectList()).single.review['d1']?.note, '');
      expect(find.byType(SnackBar), findsNothing, reason: '알림 없이 바로');

      // 줄의 메모 버튼 → 메모 창: 자주 쓰는 사유 칩 + 직접 쓰기
      await tester.tap(find.byKey(const ValueKey('review-note-d1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('needs-fix-note-dialog')), findsOneWidget);
      expect(find.text('img_1.png'), findsWidgets, reason: '어느 항목 메모인지');
      await tester.tap(find.byKey(const ValueKey('needs-fix-reason-1')));
      await tester.pump();
      expect(tester.widget<TextField>(find.byKey(const Key('needs-fix-note-field'))).controller!.text, 'Loose edges');
      await tester.enterText(find.byKey(const Key('needs-fix-note-field')), 'person box too loose');
      await tester.tap(find.byKey(const Key('needs-fix-note-save')));
      await tester.pumpAndSettle();
      expect(find.text('person box too loose'), findsOneWidget);
      expect((await storage.loadProjectList()).single.review['d1']?.note, 'person box too loose');

      // 메모 지우기(표시는 그대로)
      await tester.tap(find.byKey(const ValueKey('review-note-d1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('needs-fix-note-delete')));
      await tester.pumpAndSettle();
      expect((await storage.loadProjectList()).single.review['d1']?.status, ReviewStatus.needsFix);
      expect((await storage.loadProjectList()).single.review['d1']?.note, '');

      await tester.tap(find.byKey(const ValueKey('review-note-d1')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('needs-fix-note-field')), 'person box too loose');
      await tester.tap(find.byKey(const Key('needs-fix-note-save')));
      await tester.pumpAndSettle();

      // 수정 필요 칩 → 그 항목만
      await tester.tap(find.text('Needs fix').first);
      await tester.pumpAndSettle();
      expect(find.text('img_0.png'), findsNothing);
      expect(find.text('img_1.png'), findsOneWidget);

      // 필터 해제 후 보이는 항목 모두 확인 → 라벨 있고 검수 안 한 d0, d2
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Approve shown'));
      await tester.pumpAndSettle();
      expect(find.text('Mark 2 labeled items in this list as approved?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Approve'));
      await tester.pumpAndSettle();
      final review = (await storage.loadProjectList()).single.review;
      expect(review['d0']?.status, ReviewStatus.approved);
      expect(review['d2']?.status, ReviewStatus.approved);
      expect(review['d1']?.status, ReviewStatus.needsFix, reason: '이미 표시한 항목은 그대로');
      expect(review['d3'], isNull, reason: '라벨 없는 항목은 확인하지 않음');
      // 라벨 없는 줄에는 확인 버튼이 없고, 확인할 것이 남지 않으면 일괄 확인도 꺼짐
      expect(find.byKey(const ValueKey('review-approve-d0')), findsOneWidget);
      expect(find.byKey(const ValueKey('review-approve-d3')), findsNothing);
      expect(tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Approve shown')).onPressed, isNull);

      // 일괄 확인도 되돌리기로 한 번에 되돌림(이미 있던 수정 필요 표시는 그대로)
      expect(find.text('Approved 2 items'), findsWidgets);
      await tester.tap(find.byKey(const Key('review-undo')).first);
      await tester.pumpAndSettle();
      final undone = (await storage.loadProjectList()).single.review;
      expect(undone['d0'], isNull);
      expect(undone['d2'], isNull);
      expect(undone['d1']?.status, ReviewStatus.needsFix);

      // 줄의 확인 버튼 → 되돌리기
      await tester.tap(find.byKey(const ValueKey('review-approve-d0')));
      await tester.pumpAndSettle();
      expect((await storage.loadProjectList()).single.review['d0']?.status, ReviewStatus.approved);
      expect(find.text('Approved: img_0.png'), findsWidgets);
      await tester.tap(find.byKey(const Key('review-undo')).first);
      await tester.pumpAndSettle();
      expect((await storage.loadProjectList()).single.review['d0'], isNull);
    });

    testWidgets('AI 초벌만 볼 때: 사람이 고치지 않은 초벌만 한꺼번에 버리고, 되돌리기로 살린다', (tester) async {
      await pump(tester, const ReviewPage(projectId: 'p'));
      await c.read(projectListProvider.future);
      await c.read(projectListProvider.notifier).setReviewMarks('p', {
        'd0': const ReviewMark(ReviewStatus.aiSuggested, 'AI'),
        'd1': const ReviewMark(ReviewStatus.aiSuggested, 'AI', true),
      });
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('review-discard-drafts')), findsNothing, reason: 'AI 초벌만 볼 때만');

      await tester.tap(find.byKey(const Key('filter-review')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('AI suggestion').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('review-discard-drafts')));
      await tester.pumpAndSettle();
      expect(find.textContaining('1 AI drafts that no one has changed'), findsOneWidget);
      await tester.tap(find.byKey(const Key('review-discard-ok')));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();

      final review = c.read(projectListProvider).value!.single.review;
      expect(review['d0'], isNull);
      expect(review['d1']?.edited, isTrue, reason: '사람이 고친 초벌은 그대로');
      expect(storage.stored('p', 'd0')?.isLabeled ?? false, isFalse);
      expect(storage.stored('p', 'd1')?.isLabeled, isTrue);

      await tester.tap(find.byKey(const Key('review-discard-undo')));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(c.read(projectListProvider).value!.single.review['d0']?.status, ReviewStatus.aiSuggested);
      expect(storage.stored('p', 'd0')?.isLabeled, isTrue);
    });

    testWidgets('AI 초벌만 볼 때: 확신을 보여 주고, 확신 낮은 순으로 정렬(점수 없는 것은 뒤로)', (tester) async {
      await pump(tester, const ReviewPage(projectId: 'p'));
      await c.read(projectListProvider.future);
      await c.read(projectListProvider.notifier).setReviewMarks('p', {
        'd0': const ReviewMark(ReviewStatus.aiSuggested, 'Claude'),
        'd1': const ReviewMark(ReviewStatus.aiSuggested, 'YOLO', false, 88),
        'd2': const ReviewMark(ReviewStatus.aiSuggested, 'YOLO', false, 31),
      });
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('review-sort-confidence')), findsNothing, reason: 'AI 초벌만 볼 때만');

      await tester.tap(find.byKey(const Key('filter-review')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('AI suggestion').last);
      await tester.pumpAndSettle();
      expect(find.text('Confidence 31%'), findsOneWidget);
      expect(find.text('No score'), findsOneWidget);
      double y(String id) => tester.getTopLeft(find.byKey(ValueKey('review-confidence-$id'))).dy;
      expect(y('d0') < y('d1') && y('d1') < y('d2'), isTrue, reason: '처음에는 원래 순서');

      await tester.tap(find.byKey(const Key('review-sort-confidence')));
      await tester.pumpAndSettle();
      expect(y('d2') < y('d1') && y('d1') < y('d0'), isTrue, reason: '31% → 88% → 점수 없음');
    });

    testWidgets('넓은 화면: 오른쪽 미리보기, 줄을 누르면 고르고 그 자리에서 확인하면 다음으로', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        await pump(tester, const ReviewPage(projectId: 'p'), size: const Size(1440, 900));
        final panel = find.byKey(const Key('review-preview'));
        expect(panel, findsOneWidget);
        // 처음에는 첫 항목을 보여 줌
        expect(find.descendant(of: panel, matching: find.text('img_0.png')), findsOneWidget);
        expect(find.descendant(of: panel, matching: find.text('2 of 4')), findsNothing);

        // 줄을 누르면 라벨링 화면으로 가지 않고 미리보기만 바뀜
        await tester.tap(find.text('img_1.png').first);
        await tester.pumpAndSettle();
        expect(find.byType(ReviewPage), findsOneWidget);
        expect(find.descendant(of: panel, matching: find.text('img_1.png')), findsOneWidget);
        expect(find.descendant(of: panel, matching: find.text('2 of 4')), findsOneWidget);

        // 이전·다음
        await tester.tap(find.byKey(const Key('review-preview-prev')));
        await tester.pumpAndSettle();
        expect(find.descendant(of: panel, matching: find.text('img_0.png')), findsOneWidget);

        // 미리보기에서 확인 → 저장되고 다음에 확인할 항목(d1)으로
        await tester.tap(find.byKey(const Key('review-preview-approve')));
        await tester.pumpAndSettle();
        expect((await storage.loadProjectList()).single.review['d0']?.status, ReviewStatus.approved);
        expect(find.descendant(of: panel, matching: find.text('img_1.png')), findsOneWidget);

        // 미리보기에서 수정 필요 → 메모 카드 "메모 달기" → 저장하면 카드에 메모
        await tester.tap(find.byKey(const Key('review-preview-fix')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('needs-fix-note-dialog')), findsNothing, reason: '메모 창 없이 바로');
        expect(find.byKey(const Key('review-preview-note')), findsOneWidget);
        await tester.tap(find.byKey(const Key('review-preview-note')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('needs-fix-note-field')), 'missing a car');
        await tester.tap(find.byKey(const Key('needs-fix-note-save')));
        await tester.pumpAndSettle();
        expect((await storage.loadProjectList()).single.review['d1']?.note, 'missing a car');
        expect(find.descendant(of: find.byKey(const Key('review-preview-note')), matching: find.text('missing a car')), findsOneWidget);

        // 라벨 없는 항목은 확인 버튼이 없음
        await tester.tap(find.text('img_3.png').first);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('review-preview-approve')), findsNothing);
        expect(find.byKey(const Key('review-preview-next')), findsOneWidget);
        expect(tester.widget<IconButton>(find.byKey(const Key('review-preview-next'))).onPressed, isNull, reason: '마지막 항목');
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('격자·클래스별 보기: 칸에서 확인, 클래스별로 묶고, 고른 보기를 기억', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        await pump(tester, const ReviewPage(projectId: 'p'));
        await tester.tap(find.byTooltip('Grid'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('review-grid-d0')), findsOneWidget);
        expect(find.byType(ReviewItemTile), findsNothing);
        expect(find.byKey(const ValueKey('review-grid-approve-d3')), findsNothing, reason: '라벨 없는 칸은 확인 버튼 없음');
        await tester.tap(find.byKey(const ValueKey('review-grid-approve-d0')));
        await tester.pumpAndSettle();
        expect((await storage.loadProjectList()).single.review['d0']?.status, ReviewStatus.approved);
        expect(c.read(sharedPreferencesProvider).getString('review.view'), 'grid');

        // 수정 필요 칸은 오른쪽 위 모서리가 접히고, 누르면 메모
        final row1 = c.read(projectListProvider.notifier);
        await tester.runAsync(() => row1.setReviewMark('p', 'd1', const ReviewMark(ReviewStatus.needsFix)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('review-note-corner-d1')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('needs-fix-note-field')), 'wrong class');
        await tester.tap(find.byKey(const Key('needs-fix-note-save')));
        await tester.pumpAndSettle();
        expect((await storage.loadProjectList()).single.review['d1']?.note, 'wrong class');
        expect(find.byKey(const ValueKey('review-note-corner-d0')), findsNothing, reason: '수정 필요가 아니면 모서리 없음');

        await tester.tap(find.byTooltip('By class'));
        await tester.pumpAndSettle();
        for (final g in ['car', 'person', 'bus']) {
          expect(find.byKey(ValueKey('review-group-$g')), findsOneWidget, reason: '묶음 $g');
        }

        // 키보드 이동은 격자에서도(→)
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(tester.widget<ReviewGridTile>(find.byKey(const ValueKey('tile-car-d0'))).selected, isTrue);

        // 라벨 없는 항목은 맨 끝 묶음
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('review-group-')),
          300,
          scrollable: find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first,
        );
        expect(find.byKey(const ValueKey('tile--d3')), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('데스크톱 키보드: J/K·↑↓로 줄을 고르고 A로 확인, F로 바로 수정 필요', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        await pump(tester, const ReviewPage(projectId: 'p'));
        expect(find.byKey(const Key('review-input-hint')), findsOneWidget);
        expect(find.text('↑↓ / J K: move, Enter: open, A: approve, F: needs fix'), findsOneWidget);
        ListTile tileOf(String name) => tester.widget<ListTile>(find.ancestor(of: find.text(name), matching: find.byType(ListTile)));

        await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
        await tester.pumpAndSettle();
        expect(tileOf('img_0.png').selected, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
        await tester.pumpAndSettle();
        expect((await storage.loadProjectList()).single.review['d0']?.status, ReviewStatus.approved);
        expect(find.byKey(const Key('review-undo-snack')), findsWidgets, reason: '확인 뒤 되돌리기');

        // 확인하면 다음에 확인할 줄로 바로 옮겨짐
        expect(tileOf('img_1.png').selected, isTrue);
        expect(tileOf('img_0.png').selected, isFalse);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing, reason: '메모 창 없이 바로 수정 필요');
        expect((await storage.loadProjectList()).single.review['d1']?.status, ReviewStatus.needsFix);

        // 검색 칸에 글자를 칠 때는 단축키로 처리하지 않음
        await tester.tap(find.byType(TextField).first);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
        await tester.pumpAndSettle();
        expect((await storage.loadProjectList()).single.review['d0']?.status, ReviewStatus.approved, reason: '그대로(토글되지 않음)');
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('휴대폰: 항목 | 요약 탭, 요약 숫자를 누르면 항목 탭으로, 줄을 밀어 확인·수정 필요', (tester) async {
      await pump(tester, const ReviewPage(projectId: 'p'), size: const Size(390, 844));
      expect(find.byKey(const Key('review-tab-items')), findsOneWidget);
      expect(find.text('img_0.png'), findsOneWidget, reason: '항목 탭이 먼저');
      expect(find.text('Swipe right to approve, left to mark needs fix'), findsOneWidget);

      // 오른쪽으로 밀면 확인, 줄은 그대로 남음
      await tester.drag(find.text('img_0.png'), const Offset(300, 0));
      await tester.pumpAndSettle();
      expect((await storage.loadProjectList()).single.review['d0']?.status, ReviewStatus.approved);
      expect(find.text('img_0.png'), findsOneWidget);

      // 왼쪽으로 밀면 바로 수정 필요
      await tester.drag(find.text('img_2.png'), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect((await storage.loadProjectList()).single.review['d2']?.status, ReviewStatus.needsFix);

      // 휴대폰에서 메모는 아래에서 올라오는 시트
      await tester.tap(find.byKey(const ValueKey('review-note-d2')));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.enterText(find.byKey(const Key('needs-fix-note-field')), 'blurry');
      await tester.tap(find.byKey(const Key('needs-fix-note-save')));
      await tester.pumpAndSettle();
      expect((await storage.loadProjectList()).single.review['d2']?.note, 'blurry');

      // 요약 탭에서 '확인됨' 숫자 → 걸러진 항목 탭
      await tester.tap(find.byKey(const Key('review-tab-summary')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Approved').first);
      await tester.pumpAndSettle();
      expect(find.text('img_0.png'), findsOneWidget);
      expect(find.text('img_1.png'), findsNothing);
      expect(find.text('img_2.png'), findsNothing);
    });

    testWidgets('라벨링 화면: 지정한 위치로 열고, A/F 키로 검수 표시를 토글한다', (tester) async {
      await pump(tester, LabelingPage(project: _bboxProject(), initialIndex: 2));
      await tester.pumpAndSettle();
      expect(find.textContaining('3 / 4'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.pumpAndSettle();
      expect((await storage.loadProjectList()).single.review['d2']?.status, ReviewStatus.approved);
      expect(find.byIcon(LucideIcons.badgeCheck), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.pumpAndSettle();
      expect((await storage.loadProjectList()).single.review['d2']?.status, ReviewStatus.needsFix);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.pumpAndSettle();
      expect((await storage.loadProjectList()).single.review['d2'], isNull);
    });
  });
}

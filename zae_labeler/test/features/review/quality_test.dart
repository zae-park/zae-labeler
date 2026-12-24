// test/features/review/quality_test.dart
//
// 공동 작업 품질: 모드별 일치도, Cohen's kappa, 검수한 사람 기록(하위 호환), 멤버별 지표.
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/features/cloud/application/collab_providers.dart';
import 'package:zae_labeler/src/features/cloud/domain/shared_project.dart';
import 'package:zae_labeler/src/features/review/presentation/quality_card.dart';

import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/review/domain/label_agreement.dart';
import 'package:zae_labeler/src/features/review/domain/quality_stats.dart';
import 'package:zae_labeler/src/features/review/domain/project_stats.dart';
import 'package:zae_labeler/src/features/review/application/review_providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/features/cloud/domain/label_dispute.dart';

final _t = DateTime(2026, 1, 1);

void main() {
  group('일치도', () {
    test('분류·다중 분류', () {
      SingleClassificationLabelModel s(String c) => SingleClassificationLabelModel(dataId: 'd', label: c, labeledAt: _t);
      expect(labelAgreement(s('cat'), s('cat')), 1);
      expect(labelAgreement(s('cat'), s('dog')), 0);
      MultiClassificationLabelModel m(Set<String> c) => MultiClassificationLabelModel(dataId: 'd', label: c, labeledAt: _t);
      expect(labelAgreement(m({'a', 'b'}), m({'b', 'c'})), closeTo(1 / 3, 1e-9));
      expect(labelAgreement(m({}), m({})), 1);
      expect(labelAgreement(s('a'), m({'a'})), 0, reason: '모드가 다르면 0');
    });

    test('상자: 같은 클래스·IoU ≥ 0.5로 짝지은 F1', () {
      BoundingBoxLabelModel b(List<BoundingBox> l) => BoundingBoxLabelModel(dataId: 'd', label: l, labeledAt: _t);
      const car = BoundingBox(classLabel: 'car', x: 0.1, y: 0.1, w: 0.4, h: 0.4);
      const carShift = BoundingBox(classLabel: 'car', x: 0.15, y: 0.1, w: 0.4, h: 0.4);
      const person = BoundingBox(classLabel: 'person', x: 0.6, y: 0.6, w: 0.2, h: 0.2);
      expect(labelAgreement(b([car, person]), b([carShift, person])), 1);
      expect(labelAgreement(b([car, person]), b([carShift])), closeTo(2 / 3, 1e-9));
      expect(labelAgreement(b([car]), b([car.copyWith(classLabel: 'person')])), 0);
      expect(labelAgreement(b([]), b([])), 1);
    });

    test('구간·세그멘테이션·키포인트', () {
      TimeSpanLabelModel t(List<TimeSpan> l) => TimeSpanLabelModel(dataId: 'd', label: l, labeledAt: _t);
      expect(labelAgreement(t(const [TimeSpan(start: 0, end: 10, classLabel: 'a')]), t(const [TimeSpan(start: 2, end: 10, classLabel: 'a')])), 1);
      expect(labelAgreement(t(const [TimeSpan(start: 0, end: 10, classLabel: 'a')]), t(const [TimeSpan(start: 8, end: 20, classLabel: 'a')])), 0);
      expect(rangeIoU(0, 10, 5, 15), closeTo(5 / 15, 1e-9));

      MultiClassSegmentationLabelModel g(Map<String, Set<(int, int)>> cells) => MultiClassSegmentationLabelModel(
        dataId: 'd',
        labeledAt: _t,
        label: SegmentationData(
          segments: {for (final e in cells.entries) e.key: Segment(indices: e.value, classLabel: e.key)},
        ),
      );
      expect(
        labelAgreement(
          g({
            'sky': {(0, 0), (0, 1)},
          }),
          g({
            'sky': {(0, 1), (0, 2)},
          }),
        ),
        closeTo(1 / 3, 1e-9),
      );

      KeypointLabelModel k(double x) => KeypointLabelModel(
        dataId: 'd',
        labeledAt: _t,
        label: [
          KeypointInstance([Keypoint(name: 'nose', x: x, y: 0.5)]),
        ],
      );
      expect(labelAgreement(k(0.5), k(0.52)), 1);
      expect(labelAgreement(k(0.5), k(0.7)), 0);
    });

    test("Cohen's kappa", () {
      expect(cohenKappa(const []), isNull);
      expect(cohenKappa(const [('a', 'a'), ('b', 'b')]), 1);
      // 관찰 일치 0.5, 기대 일치 0.5 → 0
      expect(cohenKappa(const [('a', 'a'), ('a', 'b'), ('b', 'a'), ('b', 'b')]), closeTo(0, 1e-9));
      expect(cohenKappa(const [('a', 'a'), ('a', 'a')]), 1, reason: '모두 같은 한 클래스');
    });
  });

  group('검수한 사람', () {
    test('기존 JSON(reviewed_by 없음)은 그대로, 로그인한 검수만 기록, AI 제안·지우기는 기록 안 함', () {
      final old = {
        'approved': ['d1'],
        'needs_fix': {'d2': 'blur'},
      };
      final r = ProjectReview.fromJson(old);
      expect(r.reviewers, isEmpty);
      expect(r.toJson(), old);

      var next = r.set('d3', const ReviewMark.approved(), by: 'u1');
      next = next.set('d4', const ReviewMark(ReviewStatus.aiSuggested, 'bot'), by: 'u1');
      next = next.set('d1', const ReviewMark(ReviewStatus.needsFix, 'x'), by: 'u2');
      expect(next.reviewers, {'d3': 'u1', 'd1': 'u2'});
      expect(ProjectReview.fromJson(next.toJson()).reviewers, next.reviewers);
      expect(next.set('d3', null, by: 'u1').reviewers, {'d1': 'u2'});
      expect(next.set('d1', const ReviewMark.approved()).reviewers.containsKey('d1'), isFalse, reason: '로그인 전 검수는 사람을 지움');
    });
  });

  group('멤버별 지표', () {
    Map<String, dynamic> entry(String id, String cls) => {
      'data_id': id,
      'labeled_at': _t.toIso8601String(),
      'mode': 'singleClassification',
      'label_data': {'label': cls},
    };

    test('라벨·확인 비율·수정 필요·검수·충돌 일치도', () {
      var review = ProjectReview.empty;
      review = review.set('d1', const ReviewMark.approved(), by: 'rev');
      review = review.set('d2', const ReviewMark(ReviewStatus.needsFix, 'x'), by: 'rev');
      review = review.set('d3', const ReviewMark.approved(), by: 'rev');
      final p = Project(id: 'p', name: 'P', mode: LabelingMode.singleClassification, classes: const ['a', 'b'], review: review);
      final report = computeQuality(
        project: p,
        labelBy: const {'d1': 'alice', 'd2': 'alice', 'd3': 'bob', 'd4': 'bob', 'd5': 'bob'},
        disputes: {
          'd4': LabelDispute(itemId: 'd4', entries: {'alice': entry('d4', 'a'), 'bob': entry('d4', 'b')}, createdAt: _t, updatedAt: _t),
          'd5': LabelDispute(itemId: 'd5', entries: {'alice': entry('d5', 'a'), 'bob': entry('d5', 'a')}, createdAt: _t, updatedAt: _t, resolved: true),
          'bad': LabelDispute(
            itemId: 'bad',
            entries: {
              'alice': const {'x': 1},
              'bob': entry('bad', 'a'),
            },
            createdAt: _t,
            updatedAt: _t,
          ),
        },
      );
      final byUid = {for (final m in report.members) m.uid: m};
      expect(report.members.first.uid, 'bob', reason: '라벨 수 많은 순');
      expect(byUid['alice']!.labels, 2);
      expect(byUid['alice']!.approvalRate, 0.5);
      expect(byUid['alice']!.needsFix, 1);
      expect(byUid['bob']!.approvalRate, 1);
      expect(byUid['rev']!.reviewsGiven, 3);
      expect(byUid['rev']!.labels, 0);
      expect(byUid['bob']!.conflicts, 2, reason: '읽을 수 없는 충돌은 건너뜀');
      expect(byUid['alice']!.meanAgreement, 0.5);
      expect(report.conflictAgreement, 0.5);
      expect(report.conflictCount, 2);
    });

    test('항목 배정: 담당자별 맡은 수와 완료 수', () {
      final p = Project(id: 'p', name: 'P', mode: LabelingMode.singleClassification, classes: const ['a'], assignees: const ['alice', 'bob']);
      final ids = [for (var i = 0; i < 30; i++) 'd$i'];
      final progress = {for (var i = 0; i < 30; i++) ids[i]: i.isEven};
      final report = computeQuality(project: p, labelBy: const {}, progress: progress);
      final byUid = {for (final m in report.members) m.uid: m};
      expect(byUid.keys.toSet(), {'alice', 'bob'}, reason: '라벨이 없어도 맡은 사람은 표에 나옴');
      for (final who in ['alice', 'bob']) {
        final mine = ids.where((id) => p.isAssignedTo(id, who));
        expect(byUid[who]!.assigned, mine.length);
        expect(byUid[who]!.assignedDone, mine.where((id) => progress[id]!).length);
      }
      expect(byUid['alice']!.assigned + byUid['bob']!.assigned, 30);
      expect(
        computeQuality(
          project: p.copyWith(assignees: const []),
          labelBy: const {},
          progress: progress,
        ).isEmpty,
        isTrue,
        reason: '배정하지 않으면 세지 않음',
      );
    });

    test('셀 것이 없으면 비어 있음', () {
      final p = Project(id: 'p', name: 'P', mode: LabelingMode.singleClassification, classes: const ['a']);
      expect(computeQuality(project: p, labelBy: const {}).isEmpty, isTrue);
    });
  });

  group('카드', () {
    Future<void> pump(WidgetTester tester, Project p, SharedProjectMeta? meta, {List<LabelModel> labels = const []}) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            sharedMetaProvider.overrideWith((ref, id) => meta),
            sharedRemoteProvider.overrideWithValue(null),
            currentUidProvider.overrideWithValue('rev'),
            projectStatsProvider.overrideWith((ref, id) => AsyncValue.data(computeProjectStats(p, labels))),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: QualityCard(project: p)),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final project = Project(
      id: 'p',
      name: 'P',
      mode: LabelingMode.singleClassification,
      classes: const ['a'],
      review: ProjectReview.empty.set('d1', const ReviewMark.approved(), by: 'rev').set('d2', const ReviewMark.approved(), by: 'bob'),
    );

    testWidgets('공동 작업이면 멤버 표', (tester) async {
      await pump(
        tester,
        project,
        const SharedProjectMeta(id: 'p', owner: 'rev', roles: {'rev': SharedRole.owner, 'bob': SharedRole.editor}, names: {'bob': 'Bob'}),
      );
      expect(find.byKey(const Key('quality-card')), findsOneWidget);
      expect(find.text('Me'), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);
      expect(find.textContaining('No disagreements recorded'), findsOneWidget);
    });

    testWidgets('항목을 배정하면 담당 진행 열', (tester) async {
      final p = project.copyWith(
        dataInfos: [for (var i = 0; i < 6; i++) DataInfo(id: 'd$i', fileName: 'f$i.png')],
        assignees: const ['rev', 'bob'],
      );
      final done = [for (var i = 0; i < 6; i++) 'd$i'].where((id) => p.isAssignedTo(id, 'rev')).take(1).toList();
      await pump(
        tester,
        p,
        const SharedProjectMeta(id: 'p', owner: 'rev', roles: {'rev': SharedRole.owner, 'bob': SharedRole.editor}, names: {'bob': 'Bob'}),
        labels: [for (final id in done) SingleClassificationLabelModel(dataId: id, label: 'a', labeledAt: _t)],
      );
      expect(find.text('Assigned'), findsOneWidget);
      final mine = [for (var i = 0; i < 6; i++) 'd$i'].where((id) => p.isAssignedTo(id, 'rev')).length;
      expect(find.byKey(const ValueKey('quality-assigned-rev')), findsOneWidget);
      expect((tester.widget<Text>(find.byKey(const ValueKey('quality-assigned-rev')))).data, mine == 0 ? '–' : startsWith('${done.length}/$mine'));
    });

    testWidgets('공동 작업이 아니면 카드 없음', (tester) async {
      await pump(tester, project, null);
      expect(find.byKey(const Key('quality-card')), findsNothing);
    });
  });
}

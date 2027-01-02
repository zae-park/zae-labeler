// test/core/logic/item_stage_test.dart
//
// 항목 단계(빈칸, AI 초벌, 라벨 있음, 제출됨, 수정 필요, 승인됨) 규칙, AI 확신 점수 저장, 확신 낮은 순 정렬, 카드 막대 개수.
import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/core/logic/item_stage.dart';
import 'package:zae_labeler/src/core/logic/labeling_summary.dart';
import 'package:zae_labeler/src/core/models/label/label_fingerprint.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_review.dart';
import 'package:zae_labeler/src/features/project/presentation/widgets/project_tile.dart' show stageCounts;
import 'package:zae_labeler/src/features/review/domain/project_stats.dart';

void main() {
  const ai = ReviewMark(ReviewStatus.aiSuggested, 'clip');

  test('단계 규칙: 수정 필요 > 승인(바뀌지 않음) > AI 초벌(고치지 않음) > 빈칸 > 제출됨 > 라벨 있음', () {
    expect(itemStageOf(labeled: false), ItemStage.empty);
    expect(itemStageOf(labeled: true), ItemStage.labeled);
    expect(itemStageOf(labeled: true, submitted: true), ItemStage.submitted);
    expect(itemStageOf(labeled: false, submitted: true), ItemStage.empty, reason: '빈 것은 냈어도 빈칸');
    expect(itemStageOf(labeled: true, mark: ai), ItemStage.aiDraft);
    expect(itemStageOf(labeled: true, mark: ai.asEdited()), ItemStage.labeled, reason: '사람이 고친 초벌은 사람 라벨');
    expect(itemStageOf(labeled: false, mark: ai), ItemStage.empty, reason: '라벨이 지워진 초벌');
    expect(itemStageOf(labeled: true, mark: const ReviewMark.approved('fp')), ItemStage.approved);
    expect(itemStageOf(labeled: true, mark: const ReviewMark.approved('fp'), changedSinceApproval: true), ItemStage.labeled, reason: '승인 뒤 바뀌면 승인이 아님');
    expect(itemStageOf(labeled: true, mark: const ReviewMark(ReviewStatus.needsFix, 'x'), submitted: true), ItemStage.needsFix);
  });

  test('AI 확신 점수: JSON으로 저장하고 읽으며, 고쳐도 남고, 다른 표시에는 붙지 않음', () {
    final review = ProjectReview.empty
        .set('a', const ReviewMark(ReviewStatus.aiSuggested, 'clip', false, 42))
        .set('b', ai)
        .set('c', const ReviewMark(ReviewStatus.aiSuggested, 'owl', true, 90));
    final json = review.toJson();
    expect(json['ai_score'], {'a': 42, 'c': 90});
    final back = ProjectReview.fromJson(json);
    expect(back['a'], const ReviewMark(ReviewStatus.aiSuggested, 'clip', false, 42));
    expect(back['b']!.score, isNull);
    expect(back['c']!.edited, isTrue);
    expect(back['a']!.asEdited().score, 42);
    expect(
      ProjectReview.fromJson({
        'ai_score': {'x': 50},
      }).isEmpty,
      isTrue,
      reason: '초벌이 아닌 항목의 점수는 버림',
    );
    expect(
      ProjectReview.fromJson({
        'ai_suggested': {'x': 'm'},
        'ai_score': {'x': 140.4},
      })['x']!.score,
      100,
    );
  });

  test('수정 필요 지문: 저장하고 읽으며, 메모를 고쳐도 남고, 라벨이 바뀌면 "고침"', () {
    final cat = SingleClassificationLabelModel(dataId: 'a', label: 'cat', labeledAt: DateTime(2026));
    final dog = SingleClassificationLabelModel(dataId: 'a', label: 'dog', labeledAt: DateTime(2026));
    final review = ProjectReview.empty.set('a', ReviewMark.needsFix('ears', labelFingerprint(cat)));
    final back = ProjectReview.fromJson(review.toJson());
    expect(back['a'], ReviewMark.needsFix('ears', labelFingerprint(cat)));
    expect(back['a']!.withNote('tail').flaggedFp, labelFingerprint(cat));
    expect(back.isFixedSinceFlag('a', cat), isFalse);
    expect(back.isFixedSinceFlag('a', dog), isTrue);
    expect(ProjectReview.empty.set('a', const ReviewMark.needsFix('old')).isFixedSinceFlag('a', dog), isFalse, reason: '지문 없는 예전 표시는 모름');
  });

  ReviewItem item(String id, ReviewMark? mark) =>
      ReviewItem(index: 0, id: id, name: id, status: LabelStatus.complete, classes: const {}, counts: const {}, mark: mark);

  test('확신 낮은 순: 점수 있는 초벌이 낮은 것부터, 점수 없는 것은 원래 순서로 뒤에', () {
    final items = [
      item('none1', ai),
      item('hi', const ReviewMark(ReviewStatus.aiSuggested, 'clip', false, 91)),
      item('lo', const ReviewMark(ReviewStatus.aiSuggested, 'clip', false, 12)),
      item('none2', const ReviewMark(ReviewStatus.aiSuggested, 'claude')),
      item('mid', const ReviewMark(ReviewStatus.aiSuggested, 'clip', false, 50)),
    ];
    expect(sortByConfidence(items).map((i) => i.id), ['lo', 'mid', 'hi', 'none1', 'none2']);
  });

  test('카드 막대 개수: 승인, 라벨 있음, AI 초벌, 수정 필요, 빈칸이 합쳐서 전체', () {
    const s = LabelingSummary(total: 10, complete: 5, warning: 1, incomplete: 5, progress: 0.5, approved: 2, changedSinceApproval: 1);
    final review = ProjectReview.empty.set('a', ai).set('b', ai.asEdited()).set('c', const ReviewMark(ReviewStatus.needsFix, ''));
    final c = stageCounts(s, review);
    expect(c, {ItemStage.approved: 2, ItemStage.labeled: 2, ItemStage.aiDraft: 1, ItemStage.needsFix: 1, ItemStage.empty: 4});
    expect(c.values.fold(0, (a, b) => a + b), 10);
  });
}

// test/core/models/project/approval_fingerprint_test.dart
//
// 검수 확인 지문: 확인 뒤 라벨이 바뀌면 확인이 아니고, 되돌리면 다시 확인. 표기 차이(10.0 / 10)·저장 시각은 무시.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/core/logic/labeling_summary.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_fingerprint.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';

BoundingBoxLabelModel _box(List<BoundingBox> boxes, {DateTime? at}) => BoundingBoxLabelModel(dataId: 'd0', labeledAt: at ?? DateTime(2025), label: boxes);

void main() {
  test('지문: 저장 시각은 무시, 내용이 바뀌면 달라짐', () {
    const a = BoundingBox(classLabel: 'car', x: 0.1, y: 0.2, w: 0.3, h: 0.4);
    expect(labelFingerprint(_box([a])), labelFingerprint(_box([a], at: DateTime(2030))));
    expect(labelFingerprint(_box([a])), isNot(labelFingerprint(_box([a.copyWith(classLabel: 'person')]))));
    expect(labelFingerprint(_box([a])), isNot(labelFingerprint(_box([a, a]))));
    // 라벨 없음과 빈 라벨은 같음
    expect(labelFingerprint(null), labelFingerprint(_box(const [])));
  });

  test('지문: JSON을 거쳐 0.0이 0이 되어도 같음, 다중 분류는 순서 무관', () {
    final box = _box(const [BoundingBox(classLabel: 'car', x: 0, y: 0, w: 0.5, h: 1)]);
    final round = jsonDecode(jsonEncode(box.toPayloadJson())) as Map<String, dynamic>;
    final back = BoundingBoxLabelModel.fromPayloadJson(dataId: 'd0', labeledAt: DateTime(2025), payload: round);
    expect(labelFingerprint(back), labelFingerprint(box));

    final m1 = MultiClassificationLabelModel(dataId: 'd0', labeledAt: DateTime(2025), label: {'a', 'b'});
    final m2 = MultiClassificationLabelModel(dataId: 'd0', labeledAt: DateTime(2025), label: {'b', 'a'});
    expect(labelFingerprint(m1), labelFingerprint(m2));
  });

  group('검수 확인', () {
    final before = SingleClassificationLabelModel(dataId: 'd0', label: 'cat', labeledAt: DateTime(2025));
    final after = SingleClassificationLabelModel(dataId: 'd0', label: 'dog', labeledAt: DateTime(2026));
    final review = const ProjectReview().set('d0', ReviewMark.approved(labelFingerprint(before)));

    test('확인 뒤 바뀌면 확인이 아니고, 되돌리면 다시 확인', () {
      expect(review.isApproved('d0', before), isTrue);
      expect(review.isApproved('d0', after), isFalse);
      expect(review.isChangedSinceApproval('d0', after), isTrue);
      expect(review.effectiveMark('d0', after), isNull);
      final undone = SingleClassificationLabelModel(dataId: 'd0', label: 'cat', labeledAt: DateTime(2027));
      expect(review.isApproved('d0', undone), isTrue);
    });

    test('지문 없는 예전 확인은 그대로 인정', () {
      final legacy = const ProjectReview().set('d0', const ReviewMark.approved());
      expect(legacy.isApproved('d0', after), isTrue);
      expect(legacy.isChangedSinceApproval('d0', after), isFalse);
      expect(legacy.approvedWithoutFingerprint, ['d0']);
    });

    test('저장·읽기: 예전 형식(approved 목록)과 함께 지문을 남기고, 지문은 메모로 보이지 않음', () {
      final json = review.toJson();
      expect(json['approved'], ['d0']);
      expect((json['approved_fp'] as Map)['d0'], labelFingerprint(before));
      final back = ProjectReview.fromJson(jsonDecode(jsonEncode(json)));
      expect(back['d0']!.fingerprint, labelFingerprint(before));
      expect(back['d0']!.displayNote, '');
      // 예전 앱이 쓴 문서(지문 없음)도 읽힘
      expect(
        ProjectReview.fromJson({
          'approved': ['d0'],
        })['d0']!.fingerprint,
        '',
      );
    });

    test('요약: 확인 수와 확인 뒤 바뀐 수, 검수 표시만 바뀌면 라벨 없이 다시 셈', () {
      final p = Project(
        id: 'p',
        name: 'p',
        mode: LabelingMode.singleClassification,
        classes: const ['cat', 'dog'],
        dataInfos: const [
          DataInfo(id: 'd0', fileName: 'a.png'),
          DataInfo(id: 'd1', fileName: 'b.png'),
        ],
        review: review,
      );
      final changed = LabelingSummary.of(p, [after]);
      expect(changed.complete, 1);
      expect(changed.approved, 0);
      expect(changed.changedSinceApproval, 1);
      final same = LabelingSummary.of(p, [before]);
      expect(same.approved, 1);
      // d1을 새로 확인(지문은 모르지만 방금 확인했으니 확인으로 봄)
      final more = same.withReview(review.set('d1', const ReviewMark.approved('x')));
      expect(more.approved, 2);
      expect(same.withReview(const ProjectReview()).approved, 0);
    });
  });
}

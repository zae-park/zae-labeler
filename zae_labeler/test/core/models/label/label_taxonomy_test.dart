import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/core/models/label/label_taxonomy.dart';
import 'package:zae_labeler/src/core/models/label/label_types.dart';

void main() {
  test('모든 모드는 정확히 하나의 (종류, 클래스 방식)에 대응한다', () {
    final seen = <String>{};
    for (final m in LabelingMode.values) {
      final t = m.taxonomy;
      expect(seen.add('${t.kind.name}/${t.classes.name}'), isTrue, reason: '$m 중복');
      expect(t.kind.modes, contains(m));
      expect(modeFor(t.kind, t.classes), m);
    }
  });

  test('종류별 축(대상·모양)이 일관된다', () {
    expect(LabelKind.item.target, LabelTarget.item);
    expect(LabelKind.mask.shape, LabelShape.mask);
    expect(LabelKind.textSpan.shape, LabelShape.textRange);
    expect(LabelKind.timeSpan.shape, LabelShape.timeRange);
    expect(LabelingMode.multiClassSegmentation.taxonomy.classes, ClassCardinality.exclusive);
    expect(LabelingMode.singleClassSegmentation.taxonomy.classes, ClassCardinality.binary);
    expect(LabelingMode.multiClassification.taxonomy.classes, ClassCardinality.multiLabel);
  });

  test('없는 조합은 그 종류의 기본 모드로 돌아간다', () {
    expect(modeFor(LabelKind.box, ClassCardinality.multiLabel), LabelingMode.boundingBox);
    expect(LabelKind.item.hasCardinalityChoice, isTrue);
    expect(LabelKind.box.hasCardinalityChoice, isFalse);
  });

  test('내보내기용 JSON은 표준 이름을 쓴다', () {
    final j = LabelingMode.singleClassification.taxonomy.toJson();
    expect(j, {'target': 'item', 'shape': 'none', 'classes': 'multi_class'});
  });
}

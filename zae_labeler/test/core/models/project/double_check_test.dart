// test/core/models/project/double_check_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';

void main() {
  const base = Project(id: 'p', name: 'P', mode: LabelingMode.singleClassification, classes: ['a']);

  test('이중 라벨링 비율은 켰을 때만 JSON에 남고 그대로 읽힌다', () {
    expect(base.toJson().containsKey('qa'), isFalse, reason: '예전 형식 그대로');
    final on = base.copyWith(doubleCheck: 20);
    expect(on.toJson()['qa'], {'double_check': 20});
    expect(Project.fromJson(on.toJson()).doubleCheck, 20);
    expect(Project.fromJson(base.toJson()).doubleCheck, 0);
    expect(Project.fromJson({...base.toJson(), 'qa': 'x'}).doubleCheck, 0);
  });

  test('표본은 항목 id로 정해지고 비율에 가깝다', () {
    final ids = [for (var i = 0; i < 2000; i++) 'item_$i'];
    expect(ids.where(base.isCheckItem), isEmpty);
    expect(ids.every(base.copyWith(doubleCheck: 100).isCheckItem), isTrue);
    final p = base.copyWith(doubleCheck: 20);
    final n = ids.where(p.isCheckItem).length;
    expect(n, inInclusiveRange(300, 500));
    expect(ids.where(p.isCheckItem).toList(), ids.where(base.copyWith(doubleCheck: 20).isCheckItem).toList(), reason: '기기와 상관없이 같은 표본');
  });
}

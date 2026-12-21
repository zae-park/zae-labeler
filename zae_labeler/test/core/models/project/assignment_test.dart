// test/core/models/project/assignment_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';

void main() {
  const base = Project(id: 'p', name: 'P', mode: LabelingMode.singleClassification, classes: ['a']);
  final ids = [for (var i = 0; i < 3000; i++) 'item_$i'];

  test('배정 멤버는 켰을 때만 JSON에 남고 그대로 읽힌다', () {
    final on = base.copyWith(assignees: ['a', 'b']);
    expect(on.toJson()['qa'], {
      'assign': ['a', 'b'],
    });
    expect(base.copyWith(doubleCheck: 10, assignees: ['a']).toJson()['qa'], {
      'double_check': 10,
      'assign': ['a'],
    });
    expect(Project.fromJson(on.toJson()).assignees, ['a', 'b']);
    expect(Project.fromJson(base.toJson()).assignees, isEmpty);
    expect(
      Project.fromJson({
        ...base.toJson(),
        'qa': {
          'assign': ['a', 3, ''],
        },
      }).assignees,
      ['a'],
    );
  });

  test('배정하지 않으면 아무도 맡지 않는다', () {
    expect(base.assigneesOf('x'), isEmpty);
    expect(base.isAssignedTo('x', 'a'), isFalse);
  });

  test('항목은 멤버에게 고르게, 기기와 상관없이 같게 나뉜다', () {
    final p = base.copyWith(assignees: ['a', 'b', 'c']);
    final counts = {for (final m in p.assignees) m: ids.where((id) => p.isAssignedTo(id, m)).length};
    for (final n in counts.values) {
      expect(n, inInclusiveRange(850, 1150));
    }
    expect(counts.values.reduce((a, b) => a + b), ids.length, reason: '표본이 없으면 한 항목에 한 명');
    final again = Project.fromJson(p.toJson());
    expect([for (final id in ids) again.assigneesOf(id)], [for (final id in ids) p.assigneesOf(id)]);
    expect(p.isAssignedTo('item_0', null), isFalse);
  });

  test('이중 라벨링 표본은 다음 멤버도 함께 맡는다', () {
    final p = base.copyWith(assignees: ['a', 'b', 'c'], doubleCheck: 20);
    for (final id in ids) {
      final who = p.assigneesOf(id);
      if (p.isCheckItem(id)) {
        expect(who, hasLength(2));
        expect(p.assignees.indexOf(who[1]), (p.assignees.indexOf(who[0]) + 1) % 3);
      } else {
        expect(who, hasLength(1));
      }
    }
    final solo = base.copyWith(assignees: ['a'], doubleCheck: 100);
    expect(solo.assigneesOf('item_1'), ['a'], reason: '혼자면 두 번 맡지 않음');
  });
}

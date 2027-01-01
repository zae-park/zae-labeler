import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/features/project/domain/class_rename.dart';

void main() {
  group('renameClassInPayload', () {
    test('single classification', () {
      expect(renameClassInPayload({'label': 'cat'}, 'cat', 'kitty'), {'label': 'kitty'});
      expect(renameClassInPayload({'label': 'dog'}, 'cat', 'kitty'), {'label': 'dog'});
    });

    test('multi classification keeps other names', () {
      expect(
        renameClassInPayload(
          {
            'labels': ['cat', 'dog'],
          },
          'cat',
          'kitty',
        ),
        {
          'labels': ['kitty', 'dog'],
        },
      );
    });

    test('pair relation, not the data ids', () {
      final p = {'sourceId': 'cat', 'targetId': 'b', 'relation': 'cat'};
      expect(renameClassInPayload(p, 'cat', 'same'), {'sourceId': 'cat', 'targetId': 'b', 'relation': 'same'});
    });

    test('boxes and their tags', () {
      final p = {
        'boxes': [
          {
            'class': 'cat',
            'x': 1,
            'y': 2,
            'w': 3,
            'h': 4,
            'tags': ['cat'],
          },
          {'class': 'dog', 'x': 1, 'y': 2, 'w': 3, 'h': 4},
        ],
      };
      final r = renameClassInPayload(p, 'cat', 'kitty');
      final boxes = r['boxes'] as List;
      expect((boxes[0] as Map)['class'], 'kitty');
      // 태그는 클래스가 아니므로 그대로
      expect((boxes[0] as Map)['tags'], ['cat']);
      expect((boxes[1] as Map)['class'], 'dog');
    });

    test('segmentation map keys and class_label', () {
      final p = {
        'segments': {
          'cat': {'indices': [], 'class_label': 'cat'},
        },
      };
      final r = renameClassInPayload(p, 'cat', 'kitty');
      expect((r['segments'] as Map).keys, ['kitty']);
      expect(((r['segments'] as Map)['kitty'] as Map)['class_label'], 'kitty');
    });
  });

  test('payloadUsesClass', () {
    expect(
      payloadUsesClass({
        'labels': ['a', 'b'],
      }, 'b'),
      isTrue,
    );
    expect(
      payloadUsesClass({
        'labels': ['a'],
      }, 'b'),
      isFalse,
    );
    expect(payloadUsesClass({'sourceId': 'b', 'targetId': 'c', 'relation': 'x'}, 'b'), isFalse);
    expect(
      payloadUsesClass({
        'segments': {'b': {}},
      }, 'b'),
      isTrue,
    );
    expect(
      payloadUsesClass({
        'boxes': [
          {
            'class': 'a',
            'tags': ['b'],
          },
        ],
      }, 'b'),
      isFalse,
    );
  });
}

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/features/label/domain/mask_tools.dart';

/// n×n 이미지: [inside]가 true인 칸은 검정, 나머지는 흰색.
GridImage _img(int n, bool Function(int x, int y) inside) {
  final rgb = Uint8List(n * n * 3);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final v = inside(x, y) ? 0 : 255;
      rgb.fillRange((y * n + x) * 3, (y * n + x) * 3 + 3, v);
    }
  }
  return GridImage(n, rgb);
}

void main() {
  test('GridImage.fromRgba: 투명은 흰 배경 위에 합성', () {
    final img = GridImage.fromRgba(1, Uint8List.fromList([0, 0, 0, 0]));
    expect(img.rgb, [255, 255, 255]);
  });

  test('색 기준 채우기: 비슷한 색으로만 퍼지고 경계에서 멈춘다', () {
    // 10×10, 가운데 4×4 검정 사각형
    final img = _img(10, (x, y) => x >= 3 && x < 7 && y >= 3 && y < 7);
    final inside = floodFillByColor(img, 4, 4, 0.1);
    expect(inside.length, 16);
    expect(inside, contains((6, 6)));
    final outside = floodFillByColor(img, 0, 0, 0.1);
    expect(outside.length, 100 - 16);
    expect(floodFillByColor(img, 0, 0, 1.0).length, 100, reason: '허용 범위 최대면 전부');
    expect(floodFillByColor(img, -1, 0, 0.1), isEmpty);
  });

  test('마스크 기준 채우기: 칠한 외곽선 안쪽만', () {
    // 6×6, 테두리 고리(1~4)로 둘러싸인 안쪽 (2..3, 2..3)
    final grid = List.generate(6, (y) => List.generate(6, (x) => (x == 1 || x == 4 || y == 1 || y == 4) && x >= 1 && x <= 4 && y >= 1 && y <= 4 ? 1 : 0));
    expect(floodFillByMask(grid, 2, 2), {(2, 2), (3, 2), (2, 3), (3, 3)});
    expect(floodFillByMask(grid, 0, 0).length, 36 - 16);
  });

  test('라이브 와이어: 이미지가 없으면 직선, 있으면 경계를 따라간다', () {
    expect(liveWirePath(null, (0, 0), (3, 3)), [(0, 0), (1, 1), (2, 2), (3, 3)]);

    // 20×20, 왼쪽 절반 검정 → x=9/10 사이가 경계. (9,2)→(9,17)은 경계 위를 따라 곧게.
    final img = _img(20, (x, y) => x < 10);
    final path = liveWirePath(img, (9, 2), (9, 17));
    expect(path.first, (9, 2));
    expect(path.last, (9, 17));
    expect(path.every((c) => c.$1 == 9 || c.$1 == 10), isTrue, reason: '경계 칸에서 벗어나지 않음');
    // 경로가 끊기지 않는다(8방향 이웃)
    for (var i = 1; i < path.length; i++) {
      expect((path[i].$1 - path[i - 1].$1).abs() <= 1 && (path[i].$2 - path[i - 1].$2).abs() <= 1, isTrue);
    }
  });

  test('라이브 와이어: 직선보다 경계를 택한다(휘어진 경계)', () {
    // 30×30, 원(중심 15,15 반지름 10) 안쪽 검정. 원 위의 두 점을 이으면 원호를 따라감.
    final img = _img(30, (x, y) => (x - 15) * (x - 15) + (y - 15) * (y - 15) <= 100);
    final path = liveWirePath(img, (5, 15), (15, 5));
    final off = path.where((c) {
      final d2 = (c.$1 - 15) * (c.$1 - 15) + (c.$2 - 15) * (c.$2 - 15);
      return d2 < 64 || d2 > 144; // 반지름 8~12 밖
    });
    expect(off, isEmpty, reason: '원 경계 근처를 따라감 (직선이면 안쪽으로 들어감)');
  });

  test('다각형 채우기: 안쪽 + 외곽선, 범위 밖은 자름', () {
    final cells = fillPolygon([(1, 1), (4, 1), (4, 4), (1, 4)], 10);
    expect(cells.length, 16);
    expect(cells, containsAll({(1, 1), (4, 4), (2, 3)}));
    expect(cells, isNot(contains((0, 0))));
    final clipped = fillPolygon([(-2, -2), (2, -2), (2, 2), (-2, 2)], 10);
    expect(clipped, {(0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (0, 2), (1, 2), (2, 2)});
  });
}

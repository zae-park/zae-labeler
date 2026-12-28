// lib/src/features/label/domain/mask_tools.dart
//
// 세그멘테이션 편의 도구의 순수 계산부(위젯·저장과 분리해 테스트하기 쉽게).
// - 점 기반 확산 채우기: 이미지 색이 비슷한 이웃으로 퍼지거나(색 기준), 같은 마스크 값 영역을 채웁니다(마스크 기준).
// - 엣지 따기: 두 점 사이를 이미지 경계(밝기 변화가 큰 곳)를 따라 잇는 최소 비용 경로(라이브 와이어).
// - 다각형 채우기: 닫힌 외곽선 안쪽 칸.
import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';

/// AI 선택에서 누른 점: 이미지 크기 대비 0~1 좌표와 포함(true)·제외(false).
typedef SmartPoint = ({double x, double y, bool include});

/// 누른 점들이 가리키는 물체 영역을 [gridSize]×[gridSize] 칸으로 돌려줍니다(AI 선택 도구).
typedef PointSegmenter = Future<Set<(int, int)>> Function(List<SmartPoint> points, int gridSize);

/// n×n 마스크(0/1, 행 우선)를 칸 집합으로.
Set<(int, int)> cellsOfMask(Uint8List mask, int n) => {
  for (var i = 0; i < mask.length && i < n * n; i++)
    if (mask[i] != 0) (i % n, i ~/ n),
};

/// 마스크 해상도(size×size)로 줄인 이미지. 칸마다 RGB 한 개.
class GridImage {
  final int size;

  /// 길이 size*size*3, 행 우선(y*size + x).
  final Uint8List rgb;

  GridImage(this.size, this.rgb) : assert(rgb.length == size * size * 3);

  /// RGBA 바이트(size×size)에서 만듭니다. 투명한 칸은 흰 배경 위에 합성합니다.
  factory GridImage.fromRgba(int size, Uint8List rgba) {
    final out = Uint8List(size * size * 3);
    for (var i = 0, j = 0; i < size * size; i++, j += 4) {
      final a = rgba[j + 3] / 255.0;
      out[i * 3] = (rgba[j] * a + 255 * (1 - a)).round();
      out[i * 3 + 1] = (rgba[j + 1] * a + 255 * (1 - a)).round();
      out[i * 3 + 2] = (rgba[j + 2] * a + 255 * (1 - a)).round();
    }
    return GridImage(size, out);
  }

  /// 두 칸 색의 거리(0~1, RGB 유클리드 거리를 최대값으로 나눔).
  double distance(int a, int b) {
    final dr = rgb[a * 3] - rgb[b * 3];
    final dg = rgb[a * 3 + 1] - rgb[b * 3 + 1];
    final db = rgb[a * 3 + 2] - rgb[b * 3 + 2];
    return math.sqrt(dr * dr + dg * dg + db * db) / 441.6729559300637;
  }

  late final Float32List _luma = () {
    final l = Float32List(size * size);
    for (var i = 0; i < size * size; i++) {
      l[i] = (0.299 * rgb[i * 3] + 0.587 * rgb[i * 3 + 1] + 0.114 * rgb[i * 3 + 2]) / 255.0;
    }
    return l;
  }();

  /// 칸마다 경계 강도(소벨, 0~1로 정규화).
  late final Float32List edges = () {
    final g = Float32List(size * size);
    double at(int x, int y) => _luma[y.clamp(0, size - 1) * size + x.clamp(0, size - 1)];
    var maxG = 0.0;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final gx = (at(x + 1, y - 1) + 2 * at(x + 1, y) + at(x + 1, y + 1)) - (at(x - 1, y - 1) + 2 * at(x - 1, y) + at(x - 1, y + 1));
        final gy = (at(x - 1, y + 1) + 2 * at(x, y + 1) + at(x + 1, y + 1)) - (at(x - 1, y - 1) + 2 * at(x, y - 1) + at(x + 1, y - 1));
        final v = math.sqrt(gx * gx + gy * gy);
        g[y * size + x] = v;
        if (v > maxG) maxG = v;
      }
    }
    if (maxG > 0) {
      for (var i = 0; i < g.length; i++) {
        g[i] /= maxG;
      }
    }
    return g;
  }();
}

const _n4 = [(1, 0), (-1, 0), (0, 1), (0, -1)];

/// 색 기준 확산 채우기: (x, y)에서 시작해 **시작 칸 색과의 거리**가 [tolerance](0~1) 이하인 칸으로 4방향으로 퍼집니다.
Set<(int, int)> floodFillByColor(GridImage img, int x, int y, double tolerance) {
  final n = img.size;
  if (x < 0 || y < 0 || x >= n || y >= n) return {};
  final seed = y * n + x;
  final seen = Uint8List(n * n);
  final out = <(int, int)>{};
  final queue = Queue<int>()..add(seed);
  seen[seed] = 1;
  while (queue.isNotEmpty) {
    final i = queue.removeFirst();
    final cx = i % n, cy = i ~/ n;
    out.add((cx, cy));
    for (final (dx, dy) in _n4) {
      final nx = cx + dx, ny = cy + dy;
      if (nx < 0 || ny < 0 || nx >= n || ny >= n) continue;
      final j = ny * n + nx;
      if (seen[j] == 1) continue;
      seen[j] = 1;
      if (img.distance(seed, j) <= tolerance) queue.add(j);
    }
  }
  return out;
}

/// 마스크 기준 확산 채우기: (x, y)와 **같은 값**인 칸이 4방향으로 이어진 영역(칠한 외곽선 안쪽 채우기 등).
Set<(int, int)> floodFillByMask(List<List<int>> grid, int x, int y) {
  final n = grid.length;
  if (n == 0 || x < 0 || y < 0 || y >= n || x >= grid[y].length) return {};
  final target = grid[y][x];
  final out = <(int, int)>{(x, y)};
  final queue = Queue<(int, int)>()..add((x, y));
  while (queue.isNotEmpty) {
    final (cx, cy) = queue.removeFirst();
    for (final (dx, dy) in _n4) {
      final nx = cx + dx, ny = cy + dy;
      if (ny < 0 || ny >= n || nx < 0 || nx >= grid[ny].length) continue;
      if (grid[ny][nx] != target || out.contains((nx, ny))) continue;
      out.add((nx, ny));
      queue.add((nx, ny));
    }
  }
  return out;
}

/// 직선(브레젠험) 위의 칸들, 양 끝 포함.
List<(int, int)> lineCells((int, int) a, (int, int) b) {
  var (x, y) = a;
  final (x1, y1) = b;
  final dx = (x1 - x).abs(), dy = -(y1 - y).abs();
  final sx = x < x1 ? 1 : -1, sy = y < y1 ? 1 : -1;
  var err = dx + dy;
  final out = <(int, int)>[];
  while (true) {
    out.add((x, y));
    if (x == x1 && y == y1) break;
    final e2 = 2 * err;
    if (e2 >= dy) {
      err += dy;
      x += sx;
    }
    if (e2 <= dx) {
      err += dx;
      y += sy;
    }
  }
  return out;
}

/// 엣지 따기(라이브 와이어): [from]에서 [to]까지 경계가 강한 칸을 따라가는 최소 비용 경로(8방향, 양 끝 포함).
/// 두 점을 감싸는 상자에 [margin]칸 여유를 둔 범위 안에서만 찾습니다(빠르게).
/// [img]가 없으면 직선입니다.
List<(int, int)> liveWirePath(GridImage? img, (int, int) from, (int, int) to, {int margin = 12}) {
  if (img == null || from == to) return lineCells(from, to);
  final n = img.size;
  int clampI(int v) => v.clamp(0, n - 1);
  final x0 = clampI(math.min(from.$1, to.$1) - margin), x1 = clampI(math.max(from.$1, to.$1) + margin);
  final y0 = clampI(math.min(from.$2, to.$2) - margin), y1 = clampI(math.max(from.$2, to.$2) + margin);
  final w = x1 - x0 + 1, h = y1 - y0 + 1;
  final (fx, fy) = (clampI(from.$1), clampI(from.$2));
  final (tx, ty) = (clampI(to.$1), clampI(to.$2));
  int local(int x, int y) => (y - y0) * w + (x - x0);

  final dist = Float64List(w * h)..fillRange(0, w * h, double.infinity);
  final prev = Int32List(w * h)..fillRange(0, w * h, -1);
  final done = Uint8List(w * h);
  final heap = _MinHeap();
  final start = local(fx, fy), goal = local(tx, ty);
  dist[start] = 0;
  heap.push(0, start);
  final edges = img.edges;
  while (heap.isNotEmpty) {
    final (d, i) = heap.pop();
    if (done[i] == 1) continue;
    done[i] = 1;
    if (i == goal) break;
    final cx = i % w + x0, cy = i ~/ w + y0;
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        if (dx == 0 && dy == 0) continue;
        final nx = cx + dx, ny = cy + dy;
        if (nx < x0 || nx > x1 || ny < y0 || ny > y1) continue;
        final j = local(nx, ny);
        if (done[j] == 1) continue;
        // 경계가 강할수록 싸게. 대각선은 √2배.
        final step = (dx != 0 && dy != 0) ? 1.4142 : 1.0;
        final cost = step * (0.05 + math.pow(1.0 - edges[ny * n + nx], 2));
        final nd = d + cost;
        if (nd < dist[j]) {
          dist[j] = nd;
          prev[j] = i;
          heap.push(nd, j);
        }
      }
    }
  }
  if (prev[goal] == -1 && goal != start) return lineCells(from, to);
  final path = <(int, int)>[];
  for (var i = goal; i != -1; i = prev[i]) {
    path.add((i % w + x0, i ~/ w + y0));
    if (i == start) break;
  }
  return path.reversed.toList();
}

/// 닫힌 외곽선(칸 좌표의 다각형) 안쪽 칸과 외곽선 칸을 모두 돌려줍니다. 범위는 0..size-1.
Set<(int, int)> fillPolygon(List<(int, int)> outline, int size) {
  final out = <(int, int)>{};
  if (outline.isEmpty) return out;
  for (var i = 0; i < outline.length; i++) {
    for (final c in lineCells(outline[i], outline[(i + 1) % outline.length])) {
      if (c.$1 >= 0 && c.$2 >= 0 && c.$1 < size && c.$2 < size) out.add(c);
    }
  }
  if (outline.length < 3) return out;
  // 칸 중심(x+0.5, y+0.5)에서 짝-홀 규칙으로 스캔라인 채우기.
  final ys = outline.map((p) => p.$2);
  final minY = math.max(0, ys.reduce(math.min)), maxY = math.min(size - 1, ys.reduce(math.max));
  for (var y = minY; y <= maxY; y++) {
    final cy = y + 0.5;
    final xs = <double>[];
    for (var i = 0; i < outline.length; i++) {
      final (ax, ay) = outline[i];
      final (bx, by) = outline[(i + 1) % outline.length];
      final ayc = ay + 0.5, byc = by + 0.5;
      if ((ayc <= cy && byc > cy) || (byc <= cy && ayc > cy)) {
        xs.add(ax + 0.5 + (cy - ayc) / (byc - ayc) * (bx - ax));
      }
    }
    xs.sort();
    for (var k = 0; k + 1 < xs.length; k += 2) {
      final from = math.max(0, (xs[k] - 0.5).ceil()), to = math.min(size - 1, (xs[k + 1] - 0.5).floor());
      for (var x = from; x <= to; x++) {
        out.add((x, y));
      }
    }
  }
  return out;
}

/// 간단한 이진 힙(우선순위 큐).
class _MinHeap {
  final _keys = <double>[];
  final _vals = <int>[];
  bool get isNotEmpty => _keys.isNotEmpty;

  void push(double k, int v) {
    _keys.add(k);
    _vals.add(v);
    var i = _keys.length - 1;
    while (i > 0) {
      final p = (i - 1) >> 1;
      if (_keys[p] <= _keys[i]) break;
      _swap(i, p);
      i = p;
    }
  }

  (double, int) pop() {
    final top = (_keys[0], _vals[0]);
    final lastK = _keys.removeLast(), lastV = _vals.removeLast();
    if (_keys.isNotEmpty) {
      _keys[0] = lastK;
      _vals[0] = lastV;
      var i = 0;
      while (true) {
        final l = 2 * i + 1, r = l + 1;
        var m = i;
        if (l < _keys.length && _keys[l] < _keys[m]) m = l;
        if (r < _keys.length && _keys[r] < _keys[m]) m = r;
        if (m == i) break;
        _swap(i, m);
        i = m;
      }
    }
    return top;
  }

  void _swap(int a, int b) {
    final k = _keys[a];
    _keys[a] = _keys[b];
    _keys[b] = k;
    final v = _vals[a];
    _vals[a] = _vals[b];
    _vals[b] = v;
  }
}

// lib/src/features/label/presentation/widgets/guide/guide_scenes.dart
//
// 사용법 안내의 움직이는 그림. 320×180 무대 위에 손가락(터치) 또는 커서(마우스)가 실제 동작을 되풀이합니다.
// 사진 대신 단순한 도형으로 그려 가볍고, 테마 색을 따릅니다.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../segmentation_grid.dart' show segmentationColorFor;

/// 안내 장면 종류
enum GuideScene {
  boxDraw,
  boxTag,
  boxSelect,
  boxOverlap,
  boxReview,
  zoom,
  nav,
  polyDraw,
  polyEdit,
  pointPlace,
  pointMove,
  brush,
  fill,
  classify,
  textSelect,
  textEdit,
  seriesSelect,
  seriesEdit,
}

const _stage = Size(320, 180);

/// [t]는 0~1을 되풀이하는 진행도. [touch]면 손가락, 아니면 커서.
class GuideScenePainter extends CustomPainter {
  final GuideScene scene;
  final double t;
  final bool touch;
  final ColorScheme scheme;
  final List<String> classes;
  final TextStyle textStyle;

  GuideScenePainter({required this.scene, required this.t, required this.touch, required this.scheme, required this.classes, required this.textStyle});

  // ── 시간 도우미 ──
  /// [a]~[b] 구간에서 0→1 (부드럽게)
  static double seg(double t, double a, double b) {
    if (t <= a) return 0;
    if (t >= b) return 1;
    final x = (t - a) / (b - a);
    return x * x * (3 - 2 * x);
  }

  static Offset lerp(Offset a, Offset b, double k) => Offset.lerp(a, b, k)!;

  Color cls(int i) => segmentationColorFor(i);
  String name(int i) => i < classes.length ? classes[i] : '${i + 1}';

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / _stage.width, size.height / _stage.height);
    canvas.save();
    canvas.translate((size.width - _stage.width * s) / 2, (size.height - _stage.height * s) / 2);
    canvas.scale(s);
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & _stage, const Radius.circular(12)));
    switch (scene) {
      case GuideScene.boxDraw:
        _boxDraw(canvas);
      case GuideScene.boxTag:
        _boxTag(canvas);
      case GuideScene.boxSelect:
        _boxSelect(canvas);
      case GuideScene.boxOverlap:
        _boxOverlap(canvas);
      case GuideScene.boxReview:
        _boxReview(canvas);
      case GuideScene.zoom:
        _zoom(canvas);
      case GuideScene.nav:
        _nav(canvas);
      case GuideScene.polyDraw:
        _polyDraw(canvas);
      case GuideScene.polyEdit:
        _polyEdit(canvas);
      case GuideScene.pointPlace:
        _pointPlace(canvas);
      case GuideScene.pointMove:
        _pointMove(canvas);
      case GuideScene.brush:
        _brush(canvas);
      case GuideScene.fill:
        _fill(canvas);
      case GuideScene.classify:
        _classify(canvas);
      case GuideScene.textSelect:
        _text(canvas, edit: false);
      case GuideScene.textEdit:
        _text(canvas, edit: true);
      case GuideScene.seriesSelect:
        _series(canvas, edit: false);
      case GuideScene.seriesEdit:
        _series(canvas, edit: true);
    }
    canvas.restore();
  }

  // ── 그리기 도우미 ──

  /// 사진 대신 쓰는 장면: 하늘색 바탕 + 물체 셋
  void _photo(Canvas c, {Offset shift = Offset.zero, double zoom = 1, Offset focal = const Offset(160, 90)}) {
    c.save();
    c.translate(focal.dx, focal.dy);
    c.scale(zoom);
    c.translate(-focal.dx + shift.dx, -focal.dy + shift.dy);
    c.drawRect(Offset.zero & _stage, Paint()..color = const Color(0xFFB9D8EE));
    c.drawRect(const Rect.fromLTWH(0, 130, 320, 50), Paint()..color = const Color(0xFF9FC79A));
    c.drawCircle(const Offset(95, 100), 34, Paint()..color = const Color(0xFF3F7F86));
    c.drawCircle(const Offset(225, 70), 26, Paint()..color = const Color(0xFF6A4FB0));
    c.drawCircle(const Offset(240, 128), 22, Paint()..color = const Color(0xFFA88A57));
    c.restore();
  }

  void _box(Canvas c, Rect r, Color color, {bool selected = false, String? label, bool tag = false, double alpha = 1}) {
    c.drawRect(r, Paint()..color = color.withValues(alpha: 0.18 * alpha));
    c.drawRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 2.6 : 2
        ..color = color.withValues(alpha: alpha),
    );
    if (label != null) {
      final tp = _text0(tag ? '$label ▾' : label, Colors.white, size: tag ? 10 : 9, bold: true);
      final h = tp.height + (tag ? 4 : 0);
      final top = r.top - h < 0 ? r.top : r.top - h;
      final bg = Rect.fromLTWH(r.left, top, tp.width + (tag ? 10 : 4), h);
      c.drawRRect(RRect.fromRectAndRadius(bg, Radius.circular(tag ? 4 : 0)), Paint()..color = color.withValues(alpha: alpha));
      tp.paint(c, Offset(bg.left + (tag ? 5 : 2), bg.top + (tag ? 2 : 0)));
    }
    if (selected) {
      final hs = [r.topLeft, r.topCenter, r.topRight, r.centerRight, r.bottomRight, r.bottomCenter, r.bottomLeft, r.centerLeft];
      for (var i = 0; i < hs.length; i++) {
        c.drawCircle(hs[i], i.isEven ? 4 : 3, Paint()..color = Colors.white);
        c.drawCircle(
          hs[i],
          i.isEven ? 4 : 3,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = color,
        );
      }
    }
  }

  TextPainter _text0(String s, Color color, {double size = 10, bool bold = false}) => TextPainter(
    text: TextSpan(
      text: s,
      style: textStyle.copyWith(color: color, fontSize: size, fontWeight: bold ? FontWeight.w700 : FontWeight.w500, height: 1.2),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  /// 손가락 또는 커서. [pressed]면 눌린 모양(손가락은 진하게, 커서는 동그란 물결).
  void _pointer(Canvas c, Offset p, {bool pressed = false, double ripple = 0}) {
    if (ripple > 0 && ripple < 1) {
      c.drawCircle(
        p,
        6 + 14 * ripple,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = scheme.primary.withValues(alpha: 1 - ripple),
      );
    }
    if (touch) {
      c.drawCircle(p, 11, Paint()..color = Colors.black.withValues(alpha: pressed ? 0.32 : 0.18));
      c.drawCircle(
        p,
        11,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: 0.9),
      );
      return;
    }
    final path = Path()
      ..moveTo(p.dx, p.dy)
      ..lineTo(p.dx, p.dy + 15)
      ..lineTo(p.dx + 4, p.dy + 11)
      ..lineTo(p.dx + 7, p.dy + 17)
      ..lineTo(p.dx + 9.5, p.dy + 16)
      ..lineTo(p.dx + 6.5, p.dy + 10)
      ..lineTo(p.dx + 11, p.dy + 10)
      ..close();
    c.drawPath(path, Paint()..color = Colors.black87);
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white,
    );
  }

  /// 터치 돋보기 흉내: 손가락 위 원 안에 십자선
  void _loupe(Canvas c, Offset p) {
    if (!touch) return;
    final center = Offset(p.dx, math.max(26, p.dy - 44));
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: 22)));
    c.translate(center.dx, center.dy);
    c.scale(2.2);
    c.translate(-p.dx, -p.dy);
    _photo(c);
    c.restore();
    c.drawCircle(
      center,
      22,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Colors.white,
    );
    final line = Paint()
      ..color = scheme.primary
      ..strokeWidth = 1.2;
    c.drawLine(center.translate(-7, 0), center.translate(7, 0), line);
    c.drawLine(center.translate(0, -7), center.translate(0, 7), line);
  }

  /// 아래쪽 클래스 칩 줄
  void _chips(Canvas c, {required int selected, double y = 156}) {
    var x = 12.0;
    for (var i = 0; i < 3; i++) {
      final tp = _text0(name(i), i == selected ? scheme.onPrimaryContainer : Colors.black87, size: 9.5, bold: i == selected);
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, tp.width + 26, 18), const Radius.circular(9));
      c.drawRRect(r, Paint()..color = i == selected ? scheme.primaryContainer : Colors.white.withValues(alpha: 0.92));
      c.drawCircle(Offset(x + 9, y + 9), 3.5, Paint()..color = cls(i));
      tp.paint(c, Offset(x + 16, y + 9 - tp.height / 2));
      x += tp.width + 32;
    }
  }

  Offset _chipCenter(int i, {double y = 156}) {
    var x = 12.0;
    for (var k = 0; k < i; k++) {
      x += _text0(name(k), Colors.black, size: 9.5).width + 32;
    }
    return Offset(x + 18, y + 9);
  }

  // ── 장면들 ──

  void _boxDraw(Canvas c) {
    _photo(c);
    final a = const Offset(58, 62), b = const Offset(134, 138);
    final k = seg(t, 0.2, 0.68);
    final drawing = t >= 0.2 && t < 0.72;
    final cur = lerp(a, b, k);
    // 이미 있는 상자(안에서 시작해도 새 상자)
    _box(c, const Rect.fromLTWH(32, 30, 136, 118), cls(1), label: name(1));
    if (t >= 0.2) _box(c, Rect.fromPoints(a, cur), cls(0), label: t > 0.72 ? name(0) : null, tag: t > 0.72);
    _chips(c, selected: 0);
    final p = t < 0.2 ? lerp(const Offset(200, 40), a, seg(t, 0, 0.18)) : cur;
    if (drawing) _loupe(c, p);
    _pointer(c, p, pressed: drawing);
  }

  void _boxTag(Canvas c) {
    _photo(c);
    final r = const Rect.fromLTWH(60, 64, 72, 72);
    final changed = t > 0.72;
    _box(c, r, cls(changed ? 1 : 0), label: name(changed ? 1 : 0), tag: true);
    final tagAt = const Offset(78, 56);
    // 메뉴
    if (t > 0.38 && t < 0.78) {
      final m = RRect.fromRectAndRadius(const Rect.fromLTWH(140, 40, 96, 70), const Radius.circular(8));
      c.drawRRect(m.shift(const Offset(0, 2)), Paint()..color = Colors.black12);
      c.drawRRect(m, Paint()..color = Colors.white);
      for (var i = 0; i < 3; i++) {
        final y = 48.0 + i * 20;
        if ((i == 0 && t < 0.62) || (i == 1 && t >= 0.62)) {
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(146, y - 2, 84, 18), const Radius.circular(5)), Paint()..color = scheme.primaryContainer);
        }
        c.drawCircle(Offset(156, y + 7), 3.5, Paint()..color = cls(i));
        _text0(name(i), Colors.black87, size: 9.5).paint(c, Offset(164, y + 1));
      }
    }
    final menuItem = const Offset(186, 75);
    final p = t < 0.3
        ? lerp(const Offset(200, 150), tagAt, seg(t, 0.05, 0.3))
        : t < 0.5
        ? tagAt
        : lerp(tagAt, menuItem, seg(t, 0.5, 0.62));
    _pointer(c, p, ripple: t > 0.3 ? seg(t, 0.3, 0.42) : (t > 0.64 ? seg(t, 0.64, 0.76) : 0), pressed: (t > 0.3 && t < 0.36) || (t > 0.64 && t < 0.7));
  }

  void _boxSelect(Canvas c) {
    _photo(c);
    final selected = t > 0.22;
    final k = seg(t, 0.45, 0.8);
    final r = Rect.fromLTRB(62, 66, 128 + 22 * k, 134);
    _box(c, r, cls(0), label: name(0), selected: selected);
    _chips(c, selected: 0);
    final edge = Offset(128 + 22 * k, 100);
    final p = t < 0.2
        ? lerp(const Offset(210, 40), const Offset(95, 100), seg(t, 0, 0.18))
        : t < 0.36
        ? const Offset(95, 100)
        : t < 0.45
        ? lerp(const Offset(95, 100), const Offset(128, 100), seg(t, 0.36, 0.45))
        : edge;
    final dragging = t >= 0.45 && t < 0.82;
    if (dragging) _loupe(c, edge);
    _pointer(c, p, pressed: dragging || (t > 0.2 && t < 0.25), ripple: seg(t, 0.2, 0.32));
  }

  void _boxOverlap(Canvas c) {
    _photo(c);
    final big = const Rect.fromLTWH(48, 54, 110, 96), small = const Rect.fromLTWH(70, 74, 50, 50);
    final first = t > 0.28 && t < 0.6, second = t >= 0.6;
    _box(c, big, cls(0), label: name(0), selected: second);
    _box(c, small, cls(1), label: name(1), selected: first);
    final at = const Offset(96, 104);
    final p = t < 0.24 ? lerp(const Offset(220, 40), at, seg(t, 0, 0.22)) : at;
    _pointer(c, p, ripple: t < 0.5 ? seg(t, 0.26, 0.4) : seg(t, 0.58, 0.72), pressed: (t > 0.26 && t < 0.3) || (t > 0.58 && t < 0.62));
    final tp = _text0(first ? '1' : (second ? '2' : ''), scheme.onPrimary, size: 10, bold: true);
    if (first || second) {
      c.drawCircle(at.translate(16, -16), 8, Paint()..color = scheme.primary);
      tp.paint(c, at.translate(16 - tp.width / 2, -16 - tp.height / 2));
    }
  }

  void _boxReview(Canvas c) {
    final boxes = [const Rect.fromLTWH(61, 66, 68, 68), const Rect.fromLTWH(199, 44, 52, 52), const Rect.fromLTWH(218, 106, 44, 44)];
    final step = t < 0.3 ? -1 : (t < 0.65 ? 0 : 1);
    final kIn = step == 0 ? seg(t, 0.3, 0.42) : (step == 1 ? 1.0 : 0.0);
    final from = step == 1 ? boxes[0].center : const Offset(160, 90);
    final to = step < 0 ? const Offset(160, 90) : boxes[step].center;
    final focal = step == 1 ? lerp(from, to, seg(t, 0.65, 0.77)) : lerp(from, to, kIn);
    final zoom = 1 + 1.1 * (step < 0 ? 0 : (step == 0 ? kIn : 1));
    c.save();
    c.translate(160, 90);
    c.scale(zoom);
    c.translate(-focal.dx, -focal.dy);
    _photo(c);
    for (var i = 0; i < 3; i++) {
      _box(c, boxes[i], cls(i == 0 ? 0 : 1), label: name(i == 0 ? 0 : 1), selected: i == step);
    }
    c.restore();
    // "다음 상자" 버튼
    final btn = RRect.fromRectAndRadius(const Rect.fromLTWH(262, 146, 46, 24), const Radius.circular(8));
    c.drawRRect(btn, Paint()..color = Colors.white.withValues(alpha: 0.95));
    final icon = Paint()..color = scheme.primary;
    final tri = Path()
      ..moveTo(278, 152)
      ..lineTo(288, 158)
      ..lineTo(278, 164)
      ..close();
    c.drawPath(tri, icon);
    c.drawRect(const Rect.fromLTWH(290, 152, 2.5, 12), icon);
    final at = const Offset(285, 158);
    final press = (t > 0.26 && t < 0.32) || (t > 0.61 && t < 0.67);
    _pointer(
      c,
      t < 0.24 ? lerp(const Offset(200, 120), at, seg(t, 0.05, 0.24)) : at,
      pressed: press,
      ripple: t < 0.5 ? seg(t, 0.26, 0.38) : seg(t, 0.61, 0.73),
    );
  }

  void _zoom(Canvas c) {
    final k = seg(t, 0.2, 0.7);
    _photo(c, zoom: 1 + 1.2 * k, focal: const Offset(95, 100));
    if (touch) {
      final d = 18 + 34 * k;
      final dir = const Offset(0.7, -0.7);
      _pointer(c, const Offset(95, 100) + dir * d, pressed: t > 0.15 && t < 0.75);
      _pointer(c, const Offset(95, 100) - dir * d, pressed: t > 0.15 && t < 0.75);
    } else {
      _pointer(c, const Offset(95, 100));
      // 휠 표시
      final w = RRect.fromRectAndRadius(const Rect.fromLTWH(112, 108, 14, 22), const Radius.circular(7));
      c.drawRRect(w, Paint()..color = Colors.white);
      c.drawRRect(
        w,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.black54,
      );
      final dy = 4 * math.sin(t * math.pi * 8);
      c.drawLine(
        Offset(119, 114 + dy),
        Offset(119, 120 + dy),
        Paint()
          ..strokeWidth = 2
          ..color = scheme.primary,
      );
    }
    final pct = _text0('${(100 + 120 * k).round()}%', Colors.black87, size: 9, bold: true);
    final bg = RRect.fromRectAndRadius(Rect.fromLTWH(306 - pct.width - 12, 8, pct.width + 12, 16), const Radius.circular(8));
    c.drawRRect(bg, Paint()..color = Colors.white.withValues(alpha: 0.9));
    pct.paint(c, Offset(bg.left + 6, 10));
  }

  void _nav(Canvas c) {
    final k = seg(t, 0.4, 0.62);
    c.save();
    c.translate(-320 * k, 0);
    _photo(c);
    _box(c, const Rect.fromLTWH(61, 66, 68, 68), cls(0), label: name(0));
    c.translate(320, 0);
    _photo(c);
    c.restore();
    // 하단 막대
    c.drawRect(const Rect.fromLTWH(0, 148, 320, 32), Paint()..color = Colors.white);
    final counter = _text0('${k > 0.5 ? 2 : 1} / 8', Colors.black87, size: 10, bold: true);
    counter.paint(c, Offset(160 - counter.width / 2, 152));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(120, 168, 80, 3), const Radius.circular(2)), Paint()..color = Colors.black12);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(120, 168, 10 + 10 * k, 3), const Radius.circular(2)), Paint()..color = scheme.primary);
    final next = RRect.fromRectAndRadius(const Rect.fromLTWH(254, 153, 56, 22), const Radius.circular(8));
    c.drawRRect(next, Paint()..color = scheme.primary);
    final nt = _text0(touch ? '›' : '→', scheme.onPrimary, size: 13, bold: true);
    nt.paint(c, Offset(282 - nt.width / 2, 164 - nt.height / 2));
    final at = const Offset(282, 164);
    _pointer(c, t < 0.3 ? lerp(const Offset(200, 100), at, seg(t, 0.05, 0.3)) : at, pressed: t > 0.34 && t < 0.4, ripple: seg(t, 0.34, 0.48));
  }

  static const _poly = [Offset(66, 96), Offset(80, 70), Offset(108, 66), Offset(128, 88), Offset(122, 122), Offset(90, 132)];

  void _polyDraw(Canvas c) {
    _photo(c);
    final n = (t * 9).floor().clamp(0, 7);
    final placed = math.min(n, _poly.length);
    final closed = n >= 7;
    final color = cls(0);
    final path = Path();
    for (var i = 0; i < placed; i++) {
      i == 0 ? path.moveTo(_poly[i].dx, _poly[i].dy) : path.lineTo(_poly[i].dx, _poly[i].dy);
    }
    if (closed) {
      path.close();
      c.drawPath(path, Paint()..color = color.withValues(alpha: 0.25));
    }
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color,
    );
    for (var i = 0; i < placed; i++) {
      c.drawCircle(_poly[i], i == 0 && !closed ? 5 : 3.5, Paint()..color = Colors.white);
      c.drawCircle(
        _poly[i],
        i == 0 && !closed ? 5 : 3.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = color,
      );
    }
    final target = n < _poly.length ? _poly[n] : _poly[0];
    final local = (t * 9) - n;
    final prev = n == 0 ? const Offset(200, 40) : _poly[math.min(n - 1, _poly.length - 1)];
    _pointer(c, closed ? _poly[0] : lerp(prev, target, seg(local, 0, 0.6)), ripple: closed ? 0 : seg(local, 0.62, 0.98), pressed: local > 0.6 && local < 0.75);
  }

  void _polyEdit(Canvas c) {
    _photo(c);
    final k = seg(t, 0.4, 0.78);
    final pts = [..._poly];
    pts[3] = lerp(_poly[3], const Offset(146, 82), k);
    final color = cls(0);
    final path = Path()..addPolygon(pts, true);
    final selected = t > 0.2;
    c.drawPath(path, Paint()..color = color.withValues(alpha: selected ? 0.3 : 0.2));
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 2.6 : 2
        ..color = color,
    );
    if (selected) {
      for (final p in pts) {
        c.drawCircle(p, 4, Paint()..color = Colors.white);
        c.drawCircle(
          p,
          4,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = color,
        );
      }
    }
    final p = t < 0.18
        ? lerp(const Offset(220, 40), const Offset(96, 100), seg(t, 0, 0.16))
        : t < 0.3
        ? const Offset(96, 100)
        : t < 0.4
        ? lerp(const Offset(96, 100), _poly[3], seg(t, 0.3, 0.4))
        : pts[3];
    final dragging = t >= 0.4 && t < 0.8;
    if (dragging) _loupe(c, pts[3]);
    _pointer(c, p, pressed: dragging || (t > 0.18 && t < 0.22), ripple: seg(t, 0.18, 0.3));
  }

  void _pointPlace(Canvas c) {
    _photo(c);
    const pts = [Offset(225, 60), Offset(214, 72), Offset(236, 72)];
    const names = ['nose', 'l_eye', 'r_eye'];
    final n = (t * 4).floor().clamp(0, 3);
    for (var i = 0; i < math.min(n, 3); i++) {
      c.drawCircle(pts[i], 4.5, Paint()..color = cls(i));
      c.drawCircle(
        pts[i],
        4.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white,
      );
    }
    // 점 이름 목록
    for (var i = 0; i < 3; i++) {
      final y = 20.0 + i * 22;
      final active = i == math.min(n, 2) && n < 3;
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(10, y, 70, 18), const Radius.circular(9)),
        Paint()..color = active ? scheme.primaryContainer : Colors.white.withValues(alpha: 0.9),
      );
      c.drawCircle(Offset(20, y + 9), 3.5, Paint()..color = cls(i));
      if (i < n) _text0('✓', cls(i), size: 9, bold: true).paint(c, Offset(66, y + 3));
      _text0(names[i], Colors.black87, size: 9, bold: active).paint(c, Offset(28, y + 3));
    }
    final local = t * 4 - n;
    final target = n < 3 ? pts[n] : pts[2];
    final prev = n == 0 ? const Offset(160, 150) : pts[n - 1];
    _pointer(c, n >= 3 ? pts[2] : lerp(prev, target, seg(local, 0, 0.55)), ripple: n >= 3 ? 0 : seg(local, 0.58, 0.95), pressed: local > 0.55 && local < 0.7);
  }

  void _pointMove(Canvas c) {
    _photo(c);
    final k = seg(t, 0.3, 0.75);
    final p = lerp(const Offset(214, 80), const Offset(212, 70), k);
    for (final (i, q) in [(0, const Offset(225, 60)), (2, const Offset(236, 72))]) {
      c.drawCircle(q, 4.5, Paint()..color = cls(i));
    }
    c.drawCircle(p, 6, Paint()..color = cls(1));
    c.drawCircle(
      p,
      6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white,
    );
    final dragging = t >= 0.3 && t < 0.78;
    if (dragging) _loupe(c, p);
    _pointer(c, t < 0.28 ? lerp(const Offset(150, 140), const Offset(214, 80), seg(t, 0.05, 0.28)) : p, pressed: dragging);
  }

  void _brush(Canvas c) {
    _photo(c);
    final k = seg(t, 0.15, 0.8);
    // 물체 위를 지그재그로 문지르기
    const zig = [Offset(70, 82), Offset(118, 84), Offset(72, 100), Offset(120, 102), Offset(76, 118), Offset(114, 118)];
    final path = Path()..moveTo(zig[0].dx, zig[0].dy);
    final total = (zig.length - 1) * k;
    var cur = zig[0];
    for (var i = 1; i < zig.length; i++) {
      final part = (total - (i - 1)).clamp(0.0, 1.0);
      if (part <= 0) break;
      cur = lerp(zig[i - 1], zig[i], part);
      path.lineTo(cur.dx, cur.dy);
    }
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = cls(0).withValues(alpha: 0.5),
    );
    _chips(c, selected: 0);
    _pointer(c, t < 0.15 ? lerp(const Offset(200, 40), zig[0], seg(t, 0, 0.14)) : cur, pressed: t >= 0.15 && t < 0.82);
  }

  void _fill(Canvas c) {
    _photo(c);
    final at = const Offset(90, 96);
    final k = seg(t, 0.35, 0.75);
    if (k > 0) {
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCircle(center: const Offset(95, 100), radius: 34)));
      c.drawCircle(at, 50 * k, Paint()..color = cls(0).withValues(alpha: 0.55));
      c.restore();
    }
    _chips(c, selected: 0);
    _pointer(c, t < 0.28 ? lerp(const Offset(220, 40), at, seg(t, 0.05, 0.28)) : at, pressed: t > 0.3 && t < 0.36, ripple: seg(t, 0.3, 0.45));
  }

  void _classify(Canvas c) {
    final k = seg(t, 0.62, 0.82);
    c.save();
    c.translate(-320 * k, 0);
    _photo(c);
    c.translate(320, 0);
    _photo(c);
    c.restore();
    final chosen = t > 0.4;
    _chips(c, selected: chosen && t < 0.62 ? 1 : -1);
    final at = _chipCenter(1);
    _pointer(c, t < 0.35 ? lerp(const Offset(220, 40), at, seg(t, 0.05, 0.35)) : at, pressed: t > 0.38 && t < 0.44, ripple: seg(t, 0.38, 0.52));
  }

  /// 문장 줄 흉내(둥근 막대)와 그 위의 구간
  void _text(Canvas c, {required bool edit}) {
    c.drawRect(Offset.zero & _stage, Paint()..color = Colors.white);
    final line = Paint()..color = const Color(0xFFDDE1E8);
    const rows = [
      [(16.0, 60.0), (82.0, 40.0), (128.0, 70.0), (204.0, 50.0), (260.0, 44.0)],
      [(16.0, 44.0), (66.0, 64.0), (136.0, 38.0), (180.0, 76.0), (262.0, 40.0)],
      [(16.0, 70.0), (92.0, 48.0), (146.0, 58.0), (210.0, 44.0)],
    ];
    for (var r = 0; r < rows.length; r++) {
      for (final (x, w) in rows[r]) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, 24.0 + r * 30, w, 12), const Radius.circular(4)), line);
      }
    }
    // 구간: 둘째 줄 두 단어
    final span = Rect.fromLTWH(64, 50, 112 * (edit ? 1 : seg(t, 0.15, 0.5)), 16);
    final colorIdx = edit ? (t > 0.62 ? 1 : 0) : 0;
    final shown = edit || t > 0.15;
    final marked = edit || t > 0.66;
    if (shown) {
      c.drawRRect(
        RRect.fromRectAndRadius(span, const Radius.circular(4)),
        Paint()..color = marked ? cls(colorIdx).withValues(alpha: 0.35) : scheme.primary.withValues(alpha: 0.2),
      );
      if (marked && (!edit || t > 0.25)) {
        c.drawRRect(
          RRect.fromRectAndRadius(span.inflate(edit && t > 0.25 ? 2 : 0), const Radius.circular(5)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = edit && t > 0.25 ? 2 : 1
            ..color = cls(colorIdx),
        );
      }
    }
    _chips(c, selected: marked ? colorIdx : -1);
    final Offset p;
    if (edit) {
      final chip = _chipCenter(1);
      p = t < 0.2
          ? lerp(const Offset(220, 120), span.center, seg(t, 0.02, 0.2))
          : t < 0.4
          ? span.center
          : lerp(span.center, chip, seg(t, 0.4, 0.58));
      _pointer(c, p, pressed: (t > 0.2 && t < 0.25) || (t > 0.58 && t < 0.63), ripple: t < 0.5 ? seg(t, 0.2, 0.32) : seg(t, 0.58, 0.7));
    } else {
      final chip = _chipCenter(0);
      p = t < 0.15
          ? lerp(const Offset(220, 120), span.centerLeft, seg(t, 0, 0.14))
          : t < 0.5
          ? span.centerRight
          : lerp(const Offset(176, 58), chip, seg(t, 0.5, 0.64));
      _pointer(c, p, pressed: (t >= 0.15 && t < 0.5) || (t > 0.64 && t < 0.68), ripple: seg(t, 0.64, 0.76));
    }
  }

  void _series(Canvas c, {required bool edit}) {
    c.drawRect(Offset.zero & _stage, Paint()..color = Colors.white);
    // 축과 선
    final axis = Paint()
      ..color = const Color(0xFFDDE1E8)
      ..strokeWidth = 1;
    c.drawLine(const Offset(16, 130), const Offset(304, 130), axis);
    final region = Rect.fromLTWH(130, 20, 70 * (edit ? 1 : seg(t, 0.15, 0.5)), 110);
    final colorIdx = edit ? (t > 0.62 ? 1 : 0) : 0;
    final marked = edit || t > 0.66;
    if (edit || t > 0.15) {
      c.drawRect(region, Paint()..color = (marked ? cls(colorIdx) : scheme.primary).withValues(alpha: marked ? 0.22 : 0.14));
      if (edit && t > 0.25) {
        c.drawRect(
          region,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = cls(colorIdx),
        );
      }
    }
    final path = Path();
    for (var i = 0; i <= 96; i++) {
      final x = 16 + i * 3.0;
      final spike = (x > 135 && x < 195) ? 26 * math.sin((x - 135) / 60 * math.pi) : 0;
      final y = 86 - 12 * math.sin(i / 6) - spike;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF3B6FB6),
    );
    _chips(c, selected: marked ? colorIdx : (edit ? -1 : 0));
    if (edit) {
      final chip = _chipCenter(1);
      final at = region.center;
      final p = t < 0.2
          ? lerp(const Offset(260, 60), at, seg(t, 0.02, 0.2))
          : t < 0.4
          ? at
          : lerp(at, chip, seg(t, 0.4, 0.58));
      _pointer(c, p, pressed: (t > 0.2 && t < 0.25) || (t > 0.58 && t < 0.63), ripple: t < 0.5 ? seg(t, 0.2, 0.32) : seg(t, 0.58, 0.7));
    } else {
      final p = t < 0.15 ? lerp(const Offset(260, 40), const Offset(130, 80), seg(t, 0, 0.14)) : Offset(region.right, 80);
      _pointer(c, p, pressed: t >= 0.15 && t < 0.52);
    }
  }

  @override
  bool shouldRepaint(GuideScenePainter old) => old.t != t || old.scene != scene || old.touch != touch || old.scheme != scheme;
}

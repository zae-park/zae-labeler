// lib/src/shared/ui/guide/flow_diagram.dart
//
// 사용법 안내의 "한눈에 보기" 그림을 그리는 공용 도구입니다.
// 점(단계, 사람, 도구)과 화살표(곧은 것, 휜 것, 점선)와 짧은 설명만으로 흐름을 그리고,
// 작은 점 하나가 화살표를 따라 움직이며 지금 단계를 밝혀 줍니다.
// 그림은 320×180 무대 좌표로 적습니다(GuidePainter와 같음).
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'guide_dialog.dart';
import 'guide_painter.dart';

/// 점 모양
enum FlowShape {
  /// 테두리만(빈칸, 도구)
  ring,

  /// 꽉 찬 원(라벨 있음, 승인됨, 수정 필요)
  filled,

  /// 끊긴 테두리(AI 초벌)
  dashedRing,
}

/// 이름을 점의 어느 쪽에 적을지
enum FlowLabelSide { below, above }

class FlowNode {
  final String id;
  final Offset at;
  final String label;
  final FlowShape shape;
  final Color color;
  final IconData? icon;

  /// 꽉 찬 점 위 아이콘 색(없으면 표면색)
  final Color? iconColor;
  final FlowLabelSide side;
  final double labelWidth;
  final double radius;

  const FlowNode(
    this.id,
    this.at,
    this.label, {
    this.shape = FlowShape.ring,
    required this.color,
    this.icon,
    this.iconColor,
    this.side = FlowLabelSide.below,
    this.labelWidth = 64,
    this.radius = 10,
  });
}

class FlowEdge {
  final String from, to;
  final Color color;

  /// 휘게 할 때의 조절점(없으면 곧은 화살표)
  final Offset? ctrl;
  final bool dashed;
  final String? label;
  final Offset? labelAt;
  final double labelWidth;

  /// 시작점, 끝점을 점 가운데에서 옮기기(글자를 가로지르지 않게)
  final Offset fromShift, toShift;

  /// 끝이 점이 아니라 이 자리(점 이름 아래 같은 곳)
  final Offset? toPoint;

  const FlowEdge(
    this.from,
    this.to, {
    required this.color,
    this.ctrl,
    this.dashed = false,
    this.label,
    this.labelAt,
    this.labelWidth = 90,
    this.fromShift = Offset.zero,
    this.toShift = Offset.zero,
    this.toPoint,
  });
}

class FlowDiagram {
  final List<FlowNode> nodes;
  final List<FlowEdge> edges;

  /// 움직이는 점이 지나는 점 id 차례(이웃끼리 화살표가 있으면 그 길을 따라감)
  final List<String> route;
  const FlowDiagram({required this.nodes, required this.edges, this.route = const []});
}

/// 그림을 짤 때 쓰는 색 묶음(테마에서 가져옴)
class FlowColors {
  final ColorScheme scheme;
  final AppTones tones;
  final StatusColors status;
  const FlowColors(this.scheme, this.tones, this.status);

  factory FlowColors.of(ThemeData theme) {
    final dark = theme.brightness == Brightness.dark;
    return FlowColors(
      theme.colorScheme,
      theme.extension<AppTones>() ?? (dark ? AppTones.dark : AppTones.light),
      theme.extension<StatusColors>() ?? (dark ? StatusColors.dark : StatusColors.light),
    );
  }

  /// 흐름의 기본 화살표 색
  Color get line => scheme.outline.withValues(alpha: 0.7);
  Color get muted => scheme.onSurfaceVariant;
}

class FlowDiagramPainter extends GuidePainter {
  final String id;
  final FlowDiagram diagram;

  FlowDiagramPainter({required this.id, required this.diagram, required super.t, required super.touch, required super.scheme, required super.textStyle});

  @override
  Object get sceneId => id;

  late final Map<String, FlowNode> _byId = {for (final n in diagram.nodes) n.id: n};

  @override
  void paintScene(Canvas c) {
    drawSurface(c);

    for (final e in diagram.edges) {
      _drawEdge(c, e);
    }

    // 지금 단계와 움직이는 점
    final route = diagram.route;
    String? current;
    Offset? moving;
    if (route.length >= 2) {
      final k = GuidePainter.seg(t, 0.04, 0.9) * (route.length - 1);
      current = route[k.round().clamp(0, route.length - 1)];
      final i = k.floor().clamp(0, route.length - 2);
      final f = (k - i).clamp(0.0, 1.0);
      if (f > 0.12 && f < 0.88) moving = _pointAlong(route[i], route[i + 1], f);
    }

    for (final n in diagram.nodes) {
      final now = n.id == current;
      if (now) c.drawCircle(n.at, n.radius + 5, Paint()..color = scheme.primary.withValues(alpha: 0.16));
      _drawNode(c, n);
      _nodeLabel(c, n, now);
    }
    if (moving != null) c.drawCircle(moving, 3.2, Paint()..color = scheme.primary);
  }

  /// 점 이름: 두 줄까지 감싸고, 위에 적으면 아랫줄이 점 쪽에 붙게
  void _nodeLabel(Canvas c, FlowNode n, bool now) {
    final tp = textPainter(
      n.label,
      now ? scheme.onSurface : scheme.onSurfaceVariant,
      size: 8,
      bold: now,
      maxWidth: n.labelWidth,
      maxLines: 2,
      align: TextAlign.center,
    );
    final below = n.side == FlowLabelSide.below;
    final y = below ? n.at.dy + n.radius + 4 : n.at.dy - n.radius - 4 - tp.height;
    tp.paint(c, Offset(n.at.dx - tp.width / 2, y));
  }

  // ---- 화살표 ----

  /// 화살표가 지나는 점들(점 가장자리에서 시작하고 끝남)
  List<Offset> _edgePoints(FlowEdge e) {
    final a0 = _byId[e.from]!, b0 = _byId[e.to]!;
    final a = a0.at + e.fromShift;
    final b = e.toPoint ?? b0.at + e.toShift;
    final ctrl = e.ctrl;
    Offset at(double k) => ctrl == null ? Offset.lerp(a, b, k)! : a * ((1 - k) * (1 - k)) + ctrl * (2 * (1 - k) * k) + b * (k * k);
    final pts = [for (var i = 0; i <= 32; i++) at(i / 32)];
    // 점 안쪽은 잘라 냄
    final startGap = e.fromShift == Offset.zero ? a0.radius + 3 : 0.0;
    final endGap = e.toPoint == null && e.toShift == Offset.zero ? b0.radius + 3 : 0.0;
    return _trim(pts, startGap, endGap);
  }

  List<Offset> _trim(List<Offset> pts, double start, double end) {
    double walked = 0;
    var s = 0;
    while (s < pts.length - 2 && walked + (pts[s + 1] - pts[s]).distance < start) {
      walked += (pts[s + 1] - pts[s]).distance;
      s++;
    }
    final first = start == 0 ? pts[s] : Offset.lerp(pts[s], pts[s + 1], ((start - walked) / (pts[s + 1] - pts[s]).distance).clamp(0.0, 1.0))!;
    walked = 0;
    var e = pts.length - 1;
    while (e > s + 1 && walked + (pts[e] - pts[e - 1]).distance < end) {
      walked += (pts[e] - pts[e - 1]).distance;
      e--;
    }
    final last = end == 0 ? pts[e] : Offset.lerp(pts[e], pts[e - 1], ((end - walked) / (pts[e] - pts[e - 1]).distance).clamp(0.0, 1.0))!;
    return [first, ...pts.sublist(s + 1, e), last];
  }

  void _drawEdge(Canvas c, FlowEdge e) {
    final pts = _edgePoints(e);
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    final paint = Paint()
      ..color = e.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    if (e.dashed) {
      for (final m in path.computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 7) {
          c.drawPath(m.extractPath(d, math.min(d + 4, m.length)), paint);
        }
      }
    } else {
      c.drawPath(path, paint);
    }
    final dir = pts.last - pts[pts.length - 2];
    _head(c, pts.last, dir / dir.distance, e.color);
    if (e.label != null && e.labelAt != null) {
      drawText(c, e.label!, e.labelAt!, color: e.color == _line ? scheme.onSurfaceVariant : e.color, size: 7.5, center: true, maxWidth: e.labelWidth);
    }
  }

  Color get _line => scheme.outline.withValues(alpha: 0.7);

  void _head(Canvas c, Offset tip, Offset u, Color color) {
    final n = Offset(-u.dy, u.dx);
    final b1 = tip - u * 6 + n * 3.2, b2 = tip - u * 6 - n * 3.2;
    c.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(b1.dx, b1.dy)
        ..lineTo(b2.dx, b2.dy)
        ..close(),
      Paint()..color = color,
    );
  }

  /// 두 점 사이를 [f]만큼 간 자리: 화살표가 있으면 그 길 위, 없으면 곧게
  Offset _pointAlong(String from, String to, double f) {
    for (final e in diagram.edges) {
      if (e.from == from && e.to == to && e.toPoint == null) return _along(_edgePoints(e), f);
      if (e.from == to && e.to == from && e.toPoint == null) return _along(_edgePoints(e), 1 - f);
    }
    final fromEdge = diagram.edges.where((e) => e.from == from && e.to == to).firstOrNull;
    if (fromEdge != null) return _along(_edgePoints(fromEdge), f);
    return Offset.lerp(_byId[from]!.at, _byId[to]!.at, f)!;
  }

  Offset _along(List<Offset> pts, double f) {
    var total = 0.0;
    for (var i = 1; i < pts.length; i++) {
      total += (pts[i] - pts[i - 1]).distance;
    }
    var goal = total * f;
    for (var i = 1; i < pts.length; i++) {
      final d = (pts[i] - pts[i - 1]).distance;
      if (goal <= d) return Offset.lerp(pts[i - 1], pts[i], d == 0 ? 0 : goal / d)!;
      goal -= d;
    }
    return pts.last;
  }

  // ---- 점 ----

  void _drawNode(Canvas c, FlowNode n) {
    final o = n.at, r = n.radius;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = n.color;
    switch (n.shape) {
      case FlowShape.filled:
        c.drawCircle(o, r, Paint()..color = n.color);
        if (n.icon != null) _glyph(c, n.icon!, o, n.iconColor ?? scheme.surface, r * 1.15);
      case FlowShape.ring:
        c.drawCircle(o, r, Paint()..color = scheme.surface);
        c.drawCircle(o, r - 1, stroke);
        if (n.icon != null) _glyph(c, n.icon!, o, n.iconColor ?? n.color, r * 1.1);
      case FlowShape.dashedRing:
        c.drawCircle(o, r, Paint()..color = scheme.surface);
        final rect = Rect.fromCircle(center: o, radius: r - 1);
        for (var i = 0; i < 8; i++) {
          c.drawArc(rect, i * math.pi / 4, math.pi / 4 * 0.6, false, stroke);
        }
        if (n.icon != null) _glyph(c, n.icon!, o, n.iconColor ?? n.color, r);
    }
  }

  void _glyph(Canvas c, IconData icon, Offset o, Color color, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(fontFamily: icon.fontFamily, package: icon.fontPackage, fontSize: size, color: color, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
  }
}

/// 흐름 그림 한 장짜리 안내 단계
GuideStep flowGuideStep(String id, String title, String body, FlowDiagram Function(FlowColors colors) build) => GuideStep(
  id,
  (t, touch, theme) => FlowDiagramPainter(
    id: id,
    diagram: build(FlowColors.of(theme)),
    t: t,
    touch: touch,
    scheme: theme.colorScheme,
    textStyle: theme.textTheme.labelSmall ?? const TextStyle(),
  ),
  title,
  body,
);

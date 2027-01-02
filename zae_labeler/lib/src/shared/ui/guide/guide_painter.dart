// lib/src/shared/ui/guide/guide_painter.dart
//
// 사용법 안내 그림의 공통 바탕: 320×180 무대, 시간 도우미, 손가락(터치)·커서(마우스), 글자, 단순한 화면 부품.
// 각 기능은 이 클래스를 이어받아 paintScene만 그립니다.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

/// 안내 그림의 무대 크기(이 좌표로 그리면 실제 크기에 맞게 늘어납니다)
const Size kGuideStage = Size(320, 180);

abstract class GuidePainter extends CustomPainter {
  /// 0~1을 되풀이하는 진행도
  final double t;

  /// 터치면 손가락, 아니면 커서
  final bool touch;
  final ColorScheme scheme;
  final TextStyle textStyle;

  GuidePainter({required this.t, required this.touch, required this.scheme, required this.textStyle});

  /// 장면 식별(다시 그릴지 판단)
  Object get sceneId;

  void paintScene(Canvas canvas);

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / kGuideStage.width, size.height / kGuideStage.height);
    canvas.save();
    canvas.translate((size.width - kGuideStage.width * s) / 2, (size.height - kGuideStage.height * s) / 2);
    canvas.scale(s);
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & kGuideStage, const Radius.circular(AppTheme.radiusMd)));
    paintScene(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(GuidePainter old) => old.t != t || old.sceneId != sceneId || old.touch != touch || old.scheme != scheme;

  // ── 시간 도우미 ──

  /// [a]~[b] 구간에서 0→1 (부드럽게)
  static double seg(double t, double a, double b) {
    if (t <= a) return 0;
    if (t >= b) return 1;
    final x = (t - a) / (b - a);
    return x * x * (3 - 2 * x);
  }

  static Offset lerp(Offset a, Offset b, double k) => Offset.lerp(a, b, k)!;

  /// 경로 [pts]를 따라 [k](0~1)만큼 간 지점
  static Offset along(List<Offset> pts, double k) {
    if (pts.length == 1 || k <= 0) return pts.first;
    if (k >= 1) return pts.last;
    final f = k * (pts.length - 1);
    final i = f.floor();
    return lerp(pts[i], pts[i + 1], f - i);
  }

  // ── 글자 ──

  TextPainter textPainter(String s, Color color, {double size = 10, bool bold = false, double? maxWidth, int maxLines = 1, TextAlign align = TextAlign.left}) =>
      TextPainter(
        text: TextSpan(
          text: s,
          style: textStyle.copyWith(color: color, fontSize: size, fontWeight: bold ? FontWeight.w700 : FontWeight.w500, height: 1.2),
        ),
        maxLines: maxLines,
        textAlign: align,
        ellipsis: maxWidth == null ? null : '…',
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: maxWidth ?? double.infinity);

  /// [p]에 글자를 그립니다(왼쪽 위 기준, [center]면 가운데).
  Size drawText(Canvas c, String s, Offset p, {Color? color, double size = 10, bool bold = false, bool center = false, double? maxWidth}) {
    final tp = textPainter(s, color ?? scheme.onSurface, size: size, bold: bold, maxWidth: maxWidth);
    tp.paint(c, center ? p - Offset(tp.width / 2, tp.height / 2) : p);
    return tp.size;
  }

  // ── 손가락·커서 ──

  /// 손가락 또는 커서. [pressed]면 눌린 모양, [ripple]은 누른 뒤 퍼지는 물결(0~1).
  void drawPointer(Canvas c, Offset p, {bool pressed = false, double ripple = 0}) {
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

  /// [from]에서 [to]로 [a]~[b] 동안 움직이고, [press]에 누르는 손가락·커서
  void pointerTap(Canvas c, Offset from, Offset to, {required double a, required double b, required double press}) {
    final p = t < b ? lerp(from, to, seg(t, a, b)) : to;
    drawPointer(c, p, pressed: t > press && t < press + 0.06, ripple: seg(t, press, press + 0.14));
  }

  // ── 단순한 화면 부품 ──

  /// 화면 바탕(앱 표면색)
  void drawSurface(Canvas c) => c.drawRect(Offset.zero & kGuideStage, Paint()..color = scheme.surface);

  /// 둥근 카드
  void drawCard(Canvas c, Rect r, {Color? color, double radius = 10, bool outline = true, bool shadow = false}) {
    final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
    if (shadow) c.drawRRect(rr.shift(const Offset(0, 2)), Paint()..color = Colors.black12);
    c.drawRRect(rr, Paint()..color = color ?? scheme.surfaceContainerLowest);
    if (outline) {
      c.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = scheme.outlineVariant,
      );
    }
  }

  /// 버튼(채움 또는 옅은 바탕)
  void drawButton(Canvas c, Rect r, String label, {bool filled = true, IconData? icon, double size = 9.5}) {
    c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.height / 2.6)), Paint()..color = filled ? scheme.primary : scheme.secondaryContainer);
    final color = filled ? scheme.onPrimary : scheme.onSecondaryContainer;
    if (icon == null) {
      drawText(c, label, r.center, color: color, size: size, bold: true, center: true, maxWidth: r.width - 6);
      return;
    }
    final tp = textPainter(label, color, size: size, bold: true);
    final w = tp.width + 14;
    final x = r.center.dx - w / 2;
    drawIcon(c, icon, Offset(x + 5, r.center.dy), size: size + 2, color: color);
    tp.paint(c, Offset(x + 14, r.center.dy - tp.height / 2));
  }

  /// 아이콘 글리프(가운데 [p])
  void drawIcon(Canvas c, IconData icon, Offset p, {double size = 12, Color? color}) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(fontFamily: icon.fontFamily, package: icon.fontPackage, fontSize: size, color: color ?? scheme.onSurfaceVariant),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, p - Offset(tp.width / 2, tp.height / 2));
  }

  /// 알약 모양 칩
  Rect drawChip(Canvas c, Offset topLeft, String label, {Color? dot, bool selected = false, double size = 9}) {
    final tp = textPainter(label, selected ? scheme.onPrimaryContainer : scheme.onSurface, size: size, bold: selected);
    final w = tp.width + (dot != null ? 22 : 14);
    final r = Rect.fromLTWH(topLeft.dx, topLeft.dy, w, 17);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(9)), Paint()..color = selected ? scheme.primaryContainer : scheme.surfaceContainerHigh);
    if (dot != null) c.drawCircle(Offset(r.left + 8, r.center.dy), 3.2, Paint()..color = dot);
    tp.paint(c, Offset(r.left + (dot != null ? 14 : 7), r.center.dy - tp.height / 2));
    return r;
  }

  /// 글자 대신 쓰는 회색 막대
  void drawBar(Canvas c, Rect r, {Color? color}) =>
      c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.height / 2)), Paint()..color = color ?? scheme.outlineVariant.withValues(alpha: 0.7));

  /// 동그란 사람 얼굴(공동 작업 멤버)
  void drawAvatar(Canvas c, Offset p, Color color, String initial, {double r = 10}) {
    c.drawCircle(p, r, Paint()..color = color);
    drawText(c, initial, p, color: Colors.white, size: r * 0.95, bold: true, center: true);
  }

  /// 체크 표시
  void drawCheck(Canvas c, Offset p, {double r = 7, Color? color}) {
    c.drawCircle(p, r, Paint()..color = color ?? Colors.green.shade600);
    final path = Path()
      ..moveTo(p.dx - r * 0.45, p.dy)
      ..lineTo(p.dx - r * 0.1, p.dy + r * 0.38)
      ..lineTo(p.dx + r * 0.5, p.dy - r * 0.35);
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.28
        ..strokeCap = StrokeCap.round
        ..color = Colors.white,
    );
  }
}

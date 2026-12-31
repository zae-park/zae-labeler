// lib/src/features/project/presentation/widgets/kind_illustration.dart
//
// 라벨링 종류별 결과 모양을 보여 주는 작은 그림(새 프로젝트의 모드 고르기).
// 글 설명만으로는 "상자 / 다각형 / 칠하기"의 차이를 떠올리기 어려워 결과 예시를 그립니다.
import 'package:material_ui/material_ui.dart';

import '../../../../core/models/label/label_taxonomy.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

class KindIllustration extends StatelessWidget {
  final LabelKind kind;
  final double width;
  final bool selected;
  const KindIllustration({super.key, required this.kind, this.width = 64, this.selected = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusXs),
      child: SizedBox(
        width: width,
        height: width * 0.75,
        child: CustomPaint(
          painter: _KindPainter(
            kind,
            bg: selected ? scheme.surface : scheme.surfaceContainerHighest,
            ink: scheme.onSurfaceVariant.withValues(alpha: 0.35),
            a: const Color(0xFFE5484D),
            b: const Color(0xFF3E8BFF),
            c: const Color(0xFF30A46C),
          ),
        ),
      ),
    );
  }
}

class _KindPainter extends CustomPainter {
  final LabelKind kind;
  final Color bg, ink, a, b, c;
  _KindPainter(this.kind, {required this.bg, required this.ink, required this.a, required this.b, required this.c});

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    canvas.drawRect(Offset.zero & s, Paint()..color = bg);
    final sw = w / 32;
    Paint stroke(Color col) => Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    Paint fill(Color col, [double al = 0.3]) => Paint()..color = col.withValues(alpha: al);
    final inkFill = Paint()..color = ink;

    // 공통 "사진": 원 두 개
    void photo() {
      canvas.drawCircle(Offset(w * 0.3, h * 0.6), h * 0.2, inkFill);
      canvas.drawCircle(Offset(w * 0.7, h * 0.4), h * 0.17, inkFill);
    }

    // 작은 이름표
    void tag(Offset at, Color col, double tw) {
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(at.dx, at.dy, tw, h * 0.18), Radius.circular(h * 0.05));
      canvas.drawRRect(r, Paint()..color = col);
    }

    switch (kind) {
      case LabelKind.item:
        photo();
        tag(Offset(w * 0.08, h * 0.1), a, w * 0.34);
      case LabelKind.pair:
        final l = Rect.fromLTWH(w * 0.06, h * 0.22, w * 0.32, h * 0.56), r = Rect.fromLTWH(w * 0.62, h * 0.22, w * 0.32, h * 0.56);
        canvas.drawRRect(RRect.fromRectAndRadius(l, Radius.circular(sw * 2)), inkFill);
        canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(sw * 2)), inkFill);
        final p = stroke(b);
        canvas.drawLine(Offset(w * 0.42, h * 0.5), Offset(w * 0.58, h * 0.5), p);
        canvas.drawLine(Offset(w * 0.53, h * 0.4), Offset(w * 0.58, h * 0.5), p);
        canvas.drawLine(Offset(w * 0.53, h * 0.6), Offset(w * 0.58, h * 0.5), p);
        tag(Offset(w * 0.37, h * 0.06), b, w * 0.26);
      case LabelKind.mask:
        photo();
        final cell = w / 12;
        for (final (x, y) in const [(2, 5), (3, 5), (4, 5), (2, 6), (3, 6), (4, 6), (5, 6), (3, 7), (4, 7), (2, 4), (3, 4)]) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell * 0.75, cell, cell * 0.75), fill(a, 0.55));
        }
        for (final (x, y) in const [(8, 2), (9, 2), (7, 3), (8, 3), (9, 3), (8, 4)]) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell * 0.75 + h * 0.05, cell, cell * 0.75), fill(c, 0.55));
        }
      case LabelKind.box:
        photo();
        final r1 = Rect.fromCenter(center: Offset(w * 0.3, h * 0.6), width: h * 0.5, height: h * 0.5);
        final r2 = Rect.fromCenter(center: Offset(w * 0.7, h * 0.4), width: h * 0.44, height: h * 0.44);
        canvas.drawRect(r1, stroke(a));
        canvas.drawRect(r2, stroke(b));
        tag(r1.topLeft.translate(0, -h * 0.18), a, w * 0.16);
      case LabelKind.polygon:
        photo();
        final p = Path()
          ..addPolygon([
            Offset(w * 0.18, h * 0.5),
            Offset(w * 0.28, h * 0.36),
            Offset(w * 0.42, h * 0.5),
            Offset(w * 0.4, h * 0.76),
            Offset(w * 0.22, h * 0.8),
          ], true);
        canvas.drawPath(p, fill(a, 0.35));
        canvas.drawPath(p, stroke(a));
        for (final m in p.computeMetrics()) {
          for (var t = 0.0; t < m.length; t += m.length / 5) {
            final pos = m.getTangentForOffset(t)?.position;
            if (pos != null) canvas.drawCircle(pos, sw * 1.2, Paint()..color = a);
          }
        }
      case LabelKind.point:
        final pts = [
          Offset(w * 0.5, h * 0.2),
          Offset(w * 0.5, h * 0.48),
          Offset(w * 0.3, h * 0.38),
          Offset(w * 0.7, h * 0.38),
          Offset(w * 0.38, h * 0.82),
          Offset(w * 0.62, h * 0.82),
        ];
        final line = stroke(ink);
        for (final (i, j) in const [(0, 1), (1, 2), (1, 3), (1, 4), (1, 5)]) {
          canvas.drawLine(pts[i], pts[j], line);
        }
        for (final (i, p) in pts.indexed) {
          canvas.drawCircle(p, sw * 1.8, Paint()..color = [a, b, c][i % 3]);
        }
      case LabelKind.textSpan:
        final lineP = Paint()..color = ink;
        for (var i = 0; i < 4; i++) {
          final y = h * (0.18 + i * 0.2);
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.08, y, w * (i == 3 ? 0.5 : 0.84), h * 0.08), Radius.circular(h)), lineP);
        }
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.3, h * 0.36, w * 0.3, h * 0.12), Radius.circular(sw)), fill(a, 0.6));
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.08, h * 0.76, w * 0.22, h * 0.12), Radius.circular(sw)), fill(b, 0.6));
      case LabelKind.timeSpan:
        canvas.drawRect(Rect.fromLTWH(w * 0.36, h * 0.1, w * 0.26, h * 0.8), fill(a, 0.25));
        final path = Path()..moveTo(0, h * 0.6);
        for (var i = 1; i <= 16; i++) {
          final x = w * i / 16;
          final y = h * (0.55 + 0.22 * ((i * 37) % 7 - 3) / 3) - (x > w * 0.36 && x < w * 0.62 ? h * 0.2 : 0);
          path.lineTo(x, y.clamp(h * 0.12, h * 0.88));
        }
        canvas.drawPath(path, stroke(b));
    }
  }

  @override
  bool shouldRepaint(_KindPainter old) => old.kind != kind || old.bg != bg;
}

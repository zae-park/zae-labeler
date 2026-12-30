// lib/src/features/label/presentation/widgets/animated_segment_bar.dart
//
// 진행 막대(여러 색 구간). 값이 바뀌면 구간 경계가 부드럽게 움직입니다. "동작 줄이기"면 바로 바뀝니다.
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// 막대의 한 구간: 개수와 색.
typedef BarSegment = ({int count, Color color});

class AnimatedSegmentBar extends StatelessWidget {
  final List<BarSegment> segments;
  final double height;
  final Duration duration;

  const AnimatedSegmentBar({super.key, required this.segments, this.height = 8, this.duration = const Duration(milliseconds: 400)});

  @override
  Widget build(BuildContext context) {
    final total = segments.fold<int>(0, (a, s) => a + s.count);
    final fractions = [for (final s in segments) total == 0 ? 0.0 : s.count / total];
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return SizedBox(
      height: height,
      child: TweenAnimationBuilder<List<double>>(
        tween: _FractionsTween(end: fractions),
        duration: reduce ? Duration.zero : duration,
        curve: Curves.easeOutCubic,
        builder: (context, values, _) => CustomPaint(
          painter: _SegmentPainter([for (var i = 0; i < segments.length; i++) (values.length > i ? values[i] : 0.0, segments[i].color)]),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _FractionsTween extends Tween<List<double>> {
  _FractionsTween({required List<double> end}) : super(end: end);

  @override
  List<double> lerp(double t) {
    final a = begin ?? end!;
    final b = end!;
    return [for (var i = 0; i < b.length; i++) lerpDouble(i < a.length ? a[i] : 0, b[i], t)!];
  }
}

class _SegmentPainter extends CustomPainter {
  final List<(double, Color)> parts;
  _SegmentPainter(this.parts);

  @override
  void paint(Canvas canvas, Size size) {
    var x = 0.0;
    final paint = Paint();
    for (final (f, color) in parts) {
      final w = f * size.width;
      if (w <= 0) continue;
      paint.color = color;
      canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), paint);
      x += w;
    }
  }

  @override
  bool shouldRepaint(_SegmentPainter old) => true;
}

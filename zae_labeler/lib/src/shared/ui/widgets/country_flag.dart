// lib/src/shared/ui/widgets/country_flag.dart
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 작은 국기(3:2). 국기 이모지는 Windows 등에서 글자로만 보여서 직접 그립니다.
/// 지원: KR, US, JP, CN, ES, IN. 그 밖의 코드는 회색 칸에 코드를 씁니다.
class CountryFlag extends StatelessWidget {
  final String countryCode;
  final double width;

  const CountryFlag(this.countryCode, {super.key, this.width = 24});

  static const supported = {'KR', 'US', 'JP', 'CN', 'ES', 'IN'};

  @override
  Widget build(BuildContext context) {
    final h = width * 2 / 3;
    final outline = Theme.of(context).colorScheme.outlineVariant;
    final code = countryCode.toUpperCase();
    return Semantics(
      label: code,
      excludeSemantics: true,
      child: Container(
        width: width,
        height: h,
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(width / 10),
          border: Border.all(color: outline, width: 0.6),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(width / 10),
          child: supported.contains(code)
              ? CustomPaint(key: ValueKey('flag-$code'), painter: _FlagPainter(code))
              : ColoredBox(
                  color: outline,
                  child: Center(
                    child: Text(
                      code,
                      style: TextStyle(fontSize: h * 0.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _FlagPainter extends CustomPainter {
  final String code;
  _FlagPainter(this.code);

  @override
  void paint(Canvas canvas, Size size) {
    // 30×20 격자 좌표로 그립니다.
    canvas.save();
    canvas.scale(size.width / 30, size.height / 20);
    switch (code) {
      case 'KR':
        _korea(canvas);
      case 'US':
        _usa(canvas);
      case 'JP':
        _japan(canvas);
      case 'CN':
        _china(canvas);
      case 'ES':
        _spain(canvas);
      case 'IN':
        _india(canvas);
    }
    canvas.restore();
  }

  static Paint _fill(int argb) => Paint()..color = Color(argb);

  void _japan(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 30, 20), _fill(0xFFFFFFFF));
    c.drawCircle(const Offset(15, 10), 6, _fill(0xFFBC002D));
  }

  void _spain(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 30, 20), _fill(0xFFAA151B));
    c.drawRect(const Rect.fromLTWH(0, 5, 30, 10), _fill(0xFFF1BF00));
  }

  void _india(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 30, 20 / 3), _fill(0xFFFF9933));
    c.drawRect(const Rect.fromLTWH(0, 20 / 3, 30, 20 / 3), _fill(0xFFFFFFFF));
    c.drawRect(const Rect.fromLTWH(0, 40 / 3, 30, 20 / 3), _fill(0xFF138808));
    const center = Offset(15, 10);
    final navy = _fill(0xFF000080);
    c.drawCircle(
      center,
      2.8,
      Paint()
        ..color = navy.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.45,
    );
    final spoke = Paint()
      ..color = navy.color
      ..strokeWidth = 0.18;
    for (var i = 0; i < 24; i++) {
      final a = i * math.pi / 12;
      c.drawLine(center, center + Offset(math.cos(a), math.sin(a)) * 2.7, spoke);
    }
    c.drawCircle(center, 0.55, navy);
  }

  void _china(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 30, 20), _fill(0xFFEE1C25));
    final yellow = _fill(0xFFFFFF00);
    c.drawPath(_star(const Offset(5, 5), 3, -math.pi / 2), yellow);
    // 작은 별 4개는 큰 별의 가운데를 향합니다.
    for (final p in const [Offset(10, 2), Offset(12, 4), Offset(12, 7), Offset(10, 9)]) {
      final toBig = math.atan2(5 - p.dy, 5 - p.dx);
      c.drawPath(_star(p, 1, toBig), yellow);
    }
  }

  void _usa(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 30, 20), _fill(0xFFFFFFFF));
    final red = _fill(0xFFB22234);
    const stripe = 20 / 13;
    for (var i = 0; i < 13; i += 2) {
      c.drawRect(Rect.fromLTWH(0, i * stripe, 30, stripe), red);
    }
    const cantonH = stripe * 7;
    c.drawRect(const Rect.fromLTWH(0, 0, 12, cantonH), _fill(0xFF3C3B6E));
    // 별 50개 대신 점 격자(작게 보일 때 같은 인상).
    final white = _fill(0xFFFFFFFF);
    for (var row = 0; row < 5; row++) {
      for (var col = 0; col < 6; col++) {
        final x = 1.2 + col * 1.92 + (row.isOdd ? 0.96 : 0);
        if (x > 11.2) continue;
        c.drawCircle(Offset(x, 1.1 + row * 2.1), 0.42, white);
      }
    }
  }

  void _korea(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 0, 30, 20), _fill(0xFFFFFFFF));
    const center = Offset(15, 10);
    const r = 5.0; // 태극 지름 = 세로의 1/2
    final diag = math.atan2(20, 30); // 건·곤 대각선
    final red = _fill(0xFFCD2E3A);
    final blue = _fill(0xFF0047A0);

    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(diag);
    c.drawCircle(Offset.zero, r, blue);
    c.drawArc(Rect.fromCircle(center: Offset.zero, radius: r), math.pi, math.pi, true, red);
    c.drawCircle(const Offset(-r / 2, 0), r / 2, red);
    c.drawCircle(const Offset(r / 2, 0), r / 2, blue);
    c.restore();

    // 괘: 막대 길이 r, 두께 r/6, 사이 r/12. 태극 가장자리에서 r/2 떨어져 있습니다.
    const bar = r / 6, gap = r / 12, len = r;
    const half = (3 * bar + 2 * gap) / 2;
    const dist = r + r / 2 + half;
    final black = _fill(0xFF000000);
    // (방향 각도, 각 막대가 끊겼는지[안쪽→바깥])
    final trigrams = <(double, List<bool>)>[
      (math.pi + diag, [false, false, false]), // 건(왼쪽 위)
      (-diag, [true, false, true]), // 감(오른쪽 위)
      (math.pi - diag, [false, true, false]), // 리(왼쪽 아래)
      (diag, [true, true, true]), // 곤(오른쪽 아래)
    ];
    for (final (angle, broken) in trigrams) {
      c.save();
      c.translate(center.dx + math.cos(angle) * dist, center.dy + math.sin(angle) * dist);
      c.rotate(angle + math.pi / 2);
      for (var i = 0; i < 3; i++) {
        final y = half - bar - i * (bar + gap); // 안쪽(태극 쪽)부터
        if (broken[i]) {
          c.drawRect(Rect.fromLTWH(-len / 2, y, len * 0.45, bar), black);
          c.drawRect(Rect.fromLTWH(len * 0.05, y, len * 0.45, bar), black);
        } else {
          c.drawRect(Rect.fromLTWH(-len / 2, y, len, bar), black);
        }
      }
      c.restore();
    }
  }

  /// 꼭짓점 하나가 [pointAngle] 방향을 향하는 오각별.
  static Path _star(Offset center, double radius, double pointAngle) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = pointAngle + i * math.pi / 5;
      final rr = i.isEven ? radius : radius * 0.382;
      final p = center + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_FlagPainter old) => old.code != code;
}

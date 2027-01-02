import 'package:material_ui/material_ui.dart';

/// 줄 길이를 고르게 맞추는 글(마지막 줄에 단어 하나만 남는 것을 막음).
/// 같은 줄 수가 유지되는 가장 좁은 폭을 찾아 그 폭으로 그립니다. 짧은 안내 문구용.
class BalancedText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  const BalancedText(this.text, {super.key, this.style, this.textAlign = TextAlign.start});

  @override
  Widget build(BuildContext context) {
    final plain = Text(text, style: style, textAlign: textAlign);
    return LayoutBuilder(
      builder: (context, box) {
        final max = box.maxWidth;
        if (!max.isFinite || max <= 0) return plain;
        final painter = TextPainter(
          text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          locale: Localizations.maybeLocaleOf(context),
        );
        int linesAt(double w) {
          painter.layout(maxWidth: w);
          return painter.computeLineMetrics().length;
        }

        final lines = linesAt(max);
        if (lines <= 1) {
          painter.dispose();
          return plain;
        }
        // 줄 수가 늘지 않는 가장 좁은 폭(이분 탐색)
        var lo = max / lines, hi = max;
        for (var i = 0; i < 12 && hi - lo > 1; i++) {
          final mid = (lo + hi) / 2;
          if (linesAt(mid) > lines) {
            lo = mid;
          } else {
            hi = mid;
          }
        }
        painter.dispose();
        final align = switch (textAlign) {
          TextAlign.center => Alignment.topCenter,
          TextAlign.right || TextAlign.end => AlignmentDirectional.topEnd,
          _ => AlignmentDirectional.topStart,
        };
        return Align(
          alignment: align,
          widthFactor: 1,
          child: SizedBox(width: (hi + 1).clamp(0, max), child: plain),
        );
      },
    );
  }
}

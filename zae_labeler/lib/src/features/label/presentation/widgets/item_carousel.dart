// lib/src/features/label/presentation/widgets/item_carousel.dart
//
// 분류 화면의 원통형 가로 넘김: 가운데 항목은 크게, 앞뒤 항목은 양옆에 살짝 돌려 작게 보여 줍니다.
// 항목마다 아래에 붙은 라벨을 보여 주어, 앞에서 어떻게 골랐는지 보면서 일관되게 고를 수 있습니다.
// 넘기면 원통이 돌듯 옆으로 미끄러집니다. "동작 줄이기" 설정이면 바로 바뀝니다.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

/// 카드 아래 한 줄에 보이는 라벨 하나(이름과 클래스 색).
typedef CarouselLabel = ({String name, Color color});

class ItemCarousel extends StatelessWidget {
  /// 지금 항목 번호.
  final int index;

  /// 전체 항목 수.
  final int count;

  /// 가운데(지금 항목)에 들어갈 실제 뷰어. 확대·밀기 같은 손동작은 이 뷰어가 맡습니다.
  final Widget center;

  /// 옆 항목 미리보기.
  final Widget Function(BuildContext context, int index) peekBuilder;

  /// 항목에 붙은 라벨(없으면 빈 목록).
  final List<CarouselLabel> Function(int index) labelsAt;

  /// 라벨이 없을 때 보일 글.
  final String emptyLabel;

  /// 옆 항목을 누르면 그 항목으로.
  final ValueChanged<int> onTapItem;

  /// 좁은 화면인지(카드 폭을 넓게).
  final bool compact;

  const ItemCarousel({
    super.key,
    required this.index,
    required this.count,
    required this.center,
    required this.peekBuilder,
    required this.labelsAt,
    required this.emptyLabel,
    required this.onTapItem,
    this.compact = false,
  });

  /// 옆으로 얼마나 돌리는지(라디안), 얼마나 줄이는지.
  static const _tilt = 0.55;
  static const _shrink = 0.2;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        // 옆 항목이 양쪽에 손가락 한 마디쯤 보이게 카드 폭을 정합니다.
        final cardW = w * (compact ? 0.66 : 0.56);
        final step = cardW * 0.93;
        final pad = compact ? 8.0 : 14.0;
        return TweenAnimationBuilder<double>(
          tween: Tween(end: index.toDouble()),
          duration: reduce ? Duration.zero : const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          builder: (context, pos, _) {
            final lo = math.max(0, pos.floor() - 2);
            final hi = math.min(count - 1, pos.ceil() + 2);
            // 먼 카드부터 그려 가까운 카드가 위에 오게
            final items = [for (var i = lo; i <= hi; i++) i]..sort((a, b) => (b - pos).abs().compareTo((a - pos).abs()));
            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [for (final i in items) _card(context, i, i - pos, cardW: cardW, step: step, width: w, pad: pad, tilt: compact ? 0.4 : _tilt)],
            );
          },
        );
      },
    );
  }

  Widget _card(
    BuildContext context,
    int i,
    double d, {
    required double cardW,
    required double step,
    required double width,
    required double pad,
    required double tilt,
  }) {
    final a = d.abs().clamp(0.0, 1.5);
    final scale = 1 - _shrink * a;
    // 원통 바깥에서 보듯 바깥쪽 가장자리가 멀어지게(가운데 쪽 가장자리가 크게 보임)
    final angle = d.clamp(-1.5, 1.5) * tilt;
    // 가운데에서 멀수록 살짝 더 안쪽으로 당겨 원통 가장자리처럼 붙여 보이게
    final x = width / 2 + d * step - cardW / 2;
    final current = i == index;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final light = theme.brightness == Brightness.light;
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: light ? scheme.surfaceContainerLowest : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: current ? null : Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: (light ? 0.08 : 0.3) * (1 - a / 1.5)),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: current ? center : GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => onTapItem(i), child: peekBuilder(context, i)),
            ),
            _Caption(key: ValueKey('carousel-caption-$i'), labels: labelsAt(i), empty: emptyLabel, number: i + 1, alignEnd: d < -0.5),
          ],
        ),
      ),
    );
    return Positioned(
      key: ValueKey('carousel-$i'),
      left: x,
      width: cardW,
      top: pad,
      bottom: pad,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateY(angle)
          ..scaleByDouble(scale, scale, 1, 1),
        // 옆 카드는 흐리게: 지금 항목에 눈이 가게
        child: Opacity(opacity: (1 - 0.45 * a.clamp(0.0, 1.0)).toDouble(), child: card),
      ),
    );
  }
}

/// 카드 아래 줄: 항목 번호와 붙은 라벨(클래스 색 점 + 이름). 왼쪽 옆 카드는 오른쪽 끝에 붙여 보이는 쪽에 둡니다.
class _Caption extends StatelessWidget {
  final List<CarouselLabel> labels;
  final String empty;
  final int number;
  final bool alignEnd;
  const _Caption({super.key, required this.labels, required this.empty, required this.number, this.alignEnd = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final num = Text(
      '$number',
      style: theme.textTheme.labelSmall?.copyWith(color: muted, fontFeatures: const [FontFeature.tabularFigures()]),
    );
    final body = labels.isEmpty
        ? Text(
            empty,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(color: muted),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (k, l) in labels.indexed) ...[
                if (k > 0) const SizedBox(width: 10),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: l.color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    l.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          );
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5))),
      ),
      child: Row(
        mainAxisAlignment: alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!alignEnd) ...[num, const SizedBox(width: 8)],
          Flexible(child: body),
          if (alignEnd) ...[const SizedBox(width: 8), num],
        ],
      ),
    );
  }
}

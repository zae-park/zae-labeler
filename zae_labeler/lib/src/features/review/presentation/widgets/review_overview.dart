// lib/src/features/review/presentation/widgets/review_overview.dart
//
// 검수 화면 요약: 진행·검수·불일치 막대와 거르기 칩.
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

import '../../domain/project_stats.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class ReviewOverview extends StatelessWidget {
  final ProjectStats stats;
  final StatusFilter status;
  final ReviewFilter review;
  final ValueChanged<StatusFilter> onStatus;
  final ValueChanged<ReviewFilter> onReview;

  /// 공동 작업에서 검수 대기 중인 항목 수
  final int disputed;
  const ReviewOverview({
    super.key,
    required this.stats,
    required this.status,
    required this.review,
    required this.onStatus,
    required this.onReview,
    this.disputed = 0,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = StatusColors.of(context);
    final labeled = stats.complete + stats.warning;
    final reviewed = stats.approved + stats.needsFix;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.review_overview, style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        _StackedBar(parts: [(stats.complete, colors.complete), (stats.warning, colors.warning), (stats.incomplete, colors.incomplete)]),
        const SizedBox(height: 8),
        _ChipRow(
          children: [
            _StatChip(
              label: l.status_complete,
              value: stats.complete,
              color: colors.complete,
              selected: status == StatusFilter.complete,
              onTap: () => onStatus(StatusFilter.complete),
            ),
            _StatChip(
              label: l.status_warning,
              value: stats.warning,
              color: colors.warning,
              selected: status == StatusFilter.warning,
              onTap: () => onStatus(StatusFilter.warning),
            ),
            _StatChip(
              label: l.status_incomplete,
              value: stats.incomplete,
              color: colors.incomplete,
              selected: status == StatusFilter.incomplete,
              onTap: () => onStatus(StatusFilter.incomplete),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: Text(l.review_reviewFilter, style: theme.textTheme.titleSmall)),
            Text(l.review_reviewedOf(reviewed, labeled), style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 8),
        _StackedBar(
          parts: [
            (stats.approved, context.tones.success),
            (stats.needsFix, theme.colorScheme.error),
            (stats.aiSuggested, theme.colorScheme.tertiary),
            (stats.unreviewed, colors.incomplete),
          ],
        ),
        const SizedBox(height: 8),
        _ChipRow(
          children: [
            _StatChip(
              label: l.review_approved,
              value: stats.approved,
              color: context.tones.success,
              selected: review == ReviewFilter.approved,
              onTap: () => onReview(ReviewFilter.approved),
            ),
            _StatChip(
              label: l.review_needsFix,
              value: stats.needsFix,
              color: theme.colorScheme.error,
              selected: review == ReviewFilter.needsFix,
              onTap: () => onReview(ReviewFilter.needsFix),
            ),
            if (stats.aiSuggested > 0)
              _StatChip(
                label: l.review_aiSuggested,
                value: stats.aiSuggested,
                color: theme.colorScheme.tertiary,
                selected: review == ReviewFilter.aiSuggested,
                onTap: () => onReview(ReviewFilter.aiSuggested),
              ),
            _StatChip(
              label: l.review_unreviewed,
              value: stats.unreviewed,
              color: colors.incomplete,
              selected: review == ReviewFilter.unreviewed,
              onTap: () => onReview(ReviewFilter.unreviewed),
            ),
          ],
        ),
        if (stats.hasAiDrafts) ...[
          const SizedBox(height: 20),
          Row(
            key: const Key('review-ai-accuracy'),
            children: [
              Icon(LucideIcons.bot, size: 18, color: theme.colorScheme.tertiary),
              const SizedBox(width: 6),
              Expanded(child: Text(l.review_aiAccuracy, style: theme.textTheme.titleSmall)),
              Text(
                stats.aiAcceptRate == null
                    ? l.review_aiNoneConfirmed
                    : l.review_aiAcceptRate((stats.aiAcceptRate! * 100).round(), stats.aiAsIs + stats.aiEdited),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          _StackedBar(parts: [(stats.aiAsIs, context.tones.success), (stats.aiEdited, context.tones.caution), (stats.aiSuggested, theme.colorScheme.tertiary)]),
          const SizedBox(height: 8),
          _ChipRow(
            children: [
              _StatChip(
                label: l.review_aiAsIs,
                value: stats.aiAsIs,
                color: context.tones.success,
                selected: false,
                onTap: () => onReview(ReviewFilter.approved),
              ),
              _StatChip(
                key: const Key('review-ai-edited-chip'),
                label: l.review_aiEdited,
                value: stats.aiEditedAll,
                color: context.tones.caution,
                selected: review == ReviewFilter.aiEdited,
                onTap: () => onReview(ReviewFilter.aiEdited),
              ),
              _StatChip(
                label: l.review_aiPending,
                value: stats.aiSuggested,
                color: theme.colorScheme.tertiary,
                selected: review == ReviewFilter.aiSuggested,
                onTap: () => onReview(ReviewFilter.aiSuggested),
              ),
            ],
          ),
        ],
        if (disputed > 0) ...[
          const SizedBox(height: 8),
          _ChipRow(
            children: [
              _StatChip(
                key: const Key('review-disputed-chip'),
                label: l.review_disputed,
                value: disputed,
                color: theme.colorScheme.error,
                selected: review == ReviewFilter.disputed,
                onTap: () => onReview(ReviewFilter.disputed),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// 숫자 칩을 한 줄에 같은 폭으로 나눠 채웁니다(휴대폰에서도 빈 칸 없이).
class _ChipRow extends StatelessWidget {
  final List<Widget> children;
  const _ChipRow({required this.children});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: children[i])],
    ],
  );
}

class _StackedBar extends StatelessWidget {
  final List<(int, Color)> parts;
  const _StackedBar({required this.parts});

  @override
  Widget build(BuildContext context) {
    final nonZero = parts.where((p) => p.$1 > 0).toList();
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: nonZero.isEmpty
            ? ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerHighest)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final p in nonZero)
                    Expanded(
                      flex: p.$1,
                      child: ColoredBox(color: p.$2),
                    ),
                ],
              ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _StatChip({super.key, required this.label, required this.value, required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: selected ? scheme.primaryContainer : (theme.brightness == Brightness.light ? scheme.surfaceContainerLowest : scheme.surfaceContainer),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        side: BorderSide(color: selected ? scheme.primary.withValues(alpha: 0.4) : scheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 72),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$value', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.1)),
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(backgroundColor: color, radius: 4),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// lib/src/features/review/ui/review_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/common/common_widgets.dart';
import 'package:zae_labeler/common/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/theme/app_theme.dart';

import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../label/ui/dialogs/export_dialog.dart';
import '../../label/ui/pages/labeling_page.dart';
import '../../label/ui/widgets/segmentation_grid.dart' show segmentationColorFor;
import '../../project/providers/project_providers.dart';
import '../logic/project_stats.dart';
import '../providers/review_providers.dart';
import 'prediction_import_dialog.dart';
import 'review_mark_button.dart' show showNeedsFixNoteDialog;
import '../../autolabel/ui/auto_label_dialog.dart';
import '../../activity/ui/activity_page.dart';

const double _kWide = 960;

/// 검수·통계: 진행·검수 요약, 클래스 분포, 거를 수 있는 항목 목록(눌러서 라벨링 화면으로).
class ReviewPage extends ConsumerStatefulWidget {
  final String projectId;
  const ReviewPage({super.key, required this.projectId});

  @override
  ConsumerState<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends ConsumerState<ReviewPage> {
  StatusFilter _status = StatusFilter.all;
  ReviewFilter _review = ReviewFilter.all;
  String? _class;
  String _query = '';
  final _search = TextEditingController();

  String get _id => widget.projectId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _filtered => _status != StatusFilter.all || _review != ReviewFilter.all || _class != null || _query.isNotEmpty;

  void _clearFilters() => setState(() {
    _status = StatusFilter.all;
    _review = ReviewFilter.all;
    _class = null;
    _query = '';
    _search.clear();
  });

  Future<void> _open(Project project, ReviewItem item) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '/labeling'),
        builder: (_) => LabelingPage(project: project, initialIndex: item.index),
      ),
    );
    // 라벨이 바뀌었을 수 있으니 다시 읽습니다.
    ref.invalidate(reviewLabelsProvider(_id));
    ref.invalidate(projectSummaryProvider(_id));
  }

  Future<void> _approveShown(List<ReviewItem> shown) async {
    final l = context.l10n;
    final targets = [
      for (final i in shown)
        if (ProjectStats.awaitsApproval(i)) i.id,
    ];
    if (targets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.review_nothingToApprove)));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.review_approveShown),
        content: Text(l.review_approveShownConfirm(targets.length)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.common_cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.review_approve)),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(projectListProvider.notifier).setReviewMarks(_id, {for (final id in targets) id: const ReviewMark.approved()});
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final project = ref.watch(projectByIdProvider(_id));
    final stats = ref.watch(projectStatsProvider(_id));

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.review_title),
            if (project != null)
              Text(
                project.name,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
          ],
        ),
        actions: [
          if (project != null)
            IconButton(
              key: const Key('review-activity'),
              icon: const Icon(Icons.timeline),
              tooltip: l.activity_title,
              onPressed: () => openActivityPage(context, project.id),
            ),
          if (project != null) AutoLabelButton(project: project),
          if (project != null) PredictionImportButton(project: project),
          if (project != null)
            IconButton(icon: const Icon(Icons.file_download_outlined), tooltip: l.export_title, onPressed: () => showExportDialog(context, project)),
          const SizedBox(width: 4),
        ],
      ),
      body: switch (stats) {
        AsyncData(:final value) when project != null => _body(context, project, value),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _body(BuildContext context, Project project, ProjectStats stats) {
    final shown = filterReviewItems(stats.items, status: _status, review: _review, classFilter: _class, query: _query);
    final summary = [
      _Overview(
        stats: stats,
        onStatus: (s) => setState(() => _status = _status == s ? StatusFilter.all : s),
        onReview: (r) => setState(() => _review = _review == r ? ReviewFilter.all : r),
        status: _status,
        review: _review,
      ),
      const SizedBox(height: 16),
      _ClassDistribution(project: project, stats: stats, selected: _class, onSelect: (c) => setState(() => _class = _class == c ? null : c)),
      const SizedBox(height: 24),
      ActivitySummaryCard(project: project),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _kWide;
        final filters = _filters(context, project, stats, shown);
        final list = shown.isEmpty
            ? SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(child: Text(context.l10n.review_noMatch)),
                ),
              )
            : SliverList.builder(
                itemCount: shown.length,
                itemBuilder: (context, i) => _ItemTile(key: ValueKey(shown[i].id), item: shown[i], project: project, onOpen: () => _open(project, shown[i])),
              );
        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 380,
                child: ListView(padding: const EdgeInsets.all(16), children: summary),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      sliver: SliverToBoxAdapter(child: filters),
                    ),
                    SliverPadding(padding: const EdgeInsets.fromLTRB(8, 0, 8, 24), sliver: list),
                  ],
                ),
              ),
            ],
          );
        }
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList.list(children: [...summary, const SizedBox(height: 24), filters]),
            ),
            SliverPadding(padding: const EdgeInsets.fromLTRB(8, 0, 8, 24), sliver: list),
          ],
        );
      },
    );
  }

  Widget _filters(BuildContext context, Project project, ProjectStats stats, List<ReviewItem> shown) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(l.review_items, style: theme.textTheme.titleMedium),
            const SizedBox(width: 8),
            Text('${shown.length} / ${stats.total}', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const Spacer(),
            if (_filtered)
              TextButton.icon(onPressed: _clearFilters, icon: const Icon(Icons.filter_alt_off_outlined, size: 18), label: Text(l.review_clearFilters)),
            const SizedBox(width: 4),
            OutlinedButton.icon(onPressed: () => _approveShown(shown), icon: const Icon(Icons.done_all, size: 18), label: Text(l.review_approveShown)),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 240,
              child: TextField(
                controller: _search,
                decoration: InputDecoration(prefixIcon: const Icon(Icons.search, size: 20), hintText: l.review_search),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            MenuChip<StatusFilter>(
              key: const Key('filter-status'),
              neutralValue: StatusFilter.all,
              label: l.review_status,
              value: _status,
              items: {
                StatusFilter.all: l.review_all,
                StatusFilter.complete: l.status_complete,
                StatusFilter.warning: l.status_warning,
                StatusFilter.incomplete: l.status_incomplete,
              },
              onChanged: (v) => setState(() => _status = v),
            ),
            MenuChip<ReviewFilter>(
              key: const Key('filter-review'),
              neutralValue: ReviewFilter.all,
              label: l.review_reviewFilter,
              value: _review,
              items: {
                ReviewFilter.all: l.review_all,
                ReviewFilter.unreviewed: l.review_unreviewed,
                ReviewFilter.approved: l.review_approved,
                ReviewFilter.needsFix: l.review_needsFix,
                ReviewFilter.aiSuggested: l.review_aiSuggested,
              },
              onChanged: (v) => setState(() => _review = v),
            ),
            MenuChip<String?>(
              key: const Key('filter-class'),
              highlighted: _class != null,
              label: l.review_class,
              value: _class,
              items: {null: l.review_allClasses, for (final c in stats.classes) c.name: c.name},
              onChanged: (v) => setState(() => _class = v),
            ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 요약
// ─────────────────────────────────────────────────────────────────────────────

class _Overview extends StatelessWidget {
  final ProjectStats stats;
  final StatusFilter status;
  final ReviewFilter review;
  final ValueChanged<StatusFilter> onStatus;
  final ValueChanged<ReviewFilter> onReview;
  const _Overview({required this.stats, required this.status, required this.review, required this.onStatus, required this.onReview});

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
        Wrap(
          spacing: 8,
          runSpacing: 8,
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
            (stats.approved, Colors.green.shade600),
            (stats.needsFix, theme.colorScheme.error),
            (stats.aiSuggested, theme.colorScheme.tertiary),
            (stats.unreviewed, colors.incomplete),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _StatChip(
              label: l.review_approved,
              value: stats.approved,
              color: Colors.green.shade600,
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
      ],
    );
  }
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
  const _StatChip({required this.label, required this.value, required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: selected ? scheme.primaryContainer : (theme.brightness == Brightness.light ? scheme.surfaceContainerLowest : scheme.surfaceContainer),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: selected ? scheme.primary.withValues(alpha: 0.4) : scheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 96),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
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
                    Text(label, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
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

// ─────────────────────────────────────────────────────────────────────────────
// 클래스 분포
// ─────────────────────────────────────────────────────────────────────────────

class _ClassDistribution extends StatelessWidget {
  final Project project;
  final ProjectStats stats;
  final String? selected;
  final ValueChanged<String> onSelect;
  const _ClassDistribution({required this.project, required this.stats, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final instances = ProjectStats.countsInstances(project.mode);
    final max = stats.classes.fold<int>(0, (m, c) => c.items > m ? c.items : m);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.review_classes, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final (i, c) in stats.classes.indexed)
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => onSelect(c.name),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(color: selected == c.name ? theme.colorScheme.secondaryContainer : null, borderRadius: BorderRadius.circular(8)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(radius: 5, backgroundColor: c.unknown ? Colors.grey : segmentationColorFor(i)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(c.name, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium),
                      ),
                      if (c.unknown)
                        Tooltip(
                          message: l.review_unknownClass,
                          child: Icon(Icons.warning_amber_rounded, size: 16, color: StatusColors.of(context).warning),
                        ),
                      const SizedBox(width: 8),
                      Text(_countText(l, c, instances), style: theme.textTheme.bodySmall),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      minHeight: 5,
                      value: max == 0 ? 0 : c.items / max,
                      color: c.unknown ? Colors.grey : segmentationColorFor(i),
                      backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _countText(AppLocalizations l, ClassStat c, bool instances) {
    final items = l.review_itemsCount(c.items);
    if (!instances) return items;
    final n = switch (project.mode) {
      LabelingMode.boundingBox => l.review_boxesCount(c.instances),
      LabelingMode.polygon => l.review_polygonsCount(c.instances),
      _ => l.review_cellsCount(c.instances),
    };
    return '$items · $n';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 항목
// ─────────────────────────────────────────────────────────────────────────────

class _ItemTile extends ConsumerWidget {
  final ReviewItem item;
  final Project project;
  final VoidCallback onOpen;
  const _ItemTile({super.key, required this.item, required this.project, required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = StatusColors.of(context);
    final notifier = ref.read(projectListProvider.notifier);
    final mark = item.mark;
    final instances = ProjectStats.countsInstances(project.mode);
    final labelText = item.counts.isEmpty ? l.review_noLabel : [for (final e in item.counts.entries) instances ? '${e.key} ×${e.value}' : e.key].join(', ');
    final statusColor = switch (item.status) {
      LabelStatus.complete => colors.complete,
      LabelStatus.warning => colors.warning,
      LabelStatus.incomplete => colors.incomplete,
    };

    return ListTile(
      onTap: onOpen,
      leading: SizedBox(
        width: 44,
        child: Row(
          children: [
            Container(
              width: 4,
              height: 32,
              decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(width: 8),
            Text('${item.index + 1}', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
      title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            labelText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: item.counts.isEmpty ? TextStyle(color: theme.colorScheme.onSurfaceVariant, fontStyle: FontStyle.italic) : null,
          ),
          if (mark?.status == ReviewStatus.needsFix && mark!.note.isNotEmpty)
            Text(
              mark.note,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          if (mark?.status == ReviewStatus.aiSuggested)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.smart_toy_outlined, size: 14, color: theme.colorScheme.tertiary),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    mark!.note.isEmpty ? l.review_aiSuggested : '${l.review_aiSuggested} · ${mark.note}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: theme.colorScheme.tertiary),
                  ),
                ),
              ],
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: l.review_approve,
            isSelected: mark?.status == ReviewStatus.approved,
            icon: const Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.verified, color: Colors.green.shade600),
            onPressed: () => notifier.setReviewMark(project.id, item.id, mark?.status == ReviewStatus.approved ? null : const ReviewMark.approved()),
          ),
          IconButton(
            tooltip: mark?.status == ReviewStatus.needsFix ? l.review_clear : l.review_markNeedsFix,
            isSelected: mark?.status == ReviewStatus.needsFix,
            icon: const Icon(Icons.outlined_flag),
            selectedIcon: Icon(Icons.flag, color: theme.colorScheme.error),
            onPressed: () async {
              if (mark?.status == ReviewStatus.needsFix) {
                await notifier.setReviewMark(project.id, item.id, null);
                return;
              }
              final note = await showNeedsFixNoteDialog(context);
              if (note != null) await notifier.setReviewMark(project.id, item.id, ReviewMark(ReviewStatus.needsFix, note));
            },
          ),
          if (mark?.status == ReviewStatus.needsFix)
            IconButton(
              tooltip: l.review_note,
              icon: const Icon(Icons.edit_note),
              onPressed: () async {
                final note = await showNeedsFixNoteDialog(context, initial: mark!.note);
                if (note != null) await notifier.setReviewMark(project.id, item.id, ReviewMark(ReviewStatus.needsFix, note));
              },
            ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/common/common_widgets.dart';
import 'package:zae_labeler/common/i18n.dart';
import 'package:zae_labeler/theme/app_theme.dart';

import '../../../../core/models/project/project_model.dart';
import '../../../label/ui/dialogs/export_dialog.dart';
import '../../../label/ui/pages/labeling_page.dart';
import '../../../label/use_cases/label_use_cases.dart';
import '../../../review/ui/review_page.dart';
import '../../providers/project_providers.dart';
import '../pages/configuration_page.dart';
import '../../../activity/activity_providers.dart';
import '../../../activity/ui/activity_page.dart';
import '../../../activity/ui/activity_widgets.dart';

enum _TileAction { edit, review, activity, export, download, share, delete }

/// 프로젝트 카드. 카드를 누르면 라벨링을 이어서 시작하고, 나머지 작업은 ⋮ 메뉴에 있습니다.
class ProjectTile extends ConsumerWidget {
  final Project project;

  const ProjectTile({super.key, required this.project});

  Future<void> _openLabelingPage(BuildContext context, WidgetRef ref) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '/labeling'),
        builder: (_) => LabelingPage(project: project),
      ),
    );
    // 라벨링 후 진행률 요약 갱신
    if (result == true) ref.invalidate(projectSummaryProvider(project.id));
  }

  Future<void> _openReviewPage(BuildContext context, WidgetRef ref) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '/review'),
        builder: (_) => ReviewPage(projectId: project.id),
      ),
    );
    ref.invalidate(projectSummaryProvider(project.id));
  }

  void _openEditPage(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '/configuration'),
        builder: (_) => ConfigureProjectPage(project: project),
      ),
    );
  }

  Future<void> _download(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(projectListProvider.notifier).exportConfig(project);
    } catch (e) {
      if (context.mounted) GlobalAlertManager.show(context, context.l10n.projectTile_downloadFailed('$e'), type: AlertType.error);
    }
  }

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(projectListProvider.notifier).share(project);
      if (context.mounted) GlobalAlertManager.show(context, context.l10n.projectTile_shareReady, type: AlertType.success);
    } catch (e) {
      if (context.mounted) GlobalAlertManager.show(context, context.l10n.projectTile_shareFailed('$e'), type: AlertType.error);
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.projectTile_delete),
        content: Text('${context.l10n.projectTile_deleteEnsure} "${project.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.common_cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.projectTile_delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref.read(projectListProvider.notifier).remove(project.id);
    if (context.mounted) {
      GlobalAlertManager.show(context, '${context.l10n.projectTile_deleteMessage}: ${project.name}', type: AlertType.success);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final summary = ref.watch(projectSummaryProvider(project.id)).value;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openLabelingPage(context, ref),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      project.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  PopupMenuButton<_TileAction>(
                    tooltip: l.projectTile_more,
                    onSelected: (a) => switch (a) {
                      _TileAction.edit => _openEditPage(context),
                      _TileAction.review => _openReviewPage(context, ref),
                      _TileAction.activity => openActivityPage(context, project.id),
                      _TileAction.export => showExportDialog(context, project),
                      _TileAction.download => _download(context, ref),
                      _TileAction.share => _share(context, ref),
                      _TileAction.delete => _confirmDelete(context, ref),
                    },
                    itemBuilder: (_) => [
                      _item(_TileAction.edit, Icons.edit_outlined, l.projectTile_edit),
                      _item(_TileAction.review, Icons.insights_outlined, l.review_title),
                      _item(_TileAction.activity, Icons.timeline, l.activity_title),
                      _item(_TileAction.export, Icons.file_download_outlined, l.export_title),
                      _item(_TileAction.download, Icons.settings_backup_restore, l.projectTile_download),
                      _item(_TileAction.share, Icons.share_outlined, l.projectTile_share),
                      const PopupMenuDivider(),
                      _item(_TileAction.delete, Icons.delete_outline, l.projectTile_delete, color: theme.colorScheme.error),
                    ],
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _ModeBadge(label: project.mode.label(l)),
                        Text('${l.projectTile_dataCount(project.dataInfos.length)} · ${l.projectTile_classCount(project.classes.length)}', style: muted),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _ClassPreview(classes: project.classes),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _ProgressBar(summary: summary),
                              const SizedBox(height: 6),
                              Text(summary == null ? '…' : l.projectTile_progress(summary.complete, summary.total), style: muted),
                              _LastActivity(projectId: project.id, style: muted),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.tonalIcon(
                          onPressed: () => _openLabelingPage(context, ref),
                          icon: const Icon(Icons.play_arrow, size: 18),
                          label: Text(l.projectTile_label),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PopupMenuItem<_TileAction> _item(_TileAction value, IconData icon, String label, {Color? color}) => PopupMenuItem(
    value: value,
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(label, style: color == null ? null : TextStyle(color: color)),
    ),
  );
}

class _ModeBadge extends StatelessWidget {
  final String label;
  const _ModeBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: scheme.secondaryContainer, borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: scheme.onSecondaryContainer)),
    );
  }
}

/// 클래스 이름 미리보기(앞쪽 몇 개 + 나머지 개수).
class _ClassPreview extends StatelessWidget {
  final List<String> classes;
  const _ClassPreview({required this.classes});

  static const _max = 4;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    Widget chip(String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: style, overflow: TextOverflow.ellipsis),
    );
    return SizedBox(
      height: 24,
      child: ClipRect(
        child: Wrap(
          spacing: 6,
          clipBehavior: Clip.hardEdge,
          children: [for (final c in classes.take(_max)) chip(c), if (classes.length > _max) chip('+${classes.length - _max}')],
        ),
      ),
    );
  }
}

/// 완료(초록)·경고(주황)·미완료(회색)로 나뉜 진행률 막대.
class _ProgressBar extends StatelessWidget {
  final LabelingSummary? summary;
  const _ProgressBar({required this.summary});

  @override
  Widget build(BuildContext context) {
    final colors = StatusColors.of(context);
    final s = summary;
    final rest = s == null ? 1 : s.total - s.complete - s.warning;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 6,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s != null && s.complete > 0)
              Expanded(
                flex: s.complete,
                child: ColoredBox(color: colors.complete),
              ),
            if (s != null && s.warning > 0)
              Expanded(
                flex: s.warning,
                child: ColoredBox(color: colors.warning),
              ),
            if (rest > 0 || s == null || s.total == 0)
              Expanded(
                flex: rest > 0 ? rest : 1,
                child: ColoredBox(color: colors.incomplete),
              ),
          ],
        ),
      ),
    );
  }
}

/// 프로젝트 카드: 마지막 작업 시각(과 작업자). 기록이 없으면 아무것도 보이지 않습니다.
class _LastActivity extends ConsumerWidget {
  final String projectId;
  final TextStyle? style;

  const _LastActivity({required this.projectId, this.style});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = ref.watch(projectLastActivityProvider(projectId)).value;
    if (last == null) return const SizedBox.shrink();
    final l = context.l10n;
    final (at, actor) = last;
    final when = relativeTime(l, at);
    // 혼자 쓸 때(이 기기)는 이름을 붙이지 않습니다.
    final text = actor == null || actor.isLocal ? l.activity_last(when) : l.activity_lastBy(when, actorLabel(l, actor));
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(text, key: const Key('project-last-activity'), style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

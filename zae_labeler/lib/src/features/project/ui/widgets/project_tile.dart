import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

import '../../../../core/models/project/project_model.dart';
import '../../../label/ui/dialogs/export_dialog.dart';
import '../../../label/ui/pages/labeling_page.dart';
import '../../../label/use_cases/label_use_cases.dart';
import '../../../review/ui/review_page.dart';
import '../../providers/project_providers.dart';
import '../pages/configuration_page.dart';
import 'mode_icon.dart';
import '../../logic/project_search.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../activity/activity_providers.dart';
import '../../../activity/ui/activity_page.dart';
import '../../../activity/ui/activity_widgets.dart';
import '../../../cloud/collab/collab_providers.dart';
import '../../../cloud/collab/shared_project.dart';
import '../../../cloud/ui/collab_sheet.dart';
import '../../../cloud/collab/collab_data.dart';
import '../../../cloud/collab/label_disputes.dart';
import '../../../cloud/ui/collab_setup_sheet.dart';
import '../../../auth/providers/auth_provider.dart';

enum _TileAction { edit, collab, review, activity, export, download, share, delete }

/// 프로젝트 카드. 카드를 누르면 라벨링을 이어서 시작하고, 나머지 작업은 ⋮ 메뉴에 있습니다.
class ProjectTile extends ConsumerWidget {
  final Project project;

  /// 검색 중이면 맞은 곳(이름 외에 파일·클래스·작업자가 맞았으면 카드에 알려 줍니다).
  final ProjectMatch? match;

  const ProjectTile({super.key, required this.project, this.match});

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
    final meta = ref.read(sharedMetaProvider(project.id));
    final role = meta?.roleOf(ref.read(currentUidProvider));
    // 공동 작업 멤버는 지우기 대신 나가기(공동 작업 화면에서)
    if (meta != null && role != SharedRole.owner) return showCollabSheet(context, project);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.projectTile_delete),
        content: Text('${context.l10n.projectTile_deleteEnsure} "${project.name}"?${meta != null ? '\n\n${context.l10n.collab_deleteShared}' : ''}'),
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
    final shared = ref.watch(sharedMetaProvider(project.id));
    final myRole = shared?.roleOf(ref.watch(currentUidProvider));
    final signedIn = ref.watch(authProvider.select((a) => a.isSignedIn));
    final setupPending = shared != null && ref.watch(collabSetupProvider.select((s) => s.contains(project.id)));
    final conflicts = shared == null ? 0 : ref.watch(openDisputesProvider(project.id)).length;

    final menu = PopupMenuButton<_TileAction>(
      tooltip: l.projectTile_more,
      icon: const Icon(Icons.more_horiz_rounded),
      onSelected: (a) => switch (a) {
        _TileAction.edit => _openEditPage(context),
        _TileAction.collab => showCollabSheet(context, project),
        _TileAction.review => _openReviewPage(context, ref),
        _TileAction.activity => openActivityPage(context, project.id),
        _TileAction.export => showExportDialog(context, project),
        _TileAction.download => _download(context, ref),
        _TileAction.share => _share(context, ref),
        _TileAction.delete => _confirmDelete(context, ref),
      },
      itemBuilder: (_) => [
        _item(_TileAction.edit, Icons.edit_outlined, l.projectTile_edit),
        _item(
          _TileAction.collab,
          signedIn ? Icons.group_outlined : Icons.lock_outline_rounded,
          l.collab_menu,
          subtitle: signedIn ? null : l.collab_signInRequired,
        ),
        _item(_TileAction.review, Icons.insights_outlined, l.review_title),
        _item(_TileAction.activity, Icons.timeline_rounded, l.activity_title),
        _item(_TileAction.export, Icons.file_download_outlined, l.export_title),
        _item(_TileAction.download, Icons.settings_backup_restore_rounded, l.projectTile_download),
        _item(_TileAction.share, Icons.share_outlined, l.projectTile_share),
        const PopupMenuDivider(),
        if (shared != null && myRole != SharedRole.owner)
          _item(_TileAction.delete, Icons.logout_rounded, l.collab_leave, color: theme.colorScheme.error)
        else
          _item(_TileAction.delete, Icons.delete_outline, l.projectTile_delete, color: theme.colorScheme.error),
      ],
    );
    final percent = summary == null || summary.total == 0 ? null : (summary.complete * 100 / summary.total).floor();
    final hint = match == null ? null : _matchText(l, match!);
    final started = summary != null && summary.complete + summary.warning > 0;

    return _HoverCard(
      onTap: () => _openLabelingPage(context, ref),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ModeIconBox(mode: project.mode),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        project.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            project.mode.label(l),
                            style: muted?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w600),
                          ),
                          Text('·', style: muted),
                          Text('${l.projectTile_dataCount(project.dataInfos.length)} · ${l.projectTile_classCount(project.classes.length)}', style: muted),
                          if (shared != null)
                            Tooltip(
                              message: shared.memberNames.join(', '),
                              child: Row(
                                key: const Key('project-shared-badge'),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('·', style: muted),
                                  const SizedBox(width: 6),
                                  Icon(Icons.group_rounded, size: 14, color: theme.colorScheme.tertiary),
                                  const SizedBox(width: 3),
                                  Text(
                                    myRole == SharedRole.viewer
                                        ? '${l.collab_badge(shared.memberCount)} · ${l.collab_viewOnly}'
                                        : l.collab_badge(shared.memberCount),
                                    style: muted?.copyWith(color: theme.colorScheme.tertiary, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                menu,
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hint != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      key: const Key('project-match-hint'),
                      children: [
                        Icon(Icons.search_rounded, size: 14, color: theme.colorScheme.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            hint,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: muted?.copyWith(color: theme.colorScheme.primary),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (setupPending || conflicts > 0) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (setupPending)
                          ActionChip(
                            key: const Key('project-setup-chip'),
                            avatar: const Icon(Icons.playlist_add_check_rounded, size: 18),
                            label: Text(l.collabSetup_resume),
                            onPressed: () => showCollabSetupSheet(context, project.id),
                          ),
                        if (conflicts > 0)
                          ActionChip(
                            key: const Key('project-conflict-chip'),
                            avatar: Icon(Icons.call_split_rounded, size: 18, color: theme.colorScheme.error),
                            label: Text(l.projectList_conflicts(conflicts)),
                            onPressed: () => _openLabelingPage(context, ref),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  _ClassPreview(classes: project.classes),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(child: _ProgressBar(summary: summary)),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 40,
                        child: Text(
                          percent == null ? '–' : '$percent%',
                          textAlign: TextAlign.end,
                          style: theme.textTheme.labelLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(summary == null ? '…' : l.projectTile_progress(summary.complete, summary.total), style: muted),
                            _LastActivity(projectId: project.id, style: muted),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      (started ? FilledButton.icon : FilledButton.tonalIcon)(
                        onPressed: () => _openLabelingPage(context, ref),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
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
    );
  }

  /// 이름 말고 다른 곳이 맞았을 때 보여 줄 한 줄.
  static String? _matchText(AppLocalizations l, ProjectMatch m) {
    final parts = [
      if (m.classes.isNotEmpty) l.projectList_matchClass(m.classes.join(', ')),
      if (m.fileCount > 0) l.projectList_matchFile(m.fileCount, m.files.first),
      if (m.actors.isNotEmpty) l.projectList_matchActor(m.actors.join(', ')),
      if (m.noteCount > 0) l.projectList_matchNote(m.noteCount, m.notes.first.$2, m.notes.first.$1),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  PopupMenuItem<_TileAction> _item(_TileAction value, IconData icon, String label, {Color? color, String? subtitle}) => PopupMenuItem(
    value: value,
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(label, style: color == null ? null : TextStyle(color: color)),
      subtitle: subtitle == null ? null : Text(subtitle),
    ),
  );
}

/// 마우스를 올리면 테두리가 짙어지고 살짝 떠오르는 카드.
class _HoverCard extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;
  const _HoverCard({required this.onTap, required this.child});

  @override
  State<_HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<_HoverCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final light = theme.brightness == Brightness.light;
    final radius = BorderRadius.circular(AppTheme.radiusLg + 2);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hover ? -2 : 0, 0),
        decoration: BoxDecoration(
          color: light ? scheme.surfaceContainerLowest : scheme.surfaceContainer,
          borderRadius: radius,
          border: Border.all(color: _hover ? scheme.primary.withValues(alpha: 0.35) : scheme.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: light ? (_hover ? 0.08 : 0.03) : (_hover ? 0.35 : 0.0)),
              blurRadius: _hover ? 20 : 6,
              offset: Offset(0, _hover ? 8 : 2),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(borderRadius: radius, onTap: widget.onTap, child: widget.child),
        ),
      ),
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
        color: theme.brightness == Brightness.light ? theme.colorScheme.surfaceContainer : theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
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
        height: 8,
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

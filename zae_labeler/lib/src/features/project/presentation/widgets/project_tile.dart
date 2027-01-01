import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

import '../../../../core/models/data/data_info.dart';
import '../../../../core/models/project/project_model.dart';
import '../../../../core/logic/item_stage.dart';

import 'package:zae_labeler/src/shared/ui/widgets/stage_dot.dart';

import '../../../autolabel/autolabel.dart' show showAskAiPanel;
import '../../../label/label.dart';
import '../../../review/review.dart';
import '../../application/project_providers.dart';
import '../pages/configuration_page.dart';
import 'mode_icon.dart';
import '../../domain/project_search.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../activity/activity.dart';
import '../../../cloud/cloud.dart';
import '../../../auth/auth.dart';

import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

enum _TileAction { edit, collab, activity, askAi, files, export, download, drive, delete }

/// 프로젝트 카드. 카드를 누르면 라벨링을 이어서 시작합니다.
/// 아래 줄에 검수·통계와 더 보기 버튼이 있고, 더 보기는 길게 누르기·오른쪽 클릭으로도 열립니다
/// (좁은 화면은 아래 시트, 넓은 화면은 메뉴).
class ProjectTile extends ConsumerWidget {
  final Project project;

  /// 검색 중이면 맞은 곳(이름 외에 파일·클래스·작업자가 맞았으면 카드에 알려 줍니다).
  final ProjectMatch? match;

  /// 카드 폭(목록이 알려 줌). 좁으면 검수 버튼을 아이콘만으로 줄입니다.
  final double? width;

  const ProjectTile({super.key, required this.project, this.match, this.width});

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

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final meta = ref.read(sharedMetaProvider(project.id));
    final role = meta?.roleOf(ref.read(currentUidProvider));
    // 공동 작업 멤버는 지우기 대신 나가기(공동 작업 화면에서)
    if (meta != null && role != SharedRole.owner) return showCollabSheet(context, project);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        iconData: LucideIcons.trash2,
        tone: DialogTone.danger,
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
    final summary = ref.watch(projectProgressProvider(project.id)).value;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final shared = ref.watch(sharedMetaProvider(project.id));
    final myRole = shared?.roleOf(ref.watch(currentUidProvider));
    final setupPending = shared != null && ref.watch(collabSetupProvider.select((s) => s.contains(project.id)));
    final conflicts = shared == null ? 0 : ref.watch(openDisputesProvider(project.id)).length;
    final waiting = shared == null ? 0 : (ref.watch(projectSubmissionStatusProvider(project.id)).value?.waiting.length ?? 0);

    final hint = match == null ? null : _matchText(l, match!);
    final started = summary != null && summary.complete + summary.warning > 0;
    // 데이터가 없으면 라벨링 대신 데이터 추가(설정 화면)로 안내합니다.
    final noData = project.dataInfos.isEmpty;
    // 카드 폭이 좁으면 검수 버튼은 아이콘만(버튼 줄이 넘치지 않게)
    final roomy = (width ?? MediaQuery.sizeOf(context).width) >= 400;
    void primary() => noData ? _openEditPage(context) : _openLabelingPage(context, ref);

    return _HoverCard(
      accent: project.mode.accentFor(theme.brightness),
      onTap: primary,
      onMenu: (at) => _showActions(context, ref, at: at),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                        project.name.trim().isEmpty ? l.configPage_defaultName : project.name,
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
                            style: muted?.copyWith(color: project.mode.accentFor(theme.brightness), fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 2),
                          Text('${l.projectTile_dataCount(project.dataInfos.length)}, ${l.projectTile_classCount(project.classes.length)}', style: muted),
                          if (shared != null)
                            Tooltip(
                              message: shared.memberNames.join(', '),
                              child: Row(
                                key: const Key('project-shared-badge'),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(width: 2),
                                  const SizedBox(width: 6),
                                  Icon(LucideIcons.users, size: 14, color: theme.colorScheme.tertiary),
                                  const SizedBox(width: 3),
                                  Text(
                                    myRole == SharedRole.viewer
                                        ? '${l.collab_badge(shared.memberCount)}, ${l.collab_viewOnly}'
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
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (hint != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    key: const Key('project-match-hint'),
                    children: [
                      Icon(LucideIcons.search, size: 14, color: theme.colorScheme.primary),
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
                if (setupPending || conflicts > 0 || waiting > 0) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (setupPending)
                        ActionChip(
                          key: const Key('project-setup-chip'),
                          avatar: const Icon(LucideIcons.listChecks, size: 18),
                          label: Text(l.collabSetup_resume),
                          onPressed: () => showCollabSetupSheet(context, project.id),
                        ),
                      if (conflicts > 0)
                        ActionChip(
                          key: const Key('project-conflict-chip'),
                          avatar: Icon(LucideIcons.split, size: 18, color: theme.colorScheme.error),
                          label: Text(l.projectList_conflicts(conflicts)),
                          onPressed: () => _openLabelingPage(context, ref),
                        ),
                      if (waiting > 0)
                        Tooltip(
                          message: l.projectTile_submittedTip,
                          child: ActionChip(
                            key: const Key('project-submitted-chip'),
                            avatar: Icon(LucideIcons.sendHorizontal, size: 18, color: theme.colorScheme.primary),
                            label: Text(l.projectTile_submitted(waiting)),
                            onPressed: () => _openReviewPage(context, ref),
                          ),
                        ),
                    ],
                  ),
                ],
                if (_DataStrip.imagesOf(project).isNotEmpty) ...[const SizedBox(height: 12), _DataStrip(project: project)],
                const SizedBox(height: 14),
                _ClassPreview(classes: project.classes),
                const SizedBox(height: 18),
                // 진행 막대만(숫자는 아래 줄 "라벨 n / 전체"에 한 번만)
                if (!noData) _ProgressBar(summary: summary, review: project.review),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            noData
                                ? l.projectTile_noData
                                : summary == null
                                ? '…'
                                : [
                                    l.projectTile_progress(summary.complete, summary.total),
                                    if (summary.approved > 0) l.projectTile_approved(summary.approved),
                                    if (summary.changedSinceApproval > 0) l.projectTile_changed(summary.changedSinceApproval),
                                  ].join(', '),
                            key: noData
                                ? const Key('project-no-data')
                                : (summary != null && summary.total > 0 && !started ? const Key('project-not-started') : null),
                            style: muted,
                          ),
                          _LastActivity(projectId: project.id, style: muted),
                          if (shared != null && shared.roles.length > 1) ...[
                            const SizedBox(height: 6),
                            _MemberStack(names: [for (final uid in shared.roles.keys) shared.names[uid] ?? shared.emails[uid] ?? '?']),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // 검수·통계: 무엇인지 보이게 글자와 함께(좁은 카드는 아이콘)
                    if (!roomy)
                      IconButton(
                        key: const Key('project-review'),
                        tooltip: l.review_title,
                        icon: const Icon(LucideIcons.clipboardCheck),
                        onPressed: () => _openReviewPage(context, ref),
                      )
                    else
                      TextButton.icon(
                        key: const Key('project-review'),
                        style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 8)),
                        onPressed: () => _openReviewPage(context, ref),
                        icon: const Icon(LucideIcons.clipboardCheck, size: 18),
                        label: Text(l.review_reviewFilter),
                      ),
                    Builder(
                      builder: (b) => IconButton(
                        key: const Key('project-more'),
                        visualDensity: VisualDensity.compact,
                        tooltip: l.projectTile_more,
                        icon: const Icon(LucideIcons.ellipsis),
                        onPressed: () {
                          final box = b.findRenderObject() as RenderBox;
                          _showActions(context, ref, at: box.localToGlobal(box.size.bottomRight(Offset.zero)));
                        },
                      ),
                    ),
                    const SizedBox(width: 4),
                    // 아주 좁은 휴대폰은 라벨링 버튼을 아이콘만(카드를 눌러도 라벨링이 열림)
                    if (MediaQuery.sizeOf(context).width < 360)
                      (started ? IconButton.filled : IconButton.filledTonal)(
                        key: const Key('project-label-compact'),
                        tooltip: noData ? l.projectTile_addData : l.projectTile_label,
                        onPressed: primary,
                        icon: Icon(noData ? LucideIcons.imagePlus : LucideIcons.play),
                      )
                    else if (noData)
                      FilledButton.tonalIcon(
                        key: const Key('project-add-data'),
                        onPressed: primary,
                        icon: const Icon(LucideIcons.imagePlus, size: 18),
                        label: Text(l.projectTile_addData),
                      )
                    else
                      (started ? FilledButton.icon : FilledButton.tonalIcon)(
                        onPressed: primary,
                        icon: const Icon(LucideIcons.play, size: 18),
                        // 하던 중이면 "이어서"
                        label: Text(started && summary.incomplete > 0 ? l.projectTile_continue : l.projectTile_label),
                      ),
                  ],
                ),
              ],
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
    return parts.isEmpty ? null : parts.join(', ');
  }

  /// 더 보기: 좁은 화면은 아래 시트, 넓은 화면은 [at] 근처 메뉴.
  Future<void> _showActions(BuildContext context, WidgetRef ref, {Offset? at}) async {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final shared = ref.read(sharedMetaProvider(project.id));
    final leave = shared != null && shared.roleOf(ref.read(currentUidProvider)) != SharedRole.owner;
    final signedIn = ref.read(authProvider).isSignedIn;
    // 파일 묶음(내보내기·내려받기·Drive)은 한 줄로 접고, 고르면 펼칩니다.
    final files = <_ActionEntry>[
      _ActionEntry(_TileAction.export, LucideIcons.fileDown, l.export_title, subtitle: l.projectTile_exportHint),
      _ActionEntry(_TileAction.download, LucideIcons.rotateCcw, l.projectTile_download, subtitle: l.projectTile_downloadHint),
      // 공동 작업 프로젝트는 공동 작업 시작 준비에서 소유자 Drive로 주고받습니다.
      if (shared == null && ref.read(driveBackupAvailableProvider))
        _ActionEntry(_TileAction.drive, LucideIcons.hardDriveUpload, l.projectTile_drive, subtitle: l.projectTile_driveHint),
    ];
    // 묶음: 프로젝트 관리 / 지우기 (설명 줄은 꼭 필요한 것만)
    final groups = <List<_ActionEntry>>[
      [
        _ActionEntry(_TileAction.edit, LucideIcons.pencil, l.projectTile_edit),
        _ActionEntry(_TileAction.collab, signedIn ? LucideIcons.users : LucideIcons.lock, l.collab_menu, subtitle: signedIn ? null : l.collab_signInRequired),
        _ActionEntry(_TileAction.activity, LucideIcons.history, l.activity_title),
        _ActionEntry(_TileAction.askAi, LucideIcons.messagesSquare, l.askAi_title),
        _ActionEntry(_TileAction.files, LucideIcons.folderArchive, l.projectTile_files, children: files),
      ],
      [
        leave
            ? _ActionEntry(_TileAction.delete, LucideIcons.logOut, l.collab_leave, color: scheme.error)
            : _ActionEntry(_TileAction.delete, LucideIcons.trash2, l.projectTile_delete, color: scheme.error),
      ],
    ];

    final _TileAction? picked;
    if (MediaQuery.sizeOf(context).width < 600) {
      picked = await showModalBottomSheet<_TileAction>(
        context: context,
        showDragHandle: true,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (sheet) => _ActionSheet(project: project, groups: groups),
      );
    } else {
      final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
      final p = at ?? overlay.size.center(Offset.zero);
      final position = RelativeRect.fromRect(Rect.fromLTWH(p.dx, p.dy, 0, 0), Offset.zero & overlay.size);
      PopupMenuItem<_TileAction> item(_ActionEntry e) => PopupMenuItem(
        key: ValueKey('project-action-${e.action.name}'),
        value: e.action,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(e.icon, color: e.color),
          title: Text(e.label, style: e.color == null ? null : TextStyle(color: e.color)),
          subtitle: e.subtitle == null ? null : Text(e.subtitle!),
          trailing: e.children.isEmpty ? null : const Icon(LucideIcons.chevronRight),
        ),
      );
      var choice = await showMenu<_TileAction>(
        context: context,
        position: position,
        items: [
          for (final (i, g) in groups.indexed) ...[if (i > 0) const PopupMenuDivider(), for (final e in g) item(e)],
        ],
      );
      // 묶음을 고르면 그 자리에 하위 메뉴를 엽니다.
      if (choice == _TileAction.files && context.mounted) {
        choice = await showMenu<_TileAction>(context: context, position: position, items: [for (final e in files) item(e)]);
      }
      picked = choice;
    }
    if (picked == null || !context.mounted) return;
    switch (picked) {
      case _TileAction.files:
        break; // 하위 메뉴에서 고름
      case _TileAction.edit:
        _openEditPage(context);
      case _TileAction.collab:
        await showCollabSheet(context, project);
      case _TileAction.activity:
        openActivityPage(context, project.id);
      case _TileAction.askAi:
        await showAskAiPanel(context, project);
      case _TileAction.export:
        await showExportDialog(context, project);
      case _TileAction.download:
        await _download(context, ref);
      case _TileAction.drive:
        await showDriveBackupSheet(context, project);
      case _TileAction.delete:
        await _confirmDelete(context, ref);
    }
  }
}

class _ActionEntry {
  final _TileAction action;
  final IconData icon;
  final String label;
  final String? subtitle;
  final Color? color;

  /// 비어 있지 않으면 고를 때 펼치는 하위 항목(오른쪽에 > 표시).
  final List<_ActionEntry> children;
  const _ActionEntry(this.action, this.icon, this.label, {this.subtitle, this.color, this.children = const []});
}

/// 좁은 화면 더 보기 시트: 프로젝트 이름 머리말 + 묶음별 항목.
/// 하위 항목이 있는 줄은 누르면 그 자리에서 펼칩니다.
class _ActionSheet extends StatefulWidget {
  final Project project;
  final List<List<_ActionEntry>> groups;
  const _ActionSheet({required this.project, required this.groups});

  @override
  State<_ActionSheet> createState() => _ActionSheetState();
}

class _ActionSheetState extends State<_ActionSheet> {
  _TileAction? _open;

  Widget _tile(_ActionEntry e, {double indent = 0}) {
    final hasChildren = e.children.isNotEmpty;
    final open = _open == e.action;
    return ListTile(
      key: ValueKey('project-action-${e.action.name}'),
      contentPadding: EdgeInsets.only(left: 20 + indent, right: 20),
      leading: Icon(e.icon, color: e.color),
      title: Text(e.label, style: e.color == null ? null : TextStyle(color: e.color)),
      subtitle: e.subtitle == null ? null : Text(e.subtitle!),
      trailing: hasChildren
          ? AnimatedRotation(turns: open ? 0.25 : 0, duration: const Duration(milliseconds: 150), child: const Icon(LucideIcons.chevronRight))
          : null,
      onTap: hasChildren ? () => setState(() => _open = open ? null : e.action) : () => Navigator.pop(context, e.action),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Row(
              children: [
                ModeIconBox(mode: widget.project.mode),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.project.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          for (final (i, g) in widget.groups.indexed) ...[
            if (i > 0) const Divider(indent: 20, endIndent: 20),
            for (final e in g) ...[
              _tile(e),
              if (_open == e.action)
                for (final c in e.children) _tile(c, indent: 24),
            ],
          ],
        ],
      ),
    );
  }
}

/// 마우스를 올리면 테두리가 짙어지고 살짝 떠오르는 카드.
class _HoverCard extends StatefulWidget {
  final VoidCallback onTap;

  /// 카드 위쪽 가는 띠 색(라벨링 종류)
  final Color accent;

  /// 길게 누르기·오른쪽 클릭(누른 위치)
  final ValueChanged<Offset> onMenu;
  final Widget child;
  const _HoverCard({required this.accent, required this.onTap, required this.onMenu, required this.child});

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
        transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
        clipBehavior: Clip.antiAlias,
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, 0.012, 0.012],
            colors: [widget.accent, widget.accent, widget.accent.withValues(alpha: 0)],
          ),
        ),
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
          child: GestureDetector(
            onSecondaryTapUp: (d) => widget.onMenu(d.globalPosition),
            child: InkWell(
              borderRadius: radius,
              onTap: widget.onTap,
              onLongPress: () {
                final box = context.findRenderObject() as RenderBox;
                widget.onMenu(box.localToGlobal(box.size.center(Offset.zero)));
              },
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// 공동 작업 멤버를 겹친 작은 동그라미로(최대 4명 + 나머지 수).
class _MemberStack extends StatelessWidget {
  final List<String> names;
  const _MemberStack({required this.names});

  static const _max = 4;
  static const _size = 22.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shown = names.take(_max).toList();
    final extra = names.length - shown.length;
    final count = shown.length + (extra > 0 ? 1 : 0);
    Widget dot(String text, Color bg, Color fg) => Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: theme.brightness == Brightness.light ? scheme.surfaceContainerLowest : scheme.surfaceContainer, width: 2),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(fontSize: 9.5, fontWeight: FontWeight.w600, color: fg),
      ),
    );
    String initial(String n) => n.trim().isEmpty ? '?' : n.trim().characters.first.toUpperCase();
    return Tooltip(
      message: names.join(', '),
      child: Semantics(
        label: context.l10n.projectTile_members(names.length),
        child: SizedBox(
          key: const Key('project-members'),
          height: _size,
          width: _size + (count - 1) * (_size - 6),
          child: Stack(
            children: [
              for (var i = 0; i < shown.length; i++)
                Positioned(left: i * (_size - 6), child: dot(initial(shown[i]), scheme.secondaryContainer, scheme.onSecondaryContainer)),
              if (extra > 0) Positioned(left: shown.length * (_size - 6), child: dot('+$extra', scheme.surfaceContainerHighest, scheme.onSurfaceVariant)),
            ],
          ),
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

/// 단계 순서대로 나눈 진행 막대: 승인됨(초록), 라벨 있음(남색 회색), AI 초벌(보라), 수정 필요(빨강), 빈칸(회색).
/// 라벨링 화면, 필름 띠, 검수 화면의 점과 같은 색입니다. 누르고 있거나 올리면 단계별 개수가 보입니다.
class _ProgressBar extends StatelessWidget {
  final LabelingSummary? summary;
  final ProjectReview review;
  const _ProgressBar({required this.summary, required this.review});

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final colors = StatusColors.of(context);
    if (s == null || s.total == 0) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(height: 8, child: ColoredBox(color: colors.incomplete)),
      );
    }
    final counts = stageCounts(s, review);
    final l = context.l10n;
    final parts = [
      for (final st in const [ItemStage.approved, ItemStage.labeled, ItemStage.aiDraft, ItemStage.needsFix, ItemStage.empty])
        if ((counts[st] ?? 0) > 0) (st, counts[st]!),
    ];
    final text = [for (final (st, n) in parts) '${stageName(l, st)} $n'].join(', ');
    return Tooltip(
      message: text,
      child: Semantics(
        label: text,
        child: ClipRRect(
          key: s.approved > 0 ? const Key('project-approved-bar') : const Key('project-stage-bar'),
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 8,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (st, n) in parts)
                  Expanded(
                    key: ValueKey('project-bar-${st.name}'),
                    flex: n,
                    child: ColoredBox(color: stageColor(context, st)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 요약과 검수 기록으로 단계별 개수를 셉니다. 경고와 "승인 뒤 바뀜"은 라벨 있음에 들어갑니다.
@visibleForTesting
Map<ItemStage, int> stageCounts(LabelingSummary s, ProjectReview review) {
  var needsFix = 0, ai = 0;
  for (final m in review.marks.values) {
    if (m.status == ReviewStatus.needsFix) needsFix++;
    if (m.status == ReviewStatus.aiSuggested && !m.edited) ai++;
  }
  final labeled = s.complete + s.warning;
  needsFix = needsFix.clamp(0, labeled);
  ai = ai.clamp(0, labeled - needsFix);
  final approved = s.approved.clamp(0, labeled - needsFix - ai);
  return {
    ItemStage.approved: approved,
    ItemStage.labeled: labeled - needsFix - ai - approved,
    ItemStage.aiDraft: ai,
    ItemStage.needsFix: needsFix,
    ItemStage.empty: (s.total - labeled).clamp(0, s.total),
  };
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

/// 프로젝트 데이터 앞쪽 몇 장을 작은 썸네일 줄로(여러 프로젝트를 한눈에 구분).
class _DataStrip extends StatelessWidget {
  final Project project;
  const _DataStrip({required this.project});

  static const _max = 6;
  static const _size = 36.0;

  static List<DataInfo> imagesOf(Project p) => [
    for (final d in p.dataInfos.take(40))
      if (isImageData(d)) d,
  ];

  @override
  Widget build(BuildContext context) {
    final images = imagesOf(project);
    final rest = project.dataInfos.length - (images.length.clamp(0, _max));
    final shown = images.take(rest > 0 ? _max - 1 : _max).toList();
    final more = project.dataInfos.length - shown.length;
    final scheme = Theme.of(context).colorScheme;
    return Row(
      key: const Key('project-data-strip'),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final d in shown)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: LabelThumbnail(info: d, size: _size, cover: true, borderRadius: BorderRadius.circular(6)),
          ),
        if (more > 0)
          Container(
            width: _size,
            height: _size,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(6)),
            child: Text('+$more', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
          ),
      ],
    );
  }
}

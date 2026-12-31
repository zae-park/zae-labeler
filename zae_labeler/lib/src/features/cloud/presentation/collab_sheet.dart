// lib/src/features/cloud/presentation/collab_sheet.dart
//
// 공동 작업 화면(프로젝트 카드 ⋯ → 공동 작업).
// - 공동 작업이 아니면: 설명 + 시작
// - 공동 작업이면: 멤버(권한·라벨 수), 초대 링크(소유자), 끝내기/나가기
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../auth/auth.dart';
import '../../project/project.dart';
import '../application/cloud_sync_provider.dart';
import '../application/collab_providers.dart';
import '../application/app_features.dart';
import 'collab_setup_sheet.dart';
import '../domain/shared_project.dart';

import 'package:zae_labeler/src/shared/ui/guide/guide_dialog.dart' show GuideButton;

import 'collab_guide.dart' show showCollabGuide;

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';

String roleLabel(AppLocalizations l, SharedRole r) => switch (r) {
  SharedRole.owner => l.collab_roleOwner,
  SharedRole.reviewer => l.collab_roleReviewer,
  SharedRole.editor => l.collab_roleEditor,
  SharedRole.viewer => l.collab_roleViewer,
};

Future<void> showCollabSheet(BuildContext context, Project project) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  constraints: const BoxConstraints(maxWidth: 600),
  builder: (_) => CollabSheet(project: project),
);

class CollabSheet extends ConsumerStatefulWidget {
  final Project project;
  const CollabSheet({super.key, required this.project});

  @override
  ConsumerState<CollabSheet> createState() => _CollabSheetState();
}

class _CollabSheetState extends ConsumerState<CollabSheet> {
  bool _busy = false;
  SharedRole _inviteRole = SharedRole.editor;
  String? _link;

  Project get project => widget.project;

  /// 이중 라벨링 비율(목록의 최신 프로젝트 기준)
  int get _doubleCheck =>
      ref.watch(projectListProvider.select((v) => v.value?.where((p) => p.id == project.id).firstOrNull?.doubleCheck)) ?? project.doubleCheck;

  /// 목록의 최신 프로젝트(설정을 바꾸면 바로 반영)
  Project get _latest => ref.watch(projectListProvider.select((v) => v.value?.where((p) => p.id == project.id).firstOrNull)) ?? project;
  CollabController get _collab => ref.read(collabControllerProvider);

  Future<void> _guard(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
    } catch (e) {
      if (mounted) GlobalAlertManager.show(context, context.l10n.collab_failed('$e'), type: AlertType.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AppDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.l10n.common_cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _start() => _guard(() async {
    await _collab.share(project);
    if (mounted) GlobalAlertManager.show(context, context.l10n.collab_started, type: AlertType.success);
  });

  Future<void> _createLink() => _guard(() async {
    final link = await _collab.createInviteLink(project.id, project.name, _inviteRole);
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    setState(() => _link = link);
    GlobalAlertManager.show(context, context.l10n.collab_linkCopied, type: AlertType.success);
  });

  Future<void> _revoke() => _guard(() async {
    await _collab.revokeInvites(project.id);
    if (!mounted) return;
    setState(() => _link = null);
    GlobalAlertManager.show(context, context.l10n.collab_linksRevoked, type: AlertType.info);
  });

  Future<void> _end() async {
    final l = context.l10n;
    if (!await _confirm(l.collab_end, l.collab_endConfirm, l.collab_end)) return;
    await _guard(() => _collab.endSharing(project.id));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _leave() async {
    final l = context.l10n;
    if (!await _confirm(l.collab_leave, l.collab_leaveConfirm(project.name), l.collab_leave)) return;
    await _guard(() => ref.read(projectListProvider.notifier).remove(project.id));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _memberAction(SharedMember m, String action) async {
    final l = context.l10n;
    if (action == 'remove') {
      if (!await _confirm(l.collab_remove, l.collab_removeConfirm(m.name.isEmpty ? '?' : m.name), l.collab_remove)) return;
      await _guard(() => _collab.removeMember(project.id, m.uid));
      await _unassign(m.uid);
    } else {
      final role = SharedRole.parse(action);
      if (role != null) await _guard(() => _collab.setRole(project.id, m.uid, role));
      if (role == SharedRole.viewer) await _unassign(m.uid);
    }
  }

  /// 라벨링할 수 없게 된 멤버를 배정에서 뺍니다.
  Future<void> _unassign(String uid) async {
    final p = ref.read(projectListProvider).value?.where((p) => p.id == project.id).firstOrNull;
    if (p == null || !p.assignees.contains(uid)) return;
    await ref.read(projectListProvider.notifier).upsert(p.copyWith(assignees: [...p.assignees]..remove(uid)));
    try {
      await ref.read(cloudSyncProvider.notifier).syncProject(project.id);
    } catch (_) {
      // 다음 동기화 때 올라갑니다.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final signedIn = ref.watch(authProvider.select((a) => a.isSignedIn));
    final meta = ref.watch(sharedMetaProvider(project.id));
    final uid = ref.watch(currentUidProvider);

    final Widget body;
    if (!signedIn) {
      body = _Intro(
        children: [
          Text(l.collab_needSignIn, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          FilledButton.icon(icon: const Icon(Icons.login_rounded), label: Text(l.collab_signIn), onPressed: () => showSignInDialog(context, ref)),
        ],
      );
    } else if (meta == null) {
      body = _Intro(
        children: [
          _Point(icon: Icons.groups_rounded, text: l.collab_introTogether),
          _Point(icon: Icons.merge_rounded, text: l.collab_introMerge),
          _Point(icon: Icons.folder_shared_outlined, text: ref.watch(collabDataEnabledProvider) ? l.collab_introData : l.collab_introDataSoon),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('collab-start'),
            icon: _busy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.group_add_rounded),
            label: Text(l.collab_start),
            onPressed: _busy ? null : _start,
          ),
        ],
      );
    } else {
      final myRole = meta.roleOf(uid);
      final owner = myRole == SharedRole.owner;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.collab_members(meta.memberCount), style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          for (final m in meta.members)
            ListTile(
              key: ValueKey('collab-member-${m.uid}'),
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(child: Text(m.name.isEmpty ? '?' : m.name.characters.first.toUpperCase())),
              title: Text(m.uid == uid ? l.collab_me(m.name) : (m.name.isEmpty ? '?' : m.name), overflow: TextOverflow.ellipsis),
              subtitle: Text(
                [
                  roleLabel(l, m.role),
                  l.collab_labelCount(m.labels),
                  if (_latest.assignees.contains(m.uid) && _latest.mode != LabelingMode.crossClassification)
                    l.collab_assignedCount(assignedCount(_latest, m.uid)),
                ].join(' · '),
              ),
              trailing: owner && m.role != SharedRole.owner
                  ? PopupMenuButton<String>(
                      key: ValueKey('collab-member-menu-${m.uid}'),
                      tooltip: l.common_more,
                      icon: const Icon(Icons.more_horiz_rounded),
                      onSelected: (a) => _memberAction(m, a),
                      itemBuilder: (_) => [
                        CheckedPopupMenuItem(value: 'reviewer', checked: m.role == SharedRole.reviewer, child: Text(l.collab_roleReviewer)),
                        CheckedPopupMenuItem(value: 'editor', checked: m.role == SharedRole.editor, child: Text(l.collab_roleEditor)),
                        CheckedPopupMenuItem(value: 'viewer', checked: m.role == SharedRole.viewer, child: Text(l.collab_roleViewer)),
                        const PopupMenuDivider(),
                        PopupMenuItem(
                          value: 'remove',
                          child: Text(l.collab_remove, style: TextStyle(color: theme.colorScheme.error)),
                        ),
                      ],
                    )
                  : null,
            ),
          if (owner) ...[
            const Divider(height: 24),
            Text(l.collab_invite, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(l.collab_inviteHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SegmentedButton<SharedRole>(
                  segments: [
                    ButtonSegment(value: SharedRole.reviewer, label: Text(l.collab_roleReviewer), icon: const Icon(Icons.gavel_rounded)),
                    ButtonSegment(value: SharedRole.editor, label: Text(l.collab_roleEditor), icon: const Icon(Icons.edit_rounded)),
                    ButtonSegment(value: SharedRole.viewer, label: Text(l.collab_roleViewer), icon: const Icon(Icons.visibility_outlined)),
                  ],
                  selected: {_inviteRole},
                  onSelectionChanged: (s) => setState(() => _inviteRole = s.first),
                ),
                FilledButton.icon(
                  key: const Key('collab-create-link'),
                  icon: const Icon(Icons.link_rounded),
                  label: Text(l.collab_createLink),
                  onPressed: _busy ? null : _createLink,
                ),
              ],
            ),
            if (_link != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
                child: Row(
                  children: [
                    Expanded(
                      child: SelectableText(_link!, key: const Key('collab-link'), maxLines: 2, style: theme.textTheme.bodySmall),
                    ),
                    IconButton(
                      tooltip: l.collab_copy,
                      icon: const Icon(Icons.copy_rounded),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: _link!));
                        if (context.mounted) GlobalAlertManager.show(context, l.collab_linkCopied, type: AlertType.success);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(l.collab_linkValid, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: _busy ? null : _revoke, child: Text(l.collab_revokeLinks)),
            ),
          ],
          if (myRole == SharedRole.viewer) ...[const SizedBox(height: 8), _Point(icon: Icons.visibility_outlined, text: l.collab_viewerNote)],
          if (myRole == SharedRole.reviewer) ...[const SizedBox(height: 8), _Point(icon: Icons.gavel_rounded, text: l.collab_reviewerNote)],
          if (owner) ...[const SizedBox(height: 8), _Point(icon: Icons.call_split_rounded, text: l.collab_disputeNote)],
          if (owner)
            _DoubleCheckSetting(projectId: project.id)
          else if (_doubleCheck > 0) ...[
            const SizedBox(height: 8),
            _Point(icon: Icons.visibility_off_outlined, text: l.collab_doubleCheckOn(_doubleCheck)),
          ],
          if (owner)
            _AssignSetting(
              projectId: project.id,
              members: [
                for (final m in meta.members)
                  if (m.role.canEdit) m,
              ],
            )
          else if (_latest.assignees.contains(uid)) ...[
            const SizedBox(height: 8),
            _Point(icon: Icons.assignment_ind_outlined, text: l.collab_assignOn),
          ],
          const Divider(height: 24),
          _Point(icon: Icons.folder_shared_outlined, text: ref.watch(collabDataEnabledProvider) ? l.collab_introData : l.collab_introDataSoon),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const Key('collab-setup-open'),
              icon: const Icon(Icons.cloud_sync_outlined),
              label: Text(l.collabSetup_open),
              onPressed: () {
                final nav = Navigator.of(context);
                final root = nav.context;
                nav.pop();
                showCollabSetupSheet(root, project.id);
              },
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: Key(owner ? 'collab-end' : 'collab-leave'),
              style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
              icon: Icon(owner ? Icons.group_off_outlined : Icons.logout_rounded),
              label: Text(owner ? l.collab_end : l.collab_leave),
              onPressed: _busy ? null : (owner ? _end : _leave),
            ),
          ),
        ],
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(l.collab_title, style: theme.textTheme.titleLarge)),
                GuideButton(onPressed: () => showCollabGuide(context)),
              ],
            ),
            const SizedBox(height: 2),
            Text(project.name, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 16),
            body,
          ],
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  final List<Widget> children;
  const _Intro({required this.children});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
}

class _Point extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Point({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

/// 초대 링크·코드로 참여. [code]가 없으면 붙여넣는 칸부터 보여 줍니다.
Future<void> showJoinDialog(BuildContext context, WidgetRef ref, {String? code}) async {
  final l = context.l10n;
  if (!ref.read(authProvider).isSignedIn) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AppDialog(
        iconData: Icons.group_add_outlined,
        tone: DialogTone.primary,
        title: Text(l.collab_joinTitle),
        content: Text(l.collab_joinNeedSignIn),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.common_cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.collab_signIn)),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      if (code != null) ref.read(pendingInviteProvider.notifier).set(code);
      await showSignInDialog(context, ref);
    }
    return;
  }

  var raw = code;
  if (raw == null) {
    final controller = TextEditingController();
    raw = await showDialog<String>(
      context: context,
      builder: (c) => AppDialog(
        iconData: Icons.group_add_outlined,
        tone: DialogTone.primary,
        title: Text(l.collab_joinTitle),
        content: TextField(
          key: const Key('collab-join-input'),
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: l.collab_joinField, hintText: 'https://…/?join=…'),
          onSubmitted: (v) => Navigator.pop(c, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(l.common_cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, controller.text), child: Text(l.navigation_next)),
        ],
      ),
    );
    if (raw == null) return;
  }
  final parsed = parseInviteCode(raw);
  if (!context.mounted) return;
  if (parsed == null) {
    GlobalAlertManager.show(context, l.collab_inviteInvalid, type: AlertType.error);
    return;
  }

  final collab = ref.read(collabControllerProvider);
  InviteInfo? invite;
  try {
    invite = await collab.lookupInvite(parsed);
  } catch (_) {
    invite = null;
  }
  if (!context.mounted) return;
  if (invite == null || invite.expired()) {
    GlobalAlertManager.show(context, invite == null ? l.collab_inviteInvalid : l.collab_inviteExpired, type: AlertType.error);
    return;
  }
  if (ref.read(sharedRegistryProvider).containsKey(invite.projectId)) {
    GlobalAlertManager.show(context, l.collab_alreadyMember, type: AlertType.info);
    return;
  }

  final info = invite;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AppDialog(
      icon: const Icon(Icons.group_add_rounded),
      title: Text(info.projectName.isEmpty ? l.collab_joinTitle : info.projectName),
      content: Text(l.collab_joinBody(info.createdByName.isEmpty ? '?' : info.createdByName, roleLabel(l, info.role))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.common_cancel)),
        FilledButton(key: const Key('collab-join'), onPressed: () => Navigator.pop(c, true), child: Text(l.collab_join)),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  try {
    final meta = await collab.join(info);
    if (!context.mounted) return;
    if (meta == null) {
      GlobalAlertManager.show(context, l.collab_inviteInvalid, type: AlertType.error);
    } else {
      GlobalAlertManager.show(context, l.collab_joined(info.projectName), type: AlertType.success);
      await showCollabSetupSheet(context, meta.id);
    }
  } catch (e) {
    if (context.mounted) GlobalAlertManager.show(context, l.collab_failed('$e'), type: AlertType.error);
  }
}

/// 소유자: 블라인드 이중 라벨링 비율. 프로젝트 정보로 저장돼 모든 멤버에게 퍼집니다.
class _DoubleCheckSetting extends ConsumerWidget {
  final String projectId;
  const _DoubleCheckSetting({required this.projectId});

  static const choices = [0, 10, 20, 50, 100];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final p = ref.watch(projectListProvider.select((v) => v.value?.where((p) => p.id == projectId).firstOrNull));
    if (p == null) return const SizedBox.shrink();
    final value = choices.contains(p.doubleCheck) ? p.doubleCheck : choices.lastWhere((c) => c <= p.doubleCheck, orElse: () => 0);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.collab_doubleCheck, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(l.collab_doubleCheckHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final c in choices)
                ChoiceChip(
                  key: ValueKey('collab-double-check-$c'),
                  label: Text(c == 0 ? l.collab_doubleCheckOff : '$c%'),
                  selected: value == c,
                  onSelected: (_) async {
                    if (c == p.doubleCheck) return;
                    await ref.read(projectListProvider.notifier).upsert(p.copyWith(doubleCheck: c));
                    try {
                      await ref.read(cloudSyncProvider.notifier).syncProject(projectId);
                    } catch (_) {
                      // 동기화를 쓸 수 없는 환경(테스트 등): 다음 동기화 때 올라갑니다.
                    }
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// [uid]가 맡은 항목 수(교차 분류는 쌍 단위라 세지 않습니다)
int assignedCount(Project p, String uid) => p.dataInfos.where((d) => p.isAssignedTo(d.id, uid)).length;

/// 소유자용: 항목을 나눠 맡을 멤버를 고릅니다. 아무도 고르지 않으면 배정하지 않습니다.
class _AssignSetting extends ConsumerWidget {
  final String projectId;
  final List<SharedMember> members;
  const _AssignSetting({required this.projectId, required this.members});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final p = ref.watch(projectListProvider.select((v) => v.value?.where((p) => p.id == projectId).firstOrNull));
    if (p == null || members.isEmpty) return const SizedBox.shrink();
    final chosen = p.assignees.toSet();

    Future<void> save(List<String> next) async {
      await ref.read(projectListProvider.notifier).upsert(p.copyWith(assignees: next));
      try {
        await ref.read(cloudSyncProvider.notifier).syncProject(projectId);
      } catch (_) {
        // 동기화를 쓸 수 없는 환경(테스트 등): 다음 동기화 때 올라갑니다.
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.collab_assign, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(l.collab_assignHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final m in members)
                FilterChip(
                  key: ValueKey('collab-assign-${m.uid}'),
                  label: Text(m.name.isEmpty ? '?' : m.name),
                  selected: chosen.contains(m.uid),
                  // 멤버 목록 순서를 유지해 기기마다 같은 배정이 나오게 합니다.
                  onSelected: (on) => save([
                    for (final x in members)
                      if (x.uid == m.uid ? on : chosen.contains(x.uid)) x.uid,
                  ]),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

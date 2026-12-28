// lib/src/features/auth/presentation/account_actions.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../cloud/cloud.dart';
import '../../admin/admin.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../core/di/providers.dart';
import '../application/auth_provider.dart';
import '../application/session_policy.dart';

/// 로그인 방법을 고르는 대화상자. 로그인되면 true.
Future<bool> showSignInDialog(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      Future<void> run(Future<void> Function() signIn) async {
        await signIn();
        if (dialogContext.mounted) Navigator.pop(dialogContext, ref.read(authProvider).isSignedIn);
      }

      return AlertDialog(
        title: Text(l.account_signIn),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.account_syncInfo),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
                label: Text(l.account_google),
                onPressed: () => run(ref.read(authProvider.notifier).signInWithGoogle),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.code_rounded),
                label: Text(l.account_github),
                onPressed: () => run(ref.read(authProvider.notifier).signInWithGitHub),
              ),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(l.common_cancel))],
      );
    },
  );
  return result ?? false;
}

/// 로그아웃 확인 후 로그아웃합니다. "이 기기의 프로젝트 지우기"를 고르면 먼저 올리고 지웁니다.
/// 로그아웃하면 시작 화면으로 돌아갑니다.
Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final session = ref.read(sessionControllerProvider);
  final canClear = session.canClearOnSignOut;
  var clear = canClear && ref.read(userPreferenceServiceProvider).clearOnSignOut;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.account_signOutConfirm),
            const SizedBox(height: 12),
            CheckboxListTile(
              key: const ValueKey('sign-out-clear'),
              contentPadding: EdgeInsets.zero,
              value: clear,
              onChanged: canClear ? (v) => setState(() => clear = v ?? false) : null,
              title: Text(l.session_clearOnSignOut),
              subtitle: Text(canClear ? l.session_clearHint : l.session_clearNeedsSync),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.common_cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.account_signOut)),
        ],
      ),
    ),
  );
  if (ok != true) return;
  final result = await session.signOut(clearLocal: clear);
  if (!context.mounted) return;
  switch (result) {
    case SignOutResult.syncFailed:
      GlobalAlertManager.show(context, l.session_signOutSyncFailed, type: AlertType.error);
      return;
    case SignOutResult.signedOutAndCleared:
      GlobalAlertManager.show(context, l.session_cleared, type: AlertType.success);
    case SignOutResult.signedOut:
      break;
  }
  if (context.mounted) Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
}

/// 로그인한 채로 이 기기를 비웁니다(먼저 모두 올리고, 클라우드에서 다시 받음). 확인을 받습니다.
Future<void> confirmClearDevice(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(l.clearDevice_title),
      content: Text(l.clearDevice_confirm),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.common_cancel)),
        FilledButton(key: const Key('clear-device-ok'), onPressed: () => Navigator.pop(c, true), child: Text(l.clearDevice_action)),
      ],
    ),
  );
  if (ok != true) return;
  final done = await ref.read(sessionControllerProvider).clearDevice();
  if (!context.mounted) return;
  GlobalAlertManager.show(context, done ? l.clearDevice_done : l.clearDevice_failed, type: done ? AlertType.success : AlertType.error);
}

/// 계정 아바타: 로그인했으면 이름 첫 글자, 아니면 사람 아이콘.
class AccountAvatar extends StatelessWidget {
  final AuthState auth;
  final double radius;
  const AccountAvatar({super.key, required this.auth, this.radius = 16});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = auth.userName.isNotEmpty ? auth.userName : auth.userEmail;
    return CircleAvatar(
      radius: radius,
      backgroundColor: auth.isSignedIn ? scheme.primaryContainer : scheme.surfaceContainerHighest,
      foregroundColor: auth.isSignedIn ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
      child: auth.isSignedIn && name.isNotEmpty
          ? Text(
              name.characters.first.toUpperCase(),
              style: TextStyle(fontSize: radius * 0.9, fontWeight: FontWeight.w600),
            )
          : Icon(Icons.person_outline, size: radius * 1.2),
    );
  }
}

enum _AccountAction { myPage, signOut, requests, feedback, settings, help }

/// 앱바 오른쪽 계정 메뉴: 로그인 상태, 로그인/로그아웃, 설정, 도움말.
class AccountMenuButton extends ConsumerWidget {
  final VoidCallback onOpenSettings;
  final VoidCallback onShowHelp;

  /// 마이페이지 열기(없으면 메뉴에 넣지 않음)
  final VoidCallback? onOpenMyPage;

  /// 좁은 화면: 로그인 버튼을 아이콘만으로 줄입니다.
  final bool compact;

  /// 사이드 메뉴([AppSideRail])가 있는 넓은 화면: 마이페이지·설정·가이드·의견·운영자는 사이드 메뉴에 있으므로 빼고,
  /// 계정 정보와 로그아웃만 둡니다.
  final bool railMode;

  const AccountMenuButton({super.key, required this.onOpenSettings, required this.onShowHelp, this.onOpenMyPage, this.compact = false, this.railMode = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final auth = ref.watch(authProvider);
    final theme = Theme.of(context);
    final isAdmin = ref.watch(isAdminProvider);
    final requestCount = railMode ? 0 : _adminCount(ref, isAdmin);
    final menu = PopupMenuButton<_AccountAction>(
      tooltip: l.account_menu,
      icon: Badge(
        isLabelVisible: requestCount > 0,
        label: Text('$requestCount'),
        child: AccountAvatar(auth: auth),
      ),
      onSelected: (action) async {
        switch (action) {
          case _AccountAction.myPage:
            onOpenMyPage?.call();
          case _AccountAction.signOut:
            await confirmSignOut(context, ref);
          case _AccountAction.requests:
            await openAdminPage(context);
          case _AccountAction.feedback:
            await showFeedbackDialog(context);
          case _AccountAction.settings:
            onOpenSettings();
          case _AccountAction.help:
            onShowHelp();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<_AccountAction>(
          enabled: false,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: AccountAvatar(auth: auth, radius: 18),
            title: Text(auth.isSignedIn ? (auth.userName.isNotEmpty ? auth.userName : auth.userEmail) : l.account_signedOut, style: theme.textTheme.titleSmall),
            subtitle: Text(auth.isSignedIn ? auth.userEmail : l.account_localOnly, style: theme.textTheme.bodySmall),
          ),
        ),
        const PopupMenuDivider(),
        if (onOpenMyPage != null && !railMode)
          PopupMenuItem(
            key: const Key('account-my-page'),
            value: _AccountAction.myPage,
            child: ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.person_outline_rounded), title: Text(l.myPage_title)),
          ),
        // 로그인 전에는 앱바의 로그인 버튼을 씁니다.
        if (auth.isSignedIn)
          PopupMenuItem(
            value: _AccountAction.signOut,
            child: ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.logout_rounded), title: Text(l.account_signOut)),
          ),
        // 운영자: 운영자 화면(기능 요청·현황·바로 가기)
        if (isAdmin && !railMode)
          PopupMenuItem(
            key: const Key('account-admin'),
            value: _AccountAction.requests,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Badge(isLabelVisible: requestCount > 0, label: Text('$requestCount'), child: const Icon(Icons.admin_panel_settings_outlined)),
              title: Text(l.admin_menu),
            ),
          ),
        if (!railMode) ...[
          PopupMenuItem(
            value: _AccountAction.settings,
            child: ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.settings_outlined), title: Text(l.settings_title)),
          ),
          PopupMenuItem(
            value: _AccountAction.help,
            child: ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.help_outline), title: Text(l.settings_help)),
          ),
          PopupMenuItem(
            key: const Key('account-feedback'),
            value: _AccountAction.feedback,
            child: ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.rate_review_outlined), title: Text(l.feedback_menu)),
          ),
        ],
      ],
    );
    if (auth.isSignedIn) return menu;
    // 로그인 전: 메뉴 안에 숨기지 않고 바로 누를 수 있는 로그인 버튼
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (compact)
          IconButton.filledTonal(
            key: const Key('appbar-sign-in'),
            tooltip: l.account_signIn,
            icon: const Icon(Icons.login_rounded, size: 20),
            onPressed: () => showSignInDialog(context, ref),
          )
        else
          FilledButton.tonalIcon(
            key: const Key('appbar-sign-in'),
            icon: const Icon(Icons.login_rounded, size: 18),
            label: Text(l.account_signIn),
            onPressed: () => showSignInDialog(context, ref),
          ),
        // 사이드 메뉴가 있으면 로그인 전 계정 메뉴에는 남는 항목이 없음
        if (!railMode) ...[const SizedBox(width: 4), menu],
      ],
    );
  }
}

/// 운영자에게 보여 줄 처리할 일 수(기능 요청 + 새 의견).
int _adminCount(WidgetRef ref, bool isAdmin) =>
    isAdmin ? (ref.watch(featureRequestsProvider).value?.length ?? 0) + (ref.watch(feedbackListProvider).value?.where((e) => e.isNew).length ?? 0) : 0;

/// 넓은 화면 왼쪽 사이드 메뉴.
/// 위: 주요 화면(프로젝트·마이페이지). 아래: 도움·설정(가이드·의견·설정·운영자)을 작게.
/// 지금 화면은 프로젝트 목록뿐이라 프로젝트가 늘 골라져 있고, 나머지는 눌러서 엽니다.
class AppSideRail extends ConsumerWidget {
  final VoidCallback onOpenMyPage;
  final VoidCallback onShowHelp;
  final VoidCallback onOpenSettings;
  const AppSideRail({super.key, required this.onOpenMyPage, required this.onShowHelp, required this.onOpenSettings});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final isAdmin = ref.watch(isAdminProvider);
    final count = _adminCount(ref, isAdmin);
    final main = <(Key, IconData, IconData, String, VoidCallback?)>[
      (const Key('rail-projects'), Icons.folder_copy_outlined, Icons.folder_copy_rounded, l.projectList_title, null),
      (const Key('rail-my-page'), Icons.person_outline_rounded, Icons.person_rounded, l.myPage_title, onOpenMyPage),
    ];
    return Semantics(
      label: l.nav_label,
      container: true,
      child: NavigationRail(
        selectedIndex: 0,
        labelType: NavigationRailLabelType.all,
        groupAlignment: -1,
        minWidth: 76,
        onDestinationSelected: (i) => main[i].$5?.call(),
        destinations: [
          for (final (key, icon, selected, label, _) in main)
            NavigationRailDestination(
              icon: Icon(icon),
              selectedIcon: Icon(selected),
              label: Text(label, key: key, textAlign: TextAlign.center),
            ),
        ],
        trailingAtBottom: true,
        trailing: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isAdmin)
                _RailSmallItem(
                  key: const Key('rail-admin'),
                  icon: Badge(isLabelVisible: count > 0, label: Text('$count'), child: const Icon(Icons.admin_panel_settings_outlined, size: 20)),
                  label: l.nav_admin,
                  onTap: () => openAdminPage(context),
                ),
              _RailSmallItem(key: const Key('rail-guide'), icon: const Icon(Icons.menu_book_outlined, size: 20), label: l.nav_guide, onTap: onShowHelp),
              _RailSmallItem(
                key: const Key('rail-feedback'),
                icon: const Icon(Icons.rate_review_outlined, size: 20),
                label: l.nav_feedback,
                onTap: () => showFeedbackDialog(context),
              ),
              _RailSmallItem(
                key: const Key('rail-settings'),
                icon: const Icon(Icons.settings_outlined, size: 20),
                label: l.settings_title,
                onTap: onOpenSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 사이드 메뉴 아래쪽의 작은 항목(아이콘 + 작은 글씨).
class _RailSmallItem extends StatelessWidget {
  final Widget icon;
  final String label;
  final VoidCallback onTap;
  const _RailSmallItem({super.key, required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: IconTheme.merge(
              data: IconThemeData(color: color),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  const SizedBox(height: 2),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(color: color, fontSize: 10.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

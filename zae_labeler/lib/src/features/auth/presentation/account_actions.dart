// lib/src/features/auth/presentation/account_actions.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../cloud/cloud.dart';
import '../../admin/admin.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/widgets/rail_small_item.dart';

import '../../../core/di/providers.dart';
import '../application/auth_provider.dart';
import '../application/session_policy.dart';

import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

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

      return AppDialog(
        iconData: LucideIcons.logIn,
        tone: DialogTone.primary,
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
                icon: const Icon(LucideIcons.code),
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
      builder: (c, setState) => AppDialog(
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
    builder: (c) => AppDialog(
      iconData: LucideIcons.brushCleaning,
      tone: DialogTone.danger,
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

/// 계정 아바타: 로그인했으면 계정 사진(Google·GitHub), 사진이 없거나 못 불러오면 이름 첫 글자, 로그인 전에는 사람 아이콘.
class AccountAvatar extends StatelessWidget {
  final AuthState auth;
  final double radius;
  const AccountAvatar({super.key, required this.auth, this.radius = 16});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = auth.userName.isNotEmpty ? auth.userName : auth.userEmail;
    final photo = auth.userPhotoUrl;
    return CircleAvatar(
      radius: radius,
      foregroundImage: photo.isEmpty ? null : NetworkImage(photo),
      onForegroundImageError: photo.isEmpty ? null : (_, _) {},
      backgroundColor: auth.isSignedIn ? scheme.primaryContainer : scheme.surfaceContainerHighest,
      foregroundColor: auth.isSignedIn ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
      child: auth.isSignedIn && name.isNotEmpty
          ? Text(
              name.characters.first.toUpperCase(),
              style: TextStyle(fontSize: radius * 0.9, fontWeight: FontWeight.w600),
            )
          : Icon(LucideIcons.user, size: radius * 1.2),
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

  /// 사이드 메뉴([AppSideRail])가 있는 넓은 화면: 가이드·의견·운영자는 사이드 메뉴에 있으므로 빼고,
  /// 계정 정보·마이페이지·설정·로그아웃만 둡니다.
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
      key: const Key('account-menu'),
      // 로그인 전에는 로그인 버튼에 붙은 ▾(설정·도움말)로 보입니다(빈 계정 그림이 하나 더 있는 것처럼 보이지 않게).
      tooltip: l.account_menu,
      icon: Badge(
        isLabelVisible: requestCount > 0,
        label: Text('$requestCount'),
        child: auth.isSignedIn ? AccountAvatar(auth: auth) : const Icon(LucideIcons.chevronDown),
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
        if (onOpenMyPage != null)
          PopupMenuItem(
            key: const Key('account-my-page'),
            value: _AccountAction.myPage,
            child: ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(LucideIcons.user), title: Text(l.myPage_title)),
          ),
        // 운영자: 운영자 화면(기능 요청·현황·바로 가기)
        if (isAdmin && !railMode)
          PopupMenuItem(
            key: const Key('account-admin'),
            value: _AccountAction.requests,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Badge(isLabelVisible: requestCount > 0, label: Text('$requestCount'), child: const Icon(LucideIcons.shieldUser)),
              title: Text(l.admin_menu),
            ),
          ),
        PopupMenuItem(
          key: const Key('account-settings'),
          value: _AccountAction.settings,
          child: ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(LucideIcons.settings), title: Text(l.settings_title)),
        ),
        if (!railMode) ...[
          PopupMenuItem(
            value: _AccountAction.help,
            child: ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(LucideIcons.circleQuestionMark), title: Text(l.settings_help)),
          ),
          PopupMenuItem(
            key: const Key('account-feedback'),
            value: _AccountAction.feedback,
            child: ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(LucideIcons.messageSquareText), title: Text(l.feedback_menu)),
          ),
        ],
        // 로그인 전에는 앱바의 로그인 버튼을 씁니다.
        if (auth.isSignedIn) ...[
          const PopupMenuDivider(),
          PopupMenuItem(
            value: _AccountAction.signOut,
            child: ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(LucideIcons.logOut), title: Text(l.account_signOut)),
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
            icon: const Icon(LucideIcons.logIn, size: 20),
            onPressed: () => showSignInDialog(context, ref),
          )
        else
          FilledButton.tonalIcon(
            key: const Key('appbar-sign-in'),
            icon: const Icon(LucideIcons.logIn, size: 18),
            label: Text(l.account_signIn),
            onPressed: () => showSignInDialog(context, ref),
          ),
        menu,
      ],
    );
  }
}

/// 운영자에게 보여 줄 처리할 일 수(기능 요청 + 새 의견).
int _adminCount(WidgetRef ref, bool isAdmin) =>
    isAdmin ? (ref.watch(featureRequestsProvider).value?.length ?? 0) + (ref.watch(feedbackListProvider).value?.where((e) => e.isNew).length ?? 0) : 0;

/// 사이드 메뉴(좁은 화면은 아래 탭 막대)의 탭 하나.
class AppRailDestination {
  final Key key;
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  /// 처리할 일 수(0이면 배지 없음)
  final int badge;
  const AppRailDestination({required this.key, required this.icon, required this.selectedIcon, required this.label, this.badge = 0});
}

/// 넓은 화면 왼쪽 사이드 메뉴.
/// 위: 주요 탭(프로젝트·할 일·활동). 아래: PC 연결·가이드·의견(·운영자)을 작게. 마이페이지·설정은 계정 메뉴(프로필 사진)에.
class AppSideRail extends ConsumerWidget {
  /// 위쪽 주요 탭(프로젝트·할 일·활동 등)
  final List<AppRailDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onShowHelp;

  /// 아래쪽 맨 위에 붙는 앱 전체 도구(예: PC 에이전트 연결)
  final List<Widget> tools;
  const AppSideRail({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.onShowHelp,
    this.tools = const [],
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final isAdmin = ref.watch(isAdminProvider);
    final count = _adminCount(ref, isAdmin);
    return Semantics(
      label: l.nav_label,
      container: true,
      child: NavigationRail(
        selectedIndex: selectedIndex,
        labelType: NavigationRailLabelType.all,
        groupAlignment: -1,
        minWidth: 76,
        onDestinationSelected: onSelect,
        destinations: [
          for (final d in destinations)
            NavigationRailDestination(
              icon: Badge(isLabelVisible: d.badge > 0, label: Text('${d.badge}'), child: Icon(d.icon)),
              selectedIcon: Badge(isLabelVisible: d.badge > 0, label: Text('${d.badge}'), child: Icon(d.selectedIcon)),
              label: Text(d.label, key: d.key, textAlign: TextAlign.center),
            ),
        ],
        trailingAtBottom: true,
        trailing: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...tools,
              if (isAdmin)
                RailSmallItem(
                  key: const Key('rail-admin'),
                  icon: Badge(isLabelVisible: count > 0, label: Text('$count'), child: const Icon(LucideIcons.shieldUser, size: 20)),
                  label: l.nav_admin,
                  onTap: () => openAdminPage(context),
                ),
              RailSmallItem(key: const Key('rail-guide'), icon: const Icon(LucideIcons.bookOpen, size: 20), label: l.nav_guide, onTap: onShowHelp),
              RailSmallItem(
                key: const Key('rail-feedback'),
                icon: const Icon(LucideIcons.messageSquareText, size: 20),
                label: l.nav_feedback,
                onTap: () => showFeedbackDialog(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

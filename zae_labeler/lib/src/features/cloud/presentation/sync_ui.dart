// lib/src/features/cloud/presentation/sync_ui.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../infra/infra_providers.dart';

import '../application/cloud_sync_provider.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 서버 권한 거부(공유가 끝났거나 접근이 바뀜). 고장이 아니라 안내로 보여 줍니다.
bool isPermissionError(String? e) => e != null && (e.contains('permission-denied') || e.contains('PERMISSION_DENIED'));

String syncStatusText(BuildContext context, CloudSyncState s, int pending) {
  final l = context.l10n;
  if (!s.signedIn) return l.sync_needSignIn;
  if (!s.enabled && s.shared == 0) return l.sync_off;
  if (s.syncing) return l.sync_syncing;
  if (isPermissionError(s.error)) return l.sync_permissionDenied;
  if (s.error != null) return l.sync_failed(s.error!);
  if (pending > 0) return l.sync_pending(pending);
  final t = s.lastSyncedAt;
  if (t == null) return l.sync_never;
  final m = MaterialLocalizations.of(context);
  return '${l.sync_upToDate} · ${l.sync_lastSynced('${m.formatShortDate(t)} ${m.formatTimeOfDay(TimeOfDay.fromDateTime(t))}')}';
}

/// 홈 앱바의 동기화 버튼(로그인 + 동기화 켬일 때만). 상태에 따라 아이콘이 바뀌고, 누르면 전체 동기화.
class SyncStatusButton extends ConsumerWidget {
  /// 동기화를 마친 뒤 부를 일(예: 목록 다시 읽기)
  final VoidCallback? onSynced;
  const SyncStatusButton({super.key, this.onSynced});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(cloudSyncProvider);
    if (!s.visible) return const SizedBox.shrink();
    final pending = ref.read(syncTrackerProvider).pendingCount;
    final icon = s.syncing
        ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
        : Icon(
            s.error != null
                ? LucideIcons.cloudOff
                : pending > 0
                ? LucideIcons.cloudUpload
                : LucideIcons.cloudCheck,
            color: s.error == null
                ? null
                : isPermissionError(s.error)
                ? Theme.of(context).colorScheme.tertiary
                : Theme.of(context).colorScheme.error,
          );
    return IconButton(
      tooltip: '${context.l10n.sync_now} · ${syncStatusText(context, s, pending)}',
      icon: Badge(isLabelVisible: pending > 0 && !s.syncing, label: Text('$pending'), child: icon),
      onPressed: s.syncing
          ? null
          : () async {
              await runSyncNow(context, ref);
              onSynced?.call();
            },
    );
  }
}

/// 전체 동기화 후 결과를 알림으로 보여 줍니다.
Future<void> runSyncNow(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context)!;
  final report = await ref.read(cloudSyncProvider.notifier).syncAll();
  if (!context.mounted) return;
  final s = ref.read(cloudSyncProvider);
  if (isPermissionError(s.error)) {
    GlobalAlertManager.show(context, l.sync_permissionDenied, type: AlertType.info);
  } else if (s.error != null) {
    GlobalAlertManager.show(context, l.sync_failed(s.error!), type: AlertType.error);
  } else if (report != null) {
    GlobalAlertManager.show(context, l.sync_done, type: AlertType.success);
  }
}

/// 설정 화면의 동기화 영역.
class SyncSettingsSection extends ConsumerWidget {
  const SyncSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(cloudSyncProvider);
    final pending = ref.read(syncTrackerProvider).pendingCount;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          key: const ValueKey('sync-switch'),
          secondary: const Icon(LucideIcons.cloudSync),
          title: Text(l.sync_title),
          subtitle: Text(l.sync_desc),
          isThreeLine: true,
          value: s.enabled && s.signedIn,
          onChanged: s.signedIn ? (v) => ref.read(cloudSyncProvider.notifier).setEnabled(v) : null,
        ),
        ListTile(
          leading: const SizedBox(width: 24),
          title: Text(
            syncStatusText(context, s, pending),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: s.error != null && !isPermissionError(s.error) ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          trailing: s.active
              ? FilledButton.tonalIcon(
                  onPressed: s.syncing ? null : () => runSyncNow(context, ref),
                  icon: s.syncing ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(LucideIcons.refreshCw),
                  label: Text(l.sync_now),
                )
              : null,
        ),
      ],
    );
  }
}

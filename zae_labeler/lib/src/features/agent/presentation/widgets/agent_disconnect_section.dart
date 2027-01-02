// lib/src/features/agent/presentation/widgets/agent_disconnect_section.dart
//
// 연결 해제: 확인 후 이 PC의 에이전트 앱에서 zae-labeler 등록을 빼고 이 앱의 연결도 끕니다.
// 데스크톱은 앱이 직접, 웹은 연결된 도우미(1.6.0+)가. 둘 다 안 되면 터미널 명령을 안내합니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../domain/agent_install.dart';
import '../../application/agent_bridge_provider.dart';
import '../../data/agent_setup.dart';
import 'agent_common_widgets.dart';
import 'agent_setup_results.dart';

import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class AgentDisconnectSection extends ConsumerStatefulWidget {
  /// 해제를 마친 뒤(연결 화면의 다른 결과를 지울 때)
  final VoidCallback? onDisconnected;
  const AgentDisconnectSection({super.key, this.onDisconnected});

  @override
  ConsumerState<AgentDisconnectSection> createState() => _AgentDisconnectSectionState();
}

class _AgentDisconnectSectionState extends ConsumerState<AgentDisconnectSection> {
  bool _removing = false;
  List<AgentSetupResult>? _results;
  bool _failed = false;

  Future<bool> _confirm() async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppDialog(
        iconData: LucideIcons.unlink,
        tone: DialogTone.danger,
        title: Text(l.agent_disconnectConfirmTitle),
        content: Text('${l.agent_disconnectConfirmBody}\n\n${l.agent_disconnectDesc}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.common_cancel)),
          FilledButton(
            key: const ValueKey('agent-disconnect-confirm'),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error, foregroundColor: Theme.of(ctx).colorScheme.onError),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.agent_disconnectConfirm),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _disconnect(AgentSetup? setup) async {
    if (!await _confirm() || !mounted) return;
    final controller = ref.read(agentBridgeProvider.notifier);
    setState(() => _removing = true);
    try {
      List<AgentSetupResult>? results;
      if (setup != null) {
        results = await setup.remove();
      } else {
        final j = await controller.removeFromApps();
        final raw = j?['results'];
        results = j == null
            ? null
            : [
                for (final r in raw is List ? raw : const [])
                  if (r is Map<String, dynamic>) AgentSetupResult.fromBridge(r),
              ];
      }
      // 등록을 뺀 뒤(웹은 도우미가 필요하므로 그 다음에) 이 앱의 연결을 끕니다.
      await controller.setEnabled(false);
      if (mounted) {
        setState(() {
          _results = results;
          _failed = results == null;
        });
        widget.onDisconnected?.call();
      }
    } finally {
      if (mounted) setState(() => _removing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final note = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final setup = ref.watch(agentSetupProvider);
    final canRemove = setup != null || ref.watch(agentBridgeProvider.select((s) => s.canRemoveFromApps));
    final install = AgentInstall.fromAssetUrl(ref.watch(agentBridgeTransportProvider).assetUrl);
    final error = theme.colorScheme.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AgentSectionTitle(l.agent_disconnectTitle, subtitle: l.agent_disconnectDesc),
        if (canRemove)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const ValueKey('agent-disconnect'),
              style: OutlinedButton.styleFrom(
                foregroundColor: error,
                side: BorderSide(color: error.withValues(alpha: 0.5)),
              ),
              icon: _removing ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: error)) : const Icon(LucideIcons.unlink),
              label: Text(l.agent_disconnectButton),
              onPressed: _removing ? null : () => _disconnect(setup),
            ),
          ),
        if (_results != null) AgentRemoveResults(results: _results!),
        // 방금 해제했으면 결과만 보여 줍니다(연결이 꺼져 버튼이 사라져도 명령 안내는 띄우지 않음).
        if ((!canRemove && _results == null) || _failed) ...[
          if (canRemove) const SizedBox(height: 8),
          Text(_failed ? l.agent_disconnectFailed : l.agent_disconnectManual, key: const ValueKey('agent-disconnect-manual'), style: note),
          const SizedBox(height: 8),
          AgentCopyBox(key: const ValueKey('agent-remove-command'), text: install.removeCommand),
        ],
      ],
    );
  }
}

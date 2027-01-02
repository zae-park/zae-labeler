// lib/src/features/agent/presentation/widgets/agent_setup_results.dart
//
// "다른 앱 찾아서 연결"·"연결 해제" 결과 목록.
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../data/agent_setup.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class AgentSetupResults extends StatelessWidget {
  final List<AgentSetupResult> results;
  const AgentSetupResults({super.key, required this.results});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final found = results.where((r) => r.status != AgentSetupStatus.notFound).toList();
    final changed = [
      for (final r in found)
        if (r.status == AgentSetupStatus.added || r.status == AgentSetupStatus.updated) agentSetupAppLabel(r),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (found.isEmpty) Text(l.agent_desktopNone, style: theme.textTheme.bodyMedium),
          for (final r in found)
            ListTile(
              key: ValueKey('agent-result-${r.id}'),
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(r.ok ? LucideIcons.circleCheck : LucideIcons.circleAlert, color: r.ok ? theme.colorScheme.primary : theme.colorScheme.error),
              title: Text(agentSetupAppLabel(r)),
              subtitle: Text(switch (r.status) {
                AgentSetupStatus.added => l.agent_resultAdded,
                AgentSetupStatus.updated => l.agent_resultUpdated,
                AgentSetupStatus.extension => l.agent_resultExtension,
                _ => l.agent_resultFailed,
              }),
            ),
          if (changed.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              l.agent_restartApps(changed.join(', ')),
              key: const ValueKey('agent-restart'),
              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }
}

/// 연결 해제 결과
class AgentRemoveResults extends StatelessWidget {
  final List<AgentSetupResult> results;
  const AgentRemoveResults({super.key, required this.results});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final found = results.where((r) => r.status != AgentSetupStatus.notFound).toList();
    final removed = [
      for (final r in found)
        if (r.status == AgentSetupStatus.removed) agentSetupAppLabel(r),
    ];
    final anyConnected = found.any((r) => r.status != AgentSetupStatus.notRegistered);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!anyConnected) Text(l.agent_disconnectNone, key: const ValueKey('agent-disconnect-none'), style: theme.textTheme.bodyMedium),
          for (final r in found)
            if (r.status != AgentSetupStatus.notRegistered || anyConnected)
              ListTile(
                key: ValueKey('agent-remove-${r.id}'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  r.removedOk ? LucideIcons.circleCheck : (r.status == AgentSetupStatus.extension ? LucideIcons.info : LucideIcons.circleAlert),
                  color: r.removedOk
                      ? theme.colorScheme.primary
                      : (r.status == AgentSetupStatus.extension ? theme.colorScheme.tertiary : theme.colorScheme.error),
                ),
                title: Text(agentSetupAppLabel(r)),
                subtitle: Text(switch (r.status) {
                  AgentSetupStatus.removed => l.agent_resultRemoved,
                  AgentSetupStatus.notRegistered => l.agent_resultNotRegistered,
                  AgentSetupStatus.extension => l.agent_resultRemoveExtension,
                  AgentSetupStatus.added || AgentSetupStatus.updated || AgentSetupStatus.notFound || AgentSetupStatus.failed => l.agent_resultFailed,
                }),
              ),
          if (removed.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              l.agent_disconnectRestart(removed.join(', ')),
              key: const ValueKey('agent-disconnect-restart'),
              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }
}

String agentSetupAppLabel(AgentSetupResult r) => switch (r.id) {
  'claude-desktop' => 'Claude',
  'claude-code' => 'Claude Code',
  'cursor' => 'Cursor',
  'vscode' => 'VS Code (GitHub Copilot)',
  'codex' => 'Codex',
  _ => r.name,
};

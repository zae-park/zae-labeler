// lib/src/features/agent/presentation/widgets/agent_activity_list.dart
//
// 에이전트가 한 일 목록.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../domain/agent_app_names.dart';
import '../../application/agent_bridge_provider.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class AgentActivityList extends ConsumerWidget {
  final AgentBridgeState state;
  const AgentActivityList({super.key, required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final loc = MaterialLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(l.agent_activity, style: theme.textTheme.titleMedium)),
            if (state.activity.isNotEmpty) TextButton(onPressed: ref.read(agentBridgeProvider.notifier).clearActivity, child: Text(l.agent_clear)),
          ],
        ),
        if (state.activity.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(l.agent_activityEmpty, style: theme.textTheme.bodySmall),
          ),
        for (final a in state.activity)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(a.ok ? LucideIcons.check : LucideIcons.circleAlert, size: 18, color: a.ok ? null : theme.colorScheme.error),
            title: Text(a.detail.isEmpty ? a.tool : '${a.tool} · ${a.detail}', maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: a.agent.isEmpty ? null : Text(agentAppName(a.agent), style: theme.textTheme.bodySmall),
            trailing: Text(loc.formatTimeOfDay(TimeOfDay.fromDateTime(a.at)), style: theme.textTheme.bodySmall),
          ),
      ],
    );
  }
}

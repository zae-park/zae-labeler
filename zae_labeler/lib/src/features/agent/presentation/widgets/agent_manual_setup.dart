// lib/src/features/agent/presentation/widgets/agent_manual_setup.dart
//
// 터미널로 연결하기(고급): 한 번에 등록 명령, Claude Code(+스킬), Codex, 그 밖의 앱 JSON.
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../domain/agent_install.dart';
import 'agent_common_widgets.dart';

class AgentManualSetup extends StatefulWidget {
  final AgentInstall install;
  const AgentManualSetup({super.key, required this.install});

  @override
  State<AgentManualSetup> createState() => _AgentManualSetupState();
}

class _AgentManualSetupState extends State<AgentManualSetup> {
  bool _withSkill = true;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final note = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final install = widget.install;
    return AgentExpander(
      id: 'agent-manual',
      title: l.agent_manualTitle,
      subtitle: l.agent_manualDesc,
      children: [
        Text(l.agent_setupTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(l.agent_setupDesc, style: note),
        const SizedBox(height: 8),
        AgentCopyBox(key: const ValueKey('agent-setup'), text: install.setupCommand),
        const SizedBox(height: 16),
        Text(l.agent_claudeCodePart, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        AgentCopyBox(key: const ValueKey('agent-claude-code'), text: _withSkill ? install.claudeCodeFullCommand : install.claudeCodeCommand),
        CheckboxListTile(
          key: const ValueKey('agent-with-skill'),
          contentPadding: EdgeInsets.zero,
          dense: true,
          controlAffinity: ListTileControlAffinity.leading,
          value: _withSkill,
          onChanged: (v) => setState(() => _withSkill = v ?? true),
          title: Text(l.agent_withSkill),
        ),
        const SizedBox(height: 8),
        Text('Codex', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        AgentCopyBox(key: const ValueKey('agent-codex'), text: install.codexCommand),
        const SizedBox(height: 16),
        Text(l.agent_otherApps, style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(l.agent_otherAppsDesc, style: note),
        const SizedBox(height: 8),
        AgentCopyBox(key: const ValueKey('agent-json'), text: install.jsonConfig),
        const SizedBox(height: 16),
        Text(l.agent_promptsHint, style: note),
      ],
    );
  }
}

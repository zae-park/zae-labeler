// lib/src/features/agent/ui/agent_connect_page.dart
//
// AI 에이전트 연결 화면: 연결 켜기 → 에이전트 앱에 한 번 추가 → 에이전트에게 부탁하기.
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zae_labeler/common/i18n.dart';

import '../../project/providers/project_providers.dart';
import '../logic/agent_install.dart';
import '../providers/agent_bridge_provider.dart';

/// 앱 바에 두는 버튼(연결되면 점 표시).
class AgentConnectButton extends ConsumerWidget {
  const AgentConnectButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(agentBridgeProvider.select((s) => s.status));
    if (status == AgentBridgeStatus.unsupported) return const SizedBox.shrink();
    final connected = status == AgentBridgeStatus.connected;
    return IconButton(
      tooltip: context.l10n.agent_title,
      icon: Badge(
        isLabelVisible: connected,
        smallSize: 8,
        backgroundColor: Colors.green.shade600,
        child: Icon(connected ? Icons.smart_toy : Icons.smart_toy_outlined),
      ),
      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AgentConnectPage())),
    );
  }
}

class AgentConnectPage extends ConsumerWidget {
  const AgentConnectPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final state = ref.watch(agentBridgeProvider);
    final install = AgentInstall.fromAssetUrl(ref.watch(agentBridgeTransportProvider).assetUrl);
    final firstProject = ref.watch(projectListProvider).value?.firstOrNull?.name;
    final prompt = firstProject == null ? l.agent_examplePromptAny : l.agent_examplePrompt(firstProject);

    return Scaffold(
      appBar: AppBar(title: Text(l.agent_title)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(l.agent_intro),
              const SizedBox(height: 16),
              _ConnectionCard(state: state),
              if (state.status != AgentBridgeStatus.unsupported) ...[
                const SizedBox(height: 24),
                _SectionTitle(l.agent_installTitle, subtitle: l.agent_installOnce),
                _InstallTile(
                  icon: Icons.desktop_windows_outlined,
                  title: 'Claude Desktop',
                  description: l.agent_claudeDesktopDesc,
                  actions: [FilledButton.icon(icon: const Icon(Icons.download), label: Text(l.agent_download), onPressed: () => _open(install.mcpbUrl))],
                ),
                _InstallTile(
                  icon: Icons.code,
                  title: 'Cursor',
                  description: l.agent_deepLinkDesc,
                  actions: [
                    FilledButton.tonal(onPressed: () => _openUri(install.cursorDeepLink), child: Text(l.agent_addTo('Cursor'))),
                    TextButton(onPressed: () => _open('https://cursor.com/download'), child: Text(l.agent_getApp)),
                  ],
                ),
                _InstallTile(
                  icon: Icons.code,
                  title: 'VS Code',
                  description: l.agent_deepLinkDesc,
                  actions: [
                    FilledButton.tonal(onPressed: () => _openUri(install.vscodeDeepLink), child: Text(l.agent_addTo('VS Code'))),
                    TextButton(onPressed: () => _open('https://code.visualstudio.com/download'), child: Text(l.agent_getApp)),
                  ],
                ),
                _InstallTile(icon: Icons.terminal, title: 'Claude Code', description: l.agent_runInTerminal, copy: install.claudeCodeCommand),
                _InstallTile(icon: Icons.menu_book_outlined, title: l.agent_skillTitle, description: l.agent_skillDesc, copy: install.claudeCodeSkillCommand),
                _InstallTile(icon: Icons.terminal, title: 'Codex', description: l.agent_runInTerminal, copy: install.codexCommand),
                _InstallTile(icon: Icons.settings_ethernet, title: l.agent_otherApps, description: l.agent_otherAppsDesc, copy: install.jsonConfig),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text(l.agent_nodeHint, style: Theme.of(context).textTheme.bodySmall)),
                      TextButton(onPressed: () => _open('https://nodejs.org/'), child: const Text('Node.js')),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _SectionTitle(l.agent_useTitle, subtitle: l.agent_reviewHint),
                _CopyBox(text: prompt),
                const SizedBox(height: 8),
                Text(l.agent_promptsHint, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 24),
                _ActivityList(state: state),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> _open(String url) => launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');

  /// 앱 딥링크는 같은 창에서 엽니다(브라우저가 "앱 열기"를 묻습니다).
  static Future<void> _openUri(Uri uri) => launchUrl(uri, webOnlyWindowName: '_self');
}

class _ConnectionCard extends ConsumerWidget {
  final AgentBridgeState state;
  const _ConnectionCard({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final controller = ref.read(agentBridgeProvider.notifier);
    final (icon, color, text) = switch (state.status) {
      AgentBridgeStatus.unsupported => (Icons.block, theme.colorScheme.onSurfaceVariant, l.agent_statusUnsupported),
      AgentBridgeStatus.off => (Icons.power_settings_new, theme.colorScheme.onSurfaceVariant, l.agent_statusOff),
      AgentBridgeStatus.searching => (Icons.hourglass_empty, theme.colorScheme.tertiary, l.agent_statusSearching),
      AgentBridgeStatus.connected => (
        Icons.check_circle,
        Colors.green.shade600,
        state.client.isEmpty ? l.agent_statusConnectedUnknown : l.agent_statusConnected(state.client),
      ),
      AgentBridgeStatus.replaced => (Icons.tab, theme.colorScheme.tertiary, l.agent_statusReplaced),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.status != AgentBridgeStatus.unsupported)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.agent_toggle, style: theme.textTheme.titleMedium),
                value: state.enabled,
                onChanged: controller.setEnabled,
              ),
            Row(
              children: [
                if (state.status == AgentBridgeStatus.searching)
                  SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: color))
                else
                  Icon(icon, size: 18, color: color),
                const SizedBox(width: 8),
                Expanded(child: Text(text)),
                if (state.status == AgentBridgeStatus.replaced) TextButton(onPressed: controller.reconnect, child: Text(l.agent_takeBack)),
              ],
            ),
            if (state.enabled && state.status != AgentBridgeStatus.connected) ...[
              const SizedBox(height: 12),
              Text(l.agent_permissionHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  const _SectionTitle(this.title, {required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _InstallTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final List<Widget> actions;

  /// 복사할 명령·설정(있으면 버튼 대신 복사 상자)
  final String? copy;

  const _InstallTile({required this.icon, required this.title, required this.description, this.actions = const [], this.copy});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 8),
                Text(title, style: theme.textTheme.titleSmall),
              ],
            ),
            const SizedBox(height: 4),
            Text(description, style: theme.textTheme.bodySmall),
            if (actions.isNotEmpty) ...[const SizedBox(height: 8), Wrap(spacing: 8, runSpacing: 8, children: actions)],
            if (copy != null) ...[const SizedBox(height: 8), _CopyBox(text: copy!)],
          ],
        ),
      ),
    );
  }
}

class _CopyBox extends StatelessWidget {
  final String text;
  const _CopyBox({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    return Container(
      decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      child: Row(
        children: [
          Expanded(
            child: SelectableText(text, style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace')),
          ),
          IconButton(
            tooltip: l.agent_copy,
            icon: const Icon(Icons.copy, size: 18),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.agent_copied)));
            },
          ),
        ],
      ),
    );
  }
}

class _ActivityList extends ConsumerWidget {
  final AgentBridgeState state;
  const _ActivityList({required this.state});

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
            leading: Icon(a.ok ? Icons.check : Icons.error_outline, size: 18, color: a.ok ? null : theme.colorScheme.error),
            title: Text(a.detail.isEmpty ? a.tool : '${a.tool} · ${a.detail}', maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: Text(loc.formatTimeOfDay(TimeOfDay.fromDateTime(a.at)), style: theme.textTheme.bodySmall),
          ),
      ],
    );
  }
}

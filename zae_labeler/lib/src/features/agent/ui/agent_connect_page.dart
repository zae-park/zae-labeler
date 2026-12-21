// lib/src/features/agent/ui/agent_connect_page.dart
//
// AI 에이전트 연결 화면: 연결 켜기 → 에이전트 앱에 한 번 추가 → 에이전트에게 부탁하기.
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zae_labeler/common/i18n.dart';

import '../../../../theme/app_theme.dart';
import '../../../core/di/providers.dart' show sharedPreferencesProvider;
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
        child: Icon(connected ? Icons.smart_toy_rounded : Icons.smart_toy_outlined),
      ),
      onPressed: () => showAgentConnectDialog(context),
    );
  }
}

/// 에이전트 연결 창(좁은 화면은 전체 화면).
Future<void> showAgentConnectDialog(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  const frame = _AgentDialogFrame();
  return showDialog<void>(
    context: context,
    builder: (_) => size.width < 600
        ? const Dialog.fullscreen(child: frame)
        : Dialog(
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 720, maxHeight: size.height * 0.88),
              child: frame,
            ),
          ),
  );
}

class _AgentDialogFrame extends StatelessWidget {
  const _AgentDialogFrame();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      key: const ValueKey('agent-dialog'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
          child: Row(
            children: [
              Expanded(child: Text(l.agent_title, style: Theme.of(context).textTheme.titleLarge)),
              IconButton(
                key: const ValueKey('agent-close'),
                tooltip: l.common_close,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const Expanded(child: AgentConnectView()),
      ],
    );
  }
}

/// 연결할 에이전트 앱(직접 설정할 때)
enum AgentApp { claude, cursor, copilot, codex, other }

/// 에이전트 연결 내용: 상태 → 한 번에 설정(추천) → 직접 설정 → 부탁하기.
class AgentConnectView extends ConsumerStatefulWidget {
  const AgentConnectView({super.key});

  static const appPrefKey = 'agent_app';

  @override
  ConsumerState<AgentConnectView> createState() => _AgentConnectViewState();
}

class _AgentConnectViewState extends ConsumerState<AgentConnectView> {
  AgentApp _app = AgentApp.claude;
  bool _withSkill = true;

  @override
  void initState() {
    super.initState();
    final saved = ref.read(sharedPreferencesProvider).getString(AgentConnectView.appPrefKey);
    _app = switch (saved) {
      'claudeDesktop' || 'claudeCode' => AgentApp.claude, // 예전 값
      'vscode' => AgentApp.copilot,
      _ => AgentApp.values.firstWhere((a) => a.name == saved, orElse: () => AgentApp.claude),
    };
    // 이 화면을 연 것 자체가 연결하겠다는 뜻이므로, 한 번도 고른 적 없으면 바로 켭니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(agentBridgeProvider.notifier).enableIfUndecided();
    });
  }

  void _pick(AgentApp app) {
    setState(() => _app = app);
    ref.read(sharedPreferencesProvider).setString(AgentConnectView.appPrefKey, app.name);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final state = ref.watch(agentBridgeProvider);
    final install = AgentInstall.fromAssetUrl(ref.watch(agentBridgeTransportProvider).assetUrl);
    final firstProject = ref.watch(projectListProvider).value?.firstOrNull?.name;
    final prompt = firstProject == null ? l.agent_examplePromptAny : l.agent_examplePrompt(firstProject);
    final supported = state.status != AgentBridgeStatus.unsupported;

    final note = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        _StatusHero(state: state),
        if (supported) ...[
          const SizedBox(height: 24),
          _SectionTitle(l.agent_setupTitle, subtitle: l.agent_setupDesc),
          _CopyBox(key: const ValueKey('agent-setup'), text: install.setupCommand),
          const SizedBox(height: 4),
          _nodeNote(context),
          Text(l.agent_setupNote, style: note),
          const SizedBox(height: 8),
          Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              key: const ValueKey('agent-manual'),
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              title: Text(l.agent_manualTitle, style: theme.textTheme.titleSmall),
              subtitle: Text(l.agent_pickAppHint, style: note),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final app in AgentApp.values)
                        ChoiceChip(
                          key: ValueKey('agent-app-${app.name}'),
                          avatar: Icon(_icon(app), size: 18),
                          label: Text(_name(context, app)),
                          selected: _app == app,
                          onSelected: (_) => _pick(app),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.topCenter,
                  child: Card.outlined(
                    key: ValueKey('agent-panel-${_app.name}'),
                    child: Padding(padding: const EdgeInsets.all(16), child: _panel(context, install)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _SectionTitle(l.agent_useTitle, subtitle: l.agent_reviewHint),
          _CopyBox(text: prompt),
          const SizedBox(height: 8),
          Text(l.agent_promptsHint, style: note),
          if (state.activity.isNotEmpty) ...[const SizedBox(height: 28), _ActivityList(state: state)],
          const SizedBox(height: 20),
          Text(l.agent_intro, style: note),
        ] else ...[
          const SizedBox(height: 16),
          Text(l.agent_intro, style: note),
        ],
      ],
    );
  }

  Widget _nodeNote(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(Icons.info_outline_rounded, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(context.l10n.agent_nodeHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ),
        TextButton(onPressed: () => _open('https://nodejs.org/'), child: const Text('Node.js')),
      ],
    );
  }

  Widget _panel(BuildContext context, AgentInstall install) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final note = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    Widget nodeNote() => _nodeNote(context);
    final children = <Widget>[];
    switch (_app) {
      case AgentApp.claude:
        children.addAll([
          Text(l.agent_claudeDesktopPart, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(l.agent_stepsDesktop),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const ValueKey('agent-primary'),
                icon: const Icon(Icons.download_rounded),
                label: Text(l.agent_download),
                onPressed: () => _open(install.mcpbUrl),
              ),
              TextButton(onPressed: () => _open('https://claude.ai/download'), child: Text(l.agent_getApp)),
            ],
          ),
          const SizedBox(height: 8),
          Text(l.agent_noNodeNeeded, style: note),
          const Divider(height: 28),
          Text(l.agent_claudeCodePart, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(l.agent_stepsTerminal),
          const SizedBox(height: 12),
          _CopyBox(key: const ValueKey('agent-claude-code'), text: _withSkill ? install.claudeCodeFullCommand : install.claudeCodeCommand),
          CheckboxListTile(
            key: const ValueKey('agent-with-skill'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            value: _withSkill,
            onChanged: (v) => setState(() => _withSkill = v ?? true),
            title: Text(l.agent_withSkill),
          ),
          nodeNote(),
        ]);
      case AgentApp.cursor || AgentApp.copilot:
        final cursor = _app == AgentApp.cursor;
        final name = cursor ? 'Cursor' : 'VS Code';
        children.addAll([
          if (!cursor) ...[Text(l.agent_copilotDesc, style: note), const SizedBox(height: 8)],
          Text(l.agent_deepLinkDesc),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const ValueKey('agent-primary'),
                icon: const Icon(Icons.add_rounded),
                label: Text(l.agent_addTo(name)),
                onPressed: () => _openUri(cursor ? install.cursorDeepLink : install.vscodeDeepLink),
              ),
              TextButton(
                onPressed: () => _open(cursor ? 'https://cursor.com/download' : 'https://code.visualstudio.com/download'),
                child: Text(l.agent_getApp),
              ),
            ],
          ),
          const SizedBox(height: 4),
          nodeNote(),
        ]);
      case AgentApp.codex:
        children.addAll([
          Text(l.agent_stepsTerminal),
          const SizedBox(height: 12),
          _CopyBox(key: const ValueKey('agent-primary'), text: install.codexCommand),
          const SizedBox(height: 4),
          nodeNote(),
        ]);
      case AgentApp.other:
        children.addAll([
          Text(l.agent_otherAppsDesc),
          const SizedBox(height: 12),
          _CopyBox(key: const ValueKey('agent-primary'), text: install.jsonConfig),
          const SizedBox(height: 4),
          nodeNote(),
        ]);
    }
    children.addAll([const Divider(height: 24), Text(l.agent_afterAdd, style: note)]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }

  static IconData _icon(AgentApp app) => switch (app) {
    AgentApp.claude => Icons.auto_awesome_outlined,
    AgentApp.codex => Icons.terminal_rounded,
    AgentApp.cursor || AgentApp.copilot => Icons.code_rounded,
    AgentApp.other => Icons.more_horiz_rounded,
  };

  static String _name(BuildContext context, AgentApp app) => switch (app) {
    AgentApp.claude => 'Claude',
    AgentApp.cursor => 'Cursor',
    AgentApp.copilot => 'GitHub Copilot (VS Code)',
    AgentApp.codex => 'Codex',
    AgentApp.other => context.l10n.agent_otherApps,
  };

  static Future<void> _open(String url) => launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');

  /// 앱 딥링크는 같은 창에서 엽니다(브라우저가 "앱 열기"를 묻습니다).
  static Future<void> _openUri(Uri uri) => launchUrl(uri, webOnlyWindowName: '_self');
}

/// 맨 위 연결 상태. 켜고 끄기·다시 가져오기도 여기서 합니다.
class _StatusHero extends ConsumerWidget {
  final AgentBridgeState state;
  const _StatusHero({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final controller = ref.read(agentBridgeProvider.notifier);
    final ok = StatusColors.of(context).complete;
    final (Color tint, Widget badge, String title, String desc, Widget? action) = switch (state.status) {
      AgentBridgeStatus.unsupported => (scheme.onSurfaceVariant, const Icon(Icons.block_rounded), l.agent_statusUnsupported, '', null),
      AgentBridgeStatus.off => (
        scheme.onSurfaceVariant,
        const Icon(Icons.power_settings_new_rounded),
        l.agent_heroOff,
        l.agent_heroOffDesc,
        FilledButton(key: const ValueKey('agent-turn-on'), onPressed: () => controller.setEnabled(true), child: Text(l.agent_turnOn)),
      ),
      AgentBridgeStatus.searching => (
        scheme.primary,
        SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: scheme.primary)),
        l.agent_heroWaiting,
        l.agent_heroWaitingDesc,
        TextButton(onPressed: () => controller.setEnabled(false), child: Text(l.agent_turnOff)),
      ),
      AgentBridgeStatus.connected => (
        ok,
        const Icon(Icons.check_rounded),
        state.client.isEmpty ? l.agent_statusConnectedUnknown : l.agent_statusConnected(state.client),
        l.agent_heroConnectedDesc,
        TextButton(onPressed: () => controller.setEnabled(false), child: Text(l.agent_turnOff)),
      ),
      AgentBridgeStatus.replaced => (
        scheme.tertiary,
        const Icon(Icons.tab_rounded),
        l.agent_statusReplaced,
        '',
        FilledButton.tonal(onPressed: controller.reconnect, child: Text(l.agent_takeBack)),
      ),
    };
    final narrow = MediaQuery.sizeOf(context).width < 520;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          key: const ValueKey('agent-status-title'),
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        if (desc.isNotEmpty) ...[const SizedBox(height: 4), Text(desc, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant))],
        if (state.enabled && state.status == AgentBridgeStatus.searching) ...[
          const SizedBox(height: 8),
          Text(l.agent_troubleTitle, style: theme.textTheme.labelLarge),
          const SizedBox(height: 2),
          for (final t in [l.agent_trouble1, l.agent_trouble2, l.agent_permissionHint])
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text('• $t', style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
            ),
        ],
      ],
    );
    final icon = Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: tint.withValues(alpha: 0.12), shape: BoxShape.circle),
      child: IconTheme(
        data: IconThemeData(color: tint, size: 24),
        child: badge,
      ),
    );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color.alphaBlend(tint.withValues(alpha: 0.06), scheme.surfaceContainerLowest),
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: Color.alphaBlend(tint.withValues(alpha: 0.25), scheme.outlineVariant)),
      ),
      child: narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [icon, const Spacer(), if (action != null) action]),
                const SizedBox(height: 12),
                text,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                icon,
                const SizedBox(width: 16),
                Expanded(child: text),
                if (action != null) ...[const SizedBox(width: 12), action],
              ],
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
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _CopyBox extends StatelessWidget {
  final String text;
  const _CopyBox({super.key, required this.text});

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
            icon: const Icon(Icons.copy_rounded, size: 18),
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
            leading: Icon(a.ok ? Icons.check_rounded : Icons.error_outline, size: 18, color: a.ok ? null : theme.colorScheme.error),
            title: Text(a.detail.isEmpty ? a.tool : '${a.tool} · ${a.detail}', maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: Text(loc.formatTimeOfDay(TimeOfDay.fromDateTime(a.at)), style: theme.textTheme.bodySmall),
          ),
      ],
    );
  }
}

// lib/src/features/agent/ui/agent_connect_page.dart
//
// AI 에이전트 연결 화면: 연결 켜기 → 에이전트 앱에 한 번 추가 → 에이전트에게 부탁하기.
import 'package:flutter/services.dart' show Clipboard, ClipboardData, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zae_labeler/common/i18n.dart';

import '../../../../theme/app_theme.dart';
import '../../project/providers/project_providers.dart';
import '../logic/agent_install.dart';
import '../providers/agent_bridge_provider.dart';
import '../setup/agent_setup.dart';

/// MCP clientInfo.name을 사람이 아는 앱 이름으로(모르는 이름은 그대로).
String agentAppName(String client) {
  final c = client.toLowerCase();
  if (c.contains('claude-code') || c.contains('claude code')) return 'Claude Code';
  if (c.startsWith('claude')) return 'Claude';
  if (c.contains('cursor')) return 'Cursor';
  if (c.contains('visual studio code') || c.contains('vscode') || c.contains('copilot')) return 'VS Code';
  if (c.contains('codex')) return 'Codex';
  return client;
}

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

/// 에이전트 연결 내용: 상태 → 앱에 추가(버튼) → 터미널로 설정(고급) → 부탁하기.
class AgentConnectView extends ConsumerStatefulWidget {
  const AgentConnectView({super.key});

  @override
  ConsumerState<AgentConnectView> createState() => _AgentConnectViewState();
}

class _AgentConnectViewState extends ConsumerState<AgentConnectView> {
  bool _withSkill = true;

  // 데스크톱 앱: 버튼 한 번으로 이 PC의 앱에 등록
  bool _busy = false;
  bool? _hasNode;
  List<AgentSetupResult>? _results;

  /// 데스크톱: 앱이 직접 등록. 웹: 연결된 브릿지에게 부탁.
  Future<void> _runSetup(AgentSetup? setup, AgentInstall install) async {
    setState(() => _busy = true);
    try {
      bool node;
      List<AgentSetupResult>? results;
      if (setup != null) {
        node = await setup.hasNode();
        if (node) {
          final skill = await rootBundle.loadString('agent_bridge/skill/zae-labeler/SKILL.md');
          results = await setup.run(packageUrl: install.packageUrl, skillMarkdown: skill);
        }
      } else {
        final j = await ref.read(agentBridgeProvider.notifier).setupOtherApps();
        node = j?['node'] != false;
        final raw = j?['results'];
        results = j == null
            ? null
            : [
                for (final r in raw is List ? raw : const [])
                  if (r is Map<String, dynamic>) AgentSetupResult.fromBridge(r),
              ];
        if (j == null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.agent_setupFailed)));
        }
      }
      if (mounted) {
        setState(() {
          _hasNode = node;
          _results = results;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addClaude(AgentSetup? setup, AgentInstall install) async {
    if (setup == null) return _open(install.mcpbUrl);
    final ok = await setup.openClaudeExtension(install.mcpbUrl);
    if (!ok) await _open(install.mcpbUrl); // 열지 못하면 브라우저로 받기
  }

  @override
  void initState() {
    super.initState();
    // 이 화면을 연 것 자체가 연결하겠다는 뜻이므로, 한 번도 고른 적 없으면 바로 켭니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(agentBridgeProvider.notifier).enableIfUndecided();
    });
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
    final setup = ref.watch(agentSetupProvider);

    Widget appButton({
      required String id,
      required IconData icon,
      required String label,
      required VoidCallback onPressed,
      required String hint,
      bool primary = false,
    }) {
      final button = primary
          ? FilledButton.icon(key: ValueKey('agent-add-$id'), icon: Icon(icon), label: Text(label), onPressed: onPressed)
          : FilledButton.tonalIcon(key: ValueKey('agent-add-$id'), icon: Icon(icon), label: Text(label), onPressed: onPressed);
      return SizedBox(
        width: 210,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            button,
            const SizedBox(height: 4),
            Text(hint, style: note, textAlign: TextAlign.center),
          ],
        ),
      );
    }

    final connected = state.status == AgentBridgeStatus.connected;
    // 버튼 한 번으로 이 PC의 앱 전부: 데스크톱은 항상, 웹은 한 앱이 연결된 뒤(브릿지가 대신 등록)
    final canSetupAll = setup != null || state.canSetupOtherApps;

    final setupAll = <Widget>[
      const SizedBox(height: 24),
      _SectionTitle(connected ? l.agent_otherTitle : l.agent_desktopTitle, subtitle: connected ? l.agent_otherDesc : l.agent_desktopDesc),
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          key: const ValueKey('agent-desktop-setup'),
          icon: _busy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.travel_explore_rounded),
          label: Text(_busy ? l.agent_desktopScanning : (connected ? l.agent_otherButton : l.agent_desktopButton)),
          onPressed: _busy ? null : () => _runSetup(setup, install),
        ),
      ),
      if (_hasNode == false) ...[const SizedBox(height: 8), Text(l.agent_desktopNoNode, key: const ValueKey('agent-desktop-no-node'), style: note)],
      if (_results != null) _SetupResults(results: _results!),
    ];

    final addButtons = <Widget>[
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          appButton(
            id: 'claude',
            icon: Icons.auto_awesome_outlined,
            label: l.agent_addTo('Claude'),
            onPressed: () => _addClaude(setup, install),
            hint: l.agent_addClaudeHint,
            primary: !connected,
          ),
          appButton(
            id: 'cursor',
            icon: Icons.code_rounded,
            label: l.agent_addTo('Cursor'),
            onPressed: () => _openUri(install.cursorDeepLink),
            hint: l.agent_addAppHint,
          ),
          appButton(
            id: 'copilot',
            icon: Icons.code_rounded,
            label: l.agent_addTo('VS Code'),
            onPressed: () => _openUri(install.vscodeDeepLink),
            hint: l.agent_addCopilotHint,
          ),
        ],
      ),
      const SizedBox(height: 8),
      _nodeNote(context),
    ];

    Widget expander({required String id, required String title, required String subtitle, required List<Widget> children}) => Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: ValueKey(id),
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        title: Text(title, style: theme.textTheme.titleSmall),
        subtitle: Text(subtitle, style: note),
        children: children,
      ),
    );

    final terminal = expander(
      id: 'agent-manual',
      title: l.agent_manualTitle,
      subtitle: l.agent_manualDesc,
      children: [
        Text(l.agent_setupTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(l.agent_setupDesc, style: note),
        const SizedBox(height: 8),
        _CopyBox(key: const ValueKey('agent-setup'), text: install.setupCommand),
        const SizedBox(height: 16),
        Text(l.agent_claudeCodePart, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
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
        const SizedBox(height: 8),
        Text('Codex', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        _CopyBox(key: const ValueKey('agent-codex'), text: install.codexCommand),
        const SizedBox(height: 16),
        Text(l.agent_otherApps, style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(l.agent_otherAppsDesc, style: note),
        const SizedBox(height: 8),
        _CopyBox(key: const ValueKey('agent-json'), text: install.jsonConfig),
        const SizedBox(height: 16),
        Text(l.agent_promptsHint, style: note),
      ],
    );

    final use = <Widget>[
      const SizedBox(height: 24),
      _SectionTitle(connected ? l.agent_useNowTitle : l.agent_useTitle, subtitle: l.agent_reviewHint),
      _CopyBox(key: const ValueKey('agent-prompt'), text: prompt),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        _StatusHero(state: state),
        if (supported) ...[
          // 연결되면 할 일(부탁하기)을 먼저, 설치는 접어 둡니다.
          if (connected) ...use,
          if (canSetupAll) ...setupAll,
          if (connected) ...[
            const SizedBox(height: 12),
            expander(id: 'agent-add-each', title: l.agent_addEachTitle, subtitle: l.agent_addEachDesc, children: addButtons),
          ] else ...[
            const SizedBox(height: 24),
            _SectionTitle(setup == null ? l.agent_addTitle : l.agent_addEachTitle, subtitle: setup == null ? l.agent_addDescWeb : l.agent_addDesc),
            ...addButtons,
          ],
          terminal,
          if (!connected) ...use,
          if (state.activity.isNotEmpty) ...[const SizedBox(height: 28), _ActivityList(state: state)],
          const SizedBox(height: 20),
          if (!connected) ...[Text(l.agent_noAgentHint, key: const ValueKey('agent-no-agent'), style: note), const SizedBox(height: 8)],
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

  static Future<void> _open(String url) => launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');

  /// 앱 딥링크는 같은 창에서 엽니다(브라우저가 "앱 열기"를 묻습니다).
  static Future<void> _openUri(Uri uri) => launchUrl(uri, webOnlyWindowName: '_self');
}

/// 데스크톱 자동 등록 결과(앱마다 한 줄).
class _SetupResults extends StatelessWidget {
  final List<AgentSetupResult> results;
  const _SetupResults({required this.results});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final found = results.where((r) => r.status != AgentSetupStatus.notFound).toList();
    final changed = [
      for (final r in found)
        if (r.status == AgentSetupStatus.added || r.status == AgentSetupStatus.updated) _appLabel(r),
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
              leading: Icon(r.ok ? Icons.check_circle_rounded : Icons.error_outline_rounded, color: r.ok ? theme.colorScheme.primary : theme.colorScheme.error),
              title: Text(_appLabel(r)),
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

String _appLabel(AgentSetupResult r) => switch (r.id) {
  'claude-desktop' => 'Claude',
  'claude-code' => 'Claude Code',
  'cursor' => 'Cursor',
  'vscode' => 'VS Code (GitHub Copilot)',
  'codex' => 'Codex',
  _ => r.name,
};

/// 맨 위 연결 상태. 켜고 끄기·다시 가져오기도 여기서 합니다.
class _StatusHero extends ConsumerStatefulWidget {
  final AgentBridgeState state;
  const _StatusHero({required this.state});

  @override
  ConsumerState<_StatusHero> createState() => _StatusHeroState();
}

class _StatusHeroState extends ConsumerState<_StatusHero> {
  bool _help = false;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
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
        state.client.isEmpty ? l.agent_statusConnectedUnknown : l.agent_statusConnected(agentAppName(state.client)),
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
        // 처음엔 접어 두고, 필요할 때 펼쳐 봅니다.
        if (state.enabled && state.status == AgentBridgeStatus.searching) ...[
          const SizedBox(height: 4),
          TextButton.icon(
            key: const ValueKey('agent-trouble'),
            style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
            onPressed: () => setState(() => _help = !_help),
            icon: Icon(_help ? Icons.expand_less_rounded : Icons.help_outline_rounded, size: 18),
            label: Text(l.agent_troubleTitle),
          ),
          if (_help)
            for (final t in [l.agent_trouble1, l.agent_trouble2, l.agent_permissionHint, l.agent_trouble3])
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
            subtitle: a.agent.isEmpty ? null : Text(agentAppName(a.agent), style: theme.textTheme.bodySmall),
            trailing: Text(loc.formatTimeOfDay(TimeOfDay.fromDateTime(a.at)), style: theme.textTheme.bodySmall),
          ),
      ],
    );
  }
}

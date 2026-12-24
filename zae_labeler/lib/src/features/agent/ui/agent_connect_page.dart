// lib/src/features/agent/ui/agent_connect_page.dart
//
// AI 에이전트 연결 화면: 연결 켜기 → 에이전트 앱에 한 번 추가 → 에이전트에게 부탁하기.
import 'dart:async';

import 'package:flutter/services.dart' show Clipboard, ClipboardData, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../shared/ui/theme/app_theme.dart';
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

/// 연결 단계(웹은 브라우저 허용부터, 데스크톱은 앱에 추가부터).
enum AgentStep { permission, add, connect, ask }

enum _StepState { todo, active, done, error }

/// 에이전트 연결 내용: 단계마다 실제 신호를 보고 자동으로 체크합니다.
///   1. 브라우저 허용(크롬·엣지) → 2. 에이전트 앱에 추가 → 3. 앱과 연결 → 4. 첫 부탁
class AgentConnectView extends ConsumerStatefulWidget {
  const AgentConnectView({super.key});

  /// 한 단계에서 이만큼 멈춰 있으면 도움말을 펼칩니다.
  static Duration helpAfter = const Duration(seconds: 20);

  /// 브라우저 권한을 다시 읽는 간격
  static Duration permissionPoll = const Duration(seconds: 2);

  @override
  ConsumerState<AgentConnectView> createState() => _AgentConnectViewState();
}

class _AgentConnectViewState extends ConsumerState<AgentConnectView> {
  bool _withSkill = true;

  // 이 PC의 앱 전부에 등록(데스크톱은 직접, 웹은 연결된 도우미가)
  bool _busy = false;
  bool? _hasNode;
  List<AgentSetupResult>? _results;

  /// 앱에 추가 버튼을 누름(앱에서 확인을 기다리는 중)
  String? _pressed;

  /// 브라우저 로컬 네트워크 권한(null = 알 수 없음)
  String? _permission;
  Timer? _permissionTimer;

  // 연결 해제
  bool _removing = false;
  List<AgentSetupResult>? _removeResults;
  bool _removeFailed = false;

  bool _help = false;
  Timer? _helpTimer;
  AgentStep? _helpFor;

  @override
  void initState() {
    super.initState();
    // 이 화면을 연 것 자체가 연결하겠다는 뜻이므로, 한 번도 고른 적 없으면 바로 켭니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(agentBridgeProvider.notifier).enableIfUndecided();
    });
    _readPermission();
    _permissionTimer = Timer.periodic(AgentConnectView.permissionPoll, (_) => _readPermission());
  }

  @override
  void dispose() {
    _permissionTimer?.cancel();
    _helpTimer?.cancel();
    super.dispose();
  }

  Future<void> _readPermission() async {
    final p = await ref.read(agentBridgeTransportProvider).localNetworkPermission();
    if (mounted && p != _permission) setState(() => _permission = p);
  }

  /// 지금 단계가 바뀌면 도움말을 접고, 오래 멈추면 다시 펼칩니다.
  void _watchStuck(AgentStep current) {
    if (_helpFor == current) return;
    _helpFor = current;
    _help = false;
    _helpTimer?.cancel();
    if (current == AgentStep.ask) return;
    _helpTimer = Timer(AgentConnectView.helpAfter, () {
      if (mounted) setState(() => _help = true);
    });
  }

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
          if (results?.any((r) => r.ok) ?? false) _pressed ??= 'setup';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 연결 해제: 확인 후 이 PC의 에이전트 앱에서 등록을 빼고(데스크톱은 직접, 웹은 연결된 도우미가) 연결을 끕니다.
  Future<void> _disconnect(AgentSetup? setup) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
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
    if (ok != true || !mounted) return;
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
          _removeResults = results;
          _removeFailed = results == null;
          _results = null;
          _pressed = null;
        });
      }
    } finally {
      if (mounted) setState(() => _removing = false);
    }
  }

  Future<void> _addClaude(AgentSetup? setup, AgentInstall install) async {
    setState(() => _pressed = 'claude');
    if (setup == null) return _open(install.mcpbUrl);
    final ok = await setup.openClaudeExtension(install.mcpbUrl);
    if (!ok) await _open(install.mcpbUrl); // 열지 못하면 브라우저로 받기
  }

  Future<void> _addVia(String id, Uri link) async {
    setState(() => _pressed = id);
    await _openUri(link);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final state = ref.watch(agentBridgeProvider);
    final controller = ref.read(agentBridgeProvider.notifier);
    final install = AgentInstall.fromAssetUrl(ref.watch(agentBridgeTransportProvider).assetUrl);
    final firstProject = ref.watch(projectListProvider).value?.firstOrNull?.name;
    final prompt = firstProject == null ? l.agent_examplePromptAny : l.agent_examplePrompt(firstProject);
    final note = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final setup = ref.watch(agentSetupProvider);

    if (state.status == AgentBridgeStatus.unsupported) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text(l.agent_statusUnsupported, key: const ValueKey('agent-status-title'), style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          Text(l.agent_intro, style: note),
        ],
      );
    }

    final connected = state.status == AgentBridgeStatus.connected;
    final asked = state.activity.isNotEmpty;

    // ── 단계 상태(실제 신호로 판단) ──
    final showPermission = _permission != null;
    final permissionState = switch (_permission) {
      'granted' => _StepState.done,
      'denied' => _StepState.error,
      _ => connected ? _StepState.done : _StepState.todo,
    };
    final steps = <AgentStep>[if (showPermission) AgentStep.permission, AgentStep.add, AgentStep.connect, AgentStep.ask];
    bool doneOf(AgentStep s) => switch (s) {
      AgentStep.permission => permissionState == _StepState.done,
      AgentStep.add => connected || asked,
      AgentStep.connect => connected,
      AgentStep.ask => asked,
    };
    // 권한은 연결을 시도할 때 브라우저가 묻습니다. 막혔을 때만 앞을 가로막습니다.
    bool blocks(AgentStep s) => !doneOf(s) && (s != AgentStep.permission || permissionState == _StepState.error);
    final current = steps.firstWhere(blocks, orElse: () => AgentStep.ask);
    final allDone = steps.every(doneOf);
    _watchStuck(allDone ? AgentStep.ask : current);
    _StepState stateOf(AgentStep s) {
      if (s == AgentStep.permission && permissionState == _StepState.error) return _StepState.error;
      if (doneOf(s)) return _StepState.done;
      return s == current ? _StepState.active : _StepState.todo;
    }

    // ── 단계별 내용 ──
    Widget appButton({required String id, required IconData icon, required String label, required VoidCallback onPressed, required String hint}) {
      final waiting = _pressed == id && !connected;
      final primary = id == 'claude';
      final child = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(waiting ? Icons.hourglass_top_rounded : icon, size: 18),
          const SizedBox(width: 8),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      );
      return SizedBox(
        width: 200,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            primary
                ? FilledButton(key: ValueKey('agent-add-$id'), onPressed: onPressed, child: child)
                : FilledButton.tonal(key: ValueKey('agent-add-$id'), onPressed: onPressed, child: child),
            const SizedBox(height: 4),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                waiting ? l.agent_pressedHint : hint,
                key: ValueKey('$id-$waiting'),
                style: waiting ? note?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w600) : note,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
    }

    final setupAllButton = FilledButton.icon(
      key: const ValueKey('agent-desktop-setup'),
      icon: _busy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.travel_explore_rounded),
      label: Text(_busy ? l.agent_desktopScanning : (connected ? l.agent_otherButton : l.agent_desktopButton)),
      onPressed: _busy ? null : () => _runSetup(setup, install),
    );
    final setupAllResults = <Widget>[
      if (_hasNode == false) ...[const SizedBox(height: 8), Text(l.agent_desktopNoNode, key: const ValueKey('agent-desktop-no-node'), style: note)],
      if (_results != null) _SetupResults(results: _results!),
    ];

    final appButtons = Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        appButton(
          id: 'claude',
          icon: Icons.auto_awesome_outlined,
          label: l.agent_addTo('Claude'),
          onPressed: () => _addClaude(setup, install),
          hint: l.agent_addClaudeHint,
        ),
        appButton(
          id: 'cursor',
          icon: Icons.code_rounded,
          label: l.agent_addTo('Cursor'),
          onPressed: () => _addVia('cursor', install.cursorDeepLink),
          hint: l.agent_addAppHint,
        ),
        appButton(
          id: 'copilot',
          icon: Icons.code_rounded,
          label: l.agent_addTo('VS Code'),
          onPressed: () => _addVia('copilot', install.vscodeDeepLink),
          hint: l.agent_addCopilotHint,
        ),
      ],
    );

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

    Widget help(List<String> lines) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          key: const ValueKey('agent-trouble'),
          style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
          onPressed: () => setState(() => _help = !_help),
          icon: Icon(_help ? Icons.expand_less_rounded : Icons.help_outline_rounded, size: 18),
          label: Text(l.agent_troubleTitle),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          alignment: Alignment.topLeft,
          child: _help
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final t in lines)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text('• $t', style: note),
                      ),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );

    String summary(AgentStep s) => switch (s) {
      AgentStep.permission => switch (permissionState) {
        _StepState.error => l.agent_stepPermissionDenied,
        _StepState.done => l.agent_stepPermissionDone,
        _ => l.agent_stepPermissionAsk,
      },
      AgentStep.add => doneOf(s) ? l.agent_stepAddDone : (_pressed != null ? l.agent_stepAddPressed : l.agent_stepAddTodo),
      AgentStep.connect => switch (state.status) {
        AgentBridgeStatus.connected => state.client.isEmpty ? l.agent_statusConnectedUnknown : l.agent_statusConnected(agentAppName(state.client)),
        AgentBridgeStatus.off => l.agent_heroOff,
        AgentBridgeStatus.replaced => l.agent_statusReplaced,
        _ => l.agent_stepConnectWaiting,
      },
      AgentStep.ask => asked ? l.agent_stepAskDone : l.agent_stepAskTodo,
    };

    String title(AgentStep s) => switch (s) {
      AgentStep.permission => l.agent_stepPermission,
      AgentStep.add => l.agent_stepAdd,
      AgentStep.connect => l.agent_stepConnect,
      AgentStep.ask => l.agent_stepAsk,
    };

    List<Widget> body(AgentStep s) => switch (s) {
      AgentStep.permission => [
        Text(permissionState == _StepState.error ? l.agent_permissionDeniedHow : l.agent_permissionHint, style: note),
        if (permissionState == _StepState.error) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: _readPermission, icon: const Icon(Icons.refresh_rounded, size: 18), label: Text(l.agent_checkAgain)),
        ],
      ],
      AgentStep.add => [
        if (setup != null) ...[
          Text(l.agent_desktopDesc, style: note),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerLeft, child: setupAllButton),
          ...setupAllResults,
          const SizedBox(height: 16),
          Text(l.agent_addEachTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
        ] else ...[
          Text(l.agent_addDescWeb, style: note),
          const SizedBox(height: 12),
        ],
        appButtons,
        const SizedBox(height: 8),
        _nodeNote(context),
        // 추가는 앱이 켜져 도우미가 뜰 때 함께 확인됩니다(웹은 그 전에는 알 수 없음).
        if (_pressed != null && state.status == AgentBridgeStatus.searching) ...[
          const SizedBox(height: 4),
          Row(
            key: const ValueKey('agent-waiting'),
            children: [
              SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.primary)),
              const SizedBox(width: 8),
              Expanded(child: Text(l.agent_heroWaitingDesc, style: note)),
            ],
          ),
        ],
        help([l.agent_trouble1, l.agent_trouble2, l.agent_permissionHint, l.agent_trouble3]),
        terminal,
      ],
      AgentStep.connect => [
        if (state.status == AgentBridgeStatus.off)
          Text(l.agent_heroOffDesc, style: note)
        else if (state.status == AgentBridgeStatus.replaced) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonal(onPressed: controller.reconnect, child: Text(l.agent_takeBack)),
          ),
        ] else
          Text(l.agent_heroWaitingDesc, style: note),
      ],
      AgentStep.ask => [Text(l.agent_reviewHint, style: note), const SizedBox(height: 8), _CopyBox(key: const ValueKey('agent-prompt'), text: prompt)],
    };

    // 다른 탭이 연결을 가져갔으면 연결 단계를 펼쳐 되찾기 버튼을 보여 줍니다.
    final focus = state.status == AgentBridgeStatus.replaced ? AgentStep.connect : current;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        _ProgressHeader(
          done: steps.where(doneOf).length,
          total: steps.length,
          title: allDone ? l.agent_allDone : title(focus),
          trailing: state.enabled
              ? TextButton(onPressed: () => controller.setEnabled(false), child: Text(l.agent_turnOff))
              : FilledButton(key: const ValueKey('agent-turn-on'), onPressed: () => controller.setEnabled(true), child: Text(l.agent_turnOn)),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < steps.length; i++)
          _StepTile(
            key: ValueKey('agent-step-${steps[i].name}'),
            id: steps[i].name,
            index: i + 1,
            title: title(steps[i]),
            summary: summary(steps[i]),
            state: stateOf(steps[i]),
            expanded: steps[i] == focus || (allDone && steps[i] == AgentStep.ask),
            last: i == steps.length - 1,
            children: body(steps[i]),
          ),
        // 연결된 뒤: 다른 앱도 추가
        if (connected) ...[
          const SizedBox(height: 16),
          if (setup != null || state.canSetupOtherApps) ...[
            _SectionTitle(l.agent_otherTitle, subtitle: setup != null ? l.agent_desktopDesc : l.agent_otherDesc),
            Align(alignment: Alignment.centerLeft, child: setupAllButton),
            ...setupAllResults,
            const SizedBox(height: 8),
          ],
          expander(
            id: 'agent-add-each',
            title: l.agent_addEachTitle,
            subtitle: l.agent_addEachDesc,
            children: [appButtons, const SizedBox(height: 8), _nodeNote(context), terminal],
          ),
        ],
        if (state.activity.isNotEmpty) ...[const SizedBox(height: 20), _ActivityList(state: state)],
        const SizedBox(height: 24),
        _disconnectSection(setup, state, install),
        const SizedBox(height: 20),
        if (!connected) ...[Text(l.agent_noAgentHint, key: const ValueKey('agent-no-agent'), style: note), const SizedBox(height: 8)],
        Text(l.agent_intro, style: note),
      ],
    );
  }

  /// 연결 해제: 데스크톱은 직접, 웹은 연결된 도우미(1.6.0+)가. 둘 다 안 되면 터미널 명령.
  Widget _disconnectSection(AgentSetup? setup, AgentBridgeState state, AgentInstall install) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final note = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final canRemove = setup != null || state.canRemoveFromApps;
    final error = theme.colorScheme.error;
    return Column(
      key: const ValueKey('agent-disconnect-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle(l.agent_disconnectTitle, subtitle: l.agent_disconnectDesc),
        if (canRemove)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const ValueKey('agent-disconnect'),
              style: OutlinedButton.styleFrom(
                foregroundColor: error,
                side: BorderSide(color: error.withValues(alpha: 0.5)),
              ),
              icon: _removing
                  ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: error))
                  : const Icon(Icons.link_off_rounded),
              label: Text(l.agent_disconnectButton),
              onPressed: _removing ? null : () => _disconnect(setup),
            ),
          ),
        if (_removeResults != null) _RemoveResults(results: _removeResults!),
        // 방금 해제했으면 결과만 보여 줍니다(연결이 꺼져 버튼이 사라져도 명령 안내는 띄우지 않음).
        if ((!canRemove && _removeResults == null) || _removeFailed) ...[
          if (canRemove) const SizedBox(height: 8),
          Text(_removeFailed ? l.agent_disconnectFailed : l.agent_disconnectManual, key: const ValueKey('agent-disconnect-manual'), style: note),
          const SizedBox(height: 8),
          _CopyBox(key: const ValueKey('agent-remove-command'), text: install.removeCommand),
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

  static Future<void> _open(String url) => _launch(Uri.parse(url), '_blank');

  /// 앱 딥링크는 같은 창에서 엽니다(브라우저가 "앱 열기"를 묻습니다).
  static Future<void> _openUri(Uri uri) => _launch(uri, '_self');

  /// 앱이 없어 열지 못해도 화면은 그대로 둡니다.
  static Future<void> _launch(Uri uri, String window) async {
    try {
      await launchUrl(uri, webOnlyWindowName: window);
    } catch (e) {
      debugPrint('⚠️ open $uri failed: $e');
    }
  }
}

/// 맨 위 진행 막대: "2/4 · 앱과 연결".
class _ProgressHeader extends StatelessWidget {
  final int done;
  final int total;
  final String title;
  final Widget? trailing;
  const _ProgressHeader({required this.done, required this.total, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ok = StatusColors.of(context).complete;
    final finished = done == total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              '$done/$total',
              key: const ValueKey('agent-progress'),
              style: theme.textTheme.labelLarge?.copyWith(color: finished ? ok : theme.colorScheme.primary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(
                  title,
                  key: ValueKey(title),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 8),
        TweenAnimationBuilder<double>(
          tween: Tween(end: total == 0 ? 0 : done / total),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (_, v, _) => ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: v, minHeight: 6, color: finished ? ok : null),
          ),
        ),
      ],
    );
  }
}

/// 단계 한 줄: 왼쪽 표시(번호·진행 중·체크·오류)와 잇는 선, 지금 단계만 내용을 펼칩니다.
class _StepTile extends StatelessWidget {
  final String id;
  final int index;
  final String title;
  final String summary;
  final _StepState state;
  final bool expanded;
  final bool last;
  final List<Widget> children;
  const _StepTile({
    super.key,
    required this.id,
    required this.index,
    required this.title,
    required this.summary,
    required this.state,
    required this.expanded,
    required this.last,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ok = StatusColors.of(context).complete;
    final color = switch (state) {
      _StepState.done => ok,
      _StepState.active => scheme.primary,
      _StepState.error => scheme.error,
      _StepState.todo => scheme.outline,
    };
    final indicator = AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      transitionBuilder: (child, a) => ScaleTransition(
        scale: CurvedAnimation(parent: a, curve: Curves.elasticOut, reverseCurve: Curves.easeIn),
        child: child,
      ),
      child: switch (state) {
        _StepState.done => _Dot(
          key: ValueKey('agent-step-$id-done'),
          color: ok,
          filled: true,
          child: const Icon(Icons.check_rounded, size: 18, color: Colors.white),
        ),
        _StepState.error => _Dot(
          key: ValueKey('agent-step-$id-error'),
          color: scheme.error,
          filled: true,
          child: const Icon(Icons.priority_high_rounded, size: 18, color: Colors.white),
        ),
        _StepState.active => _Pulse(key: ValueKey('agent-step-$id-active'), color: scheme.primary, label: '$index'),
        _StepState.todo => _Dot(
          key: ValueKey('agent-step-$id-todo'),
          color: scheme.outline,
          filled: false,
          child: Text('$index', style: theme.textTheme.labelMedium),
        ),
      },
    );
    final content = Padding(
      padding: EdgeInsets.only(left: 44, bottom: last ? 0 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 5),
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: expanded ? FontWeight.w700 : FontWeight.w500,
              color: state == _StepState.todo ? scheme.onSurfaceVariant : null,
            ),
          ),
          const SizedBox(height: 2),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              summary,
              key: ValueKey('agent-step-$id-summary-$summary'),
              style: theme.textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topLeft,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
    // 왼쪽 선은 내용 높이만큼(내용이 Stack 크기를 정함).
    return Stack(
      children: [
        if (!last)
          Positioned(
            left: 15,
            top: 36,
            bottom: 4,
            child: AnimatedContainer(duration: const Duration(milliseconds: 450), width: 2, color: state == _StepState.done ? ok : scheme.outlineVariant),
          ),
        content,
        Positioned(
          left: 0,
          top: 0,
          child: SizedBox.square(dimension: 32, child: Center(child: indicator)),
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  final bool filled;
  final Widget child;
  const _Dot({super.key, required this.color, required this.filled, required this.child});

  @override
  Widget build(BuildContext context) => Container(
    width: 28,
    height: 28,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: filled ? color : null,
      border: filled ? null : Border.all(color: color, width: 1.5),
    ),
    child: child,
  );
}

/// 지금 단계: 번호 둘레가 은은하게 퍼집니다.
class _Pulse extends StatefulWidget {
  final Color color;
  final String label;
  const _Pulse({super.key, required this.color, required this.label});

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final t = Curves.easeOut.transform(_c.value);
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 28 + 8 * t,
              height: 28 + 8 * t,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: 0.28 * (1 - t)),
              ),
            ),
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color),
              child: Text(widget.label, style: style),
            ),
          ],
        );
      },
    );
  }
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

/// 연결 해제 결과
class _RemoveResults extends StatelessWidget {
  final List<AgentSetupResult> results;
  const _RemoveResults({required this.results});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final found = results.where((r) => r.status != AgentSetupStatus.notFound).toList();
    final removed = [
      for (final r in found)
        if (r.status == AgentSetupStatus.removed) _appLabel(r),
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
                  r.removedOk
                      ? Icons.check_circle_rounded
                      : (r.status == AgentSetupStatus.extension ? Icons.info_outline_rounded : Icons.error_outline_rounded),
                  color: r.removedOk
                      ? theme.colorScheme.primary
                      : (r.status == AgentSetupStatus.extension ? theme.colorScheme.tertiary : theme.colorScheme.error),
                ),
                title: Text(_appLabel(r)),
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

String _appLabel(AgentSetupResult r) => switch (r.id) {
  'claude-desktop' => 'Claude',
  'claude-code' => 'Claude Code',
  'cursor' => 'Cursor',
  'vscode' => 'VS Code (GitHub Copilot)',
  'codex' => 'Codex',
  _ => r.name,
};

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

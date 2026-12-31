// lib/src/features/agent/presentation/agent_connect_page.dart
//
// AI 에이전트 연결 화면: 연결 켜기 → 에이전트 앱에 한 번 추가 → 에이전트에게 부탁하기.
import 'dart:async';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/widgets/rail_small_item.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../project/project.dart';
import '../domain/agent_app_names.dart';
import '../domain/agent_install.dart';
import '../domain/agent_progress.dart';
import '../application/agent_bridge_provider.dart';
import '../data/agent_setup.dart';
import 'widgets/agent_activity_list.dart';
import 'widgets/agent_common_widgets.dart';
import 'widgets/agent_disconnect_section.dart';
import 'widgets/agent_manual_setup.dart';
import 'widgets/agent_setup_results.dart';
import 'widgets/agent_step_widgets.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

export '../domain/agent_app_names.dart' show agentAppName;
export '../domain/agent_progress.dart' show AgentStep;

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
        backgroundColor: context.tones.success,
        child: Icon(connected ? Icons.smart_toy_rounded : Icons.smart_toy_outlined),
      ),
      onPressed: () => showAgentConnectDialog(context),
    );
  }
}

/// 사이드 메뉴용 작은 항목(연결되면 초록 점). 지원하지 않는 환경에서는 숨깁니다.
class AgentRailItem extends ConsumerWidget {
  const AgentRailItem({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(agentBridgeProvider.select((s) => s.status));
    if (status == AgentBridgeStatus.unsupported) return const SizedBox.shrink();
    final connected = status == AgentBridgeStatus.connected;
    return RailSmallItem(
      key: const Key('rail-agent'),
      icon: Badge(
        isLabelVisible: connected,
        smallSize: 8,
        backgroundColor: context.tones.success,
        child: Icon(connected ? Icons.smart_toy_rounded : Icons.smart_toy_outlined, size: 20),
      ),
      label: context.l10n.nav_agent,
      tooltip: context.l10n.agent_title,
      onTap: () => showAgentConnectDialog(context),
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
  // 이 PC의 앱 전부에 등록(데스크톱은 직접, 웹은 연결된 도우미가)
  bool _busy = false;
  bool? _hasNode;
  List<AgentSetupResult>? _results;

  /// 앱에 추가 버튼을 누름(앱에서 확인을 기다리는 중)
  String? _pressed;

  /// 브라우저 로컬 네트워크 권한(null = 알 수 없음)
  String? _permission;
  Timer? _permissionTimer;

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

  Future<void> _addClaude(AgentSetup? setup, AgentInstall install) async {
    setState(() => _pressed = 'claude');
    if (setup == null) return openAgentLink(install.mcpbUrl);
    final ok = await setup.openClaudeExtension(install.mcpbUrl);
    if (!ok) await openAgentLink(install.mcpbUrl); // 열지 못하면 브라우저로 받기
  }

  Future<void> _addVia(String id, Uri link) async {
    setState(() => _pressed = id);
    await openAgentAppLink(link);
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
    final question = firstProject == null ? l.agent_exampleQuestionAny : l.agent_exampleQuestion(firstProject);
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
    final progress = AgentProgress(permission: _permission, connected: connected, asked: asked);
    final steps = progress.steps;
    final permissionState = progress.permissionState;
    final current = progress.current;
    final allDone = progress.allDone;
    final doneOf = progress.isDone;
    final stateOf = progress.stateOf;
    _watchStuck(allDone ? AgentStep.ask : current);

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
      if (_results != null) AgentSetupResults(results: _results!),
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

    final terminal = AgentManualSetup(install: install);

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
        AgentStepState.error => l.agent_stepPermissionDenied,
        AgentStepState.done => l.agent_stepPermissionDone,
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
        Text(permissionState == AgentStepState.error ? l.agent_permissionDeniedHow : l.agent_permissionHint, style: note),
        if (permissionState == AgentStepState.error) ...[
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
        const AgentNodeNote(),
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
      AgentStep.ask => [
        Text(l.agent_reviewHint, style: note),
        const SizedBox(height: 8),
        AgentCopyBox(key: const ValueKey('agent-prompt'), text: prompt),
        const SizedBox(height: 12),
        Text(l.agent_askHint, style: note),
        const SizedBox(height: 8),
        AgentCopyBox(key: const ValueKey('agent-question'), text: question),
      ],
    };

    // 다른 탭이 연결을 가져갔으면 연결 단계를 펼쳐 되찾기 버튼을 보여 줍니다.
    final focus = state.status == AgentBridgeStatus.replaced ? AgentStep.connect : current;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        AgentProgressHeader(
          done: progress.doneCount,
          total: steps.length,
          title: allDone ? l.agent_allDone : title(focus),
          trailing: state.enabled
              ? TextButton(onPressed: () => controller.setEnabled(false), child: Text(l.agent_turnOff))
              : FilledButton(key: const ValueKey('agent-turn-on'), onPressed: () => controller.setEnabled(true), child: Text(l.agent_turnOn)),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < steps.length; i++)
          AgentStepTile(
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
            AgentSectionTitle(l.agent_otherTitle, subtitle: setup != null ? l.agent_desktopDesc : l.agent_otherDesc),
            Align(alignment: Alignment.centerLeft, child: setupAllButton),
            ...setupAllResults,
            const SizedBox(height: 8),
          ],
          AgentExpander(
            id: 'agent-add-each',
            title: l.agent_addEachTitle,
            subtitle: l.agent_addEachDesc,
            children: [appButtons, const SizedBox(height: 8), const AgentNodeNote(), terminal],
          ),
        ],
        if (state.activity.isNotEmpty) ...[const SizedBox(height: 20), AgentActivityList(state: state)],
        const SizedBox(height: 24),
        AgentDisconnectSection(
          // 위쪽 단계가 바뀌어 자리가 옮겨져도 해제 결과를 잃지 않게
          key: const ValueKey('agent-disconnect-section'),
          onDisconnected: () => setState(() {
            _results = null;
            _pressed = null;
          }),
        ),
        const SizedBox(height: 20),
        if (!connected) ...[Text(l.agent_noAgentHint, key: const ValueKey('agent-no-agent'), style: note), const SizedBox(height: 8)],
        Text(l.agent_intro, style: note),
      ],
    );
  }
}

// lib/src/features/agent/application/agent_bridge_provider.dart
//
// "에이전트 연결"을 켜 두면 이 탭이 내 PC의 브릿지를 찾아 붙고, 에이전트의 도구 호출을 처리합니다.
// - 켜기/끄기는 기기에 저장되어 다음에 열 때도 유지됩니다.
// - 브릿지는 에이전트 앱(Claude Desktop·Cursor 등)이 켜질 때 함께 뜨므로, 꺼져 있으면 몇 초마다 다시 찾습니다.
import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';

import '../../../infra/infra_providers.dart';
import '../../label/label.dart';

import '../../activity/activity.dart';
import '../../project/project.dart';
import '../../review/review.dart';
import '../data/agent_bridge_transport.dart';
import '../domain/how_to.dart';
import 'agent_proposals.dart';
import 'agent_tool_handler.dart';

enum AgentBridgeStatus {
  /// 연결 꺼 둠
  off,

  /// 이 플랫폼은 지원 안 함(웹만)
  unsupported,

  /// 브릿지를 찾는 중(에이전트 앱이 꺼져 있거나 아직 설치 안 됨)
  searching,

  connected,

  /// 다른 탭이 연결을 가져감
  replaced,
}

/// 에이전트가 한 일 한 줄.
class AgentActivity {
  final DateTime at;
  final String tool;
  final bool ok;

  /// 오류 문장 또는 짧은 요약
  final String detail;

  /// 부탁한 에이전트 앱(MCP clientInfo.name). 앱을 여러 개 연결하면 누가 했는지 보여 줍니다.
  final String agent;

  const AgentActivity({required this.at, required this.tool, required this.ok, this.detail = '', this.agent = ''});
}

class AgentBridgeState {
  final bool enabled;
  final AgentBridgeStatus status;

  /// 연결된 에이전트 앱 이름(MCP clientInfo.name)
  final String client;
  final List<AgentActivity> activity;

  /// 연결된 브릿지가 할 수 있는 일(BridgeHello.features)
  final List<String> features;

  const AgentBridgeState({required this.enabled, required this.status, this.client = '', this.activity = const [], this.features = const []});

  /// 연결된 브릿지에게 다른 앱 등록을 부탁할 수 있는지
  bool get canSetupOtherApps => status == AgentBridgeStatus.connected && features.contains('setup');

  /// 연결된 브릿지가 연결 해제(`/remove`, 1.6.0+)를 할 수 있는지
  bool get canRemoveFromApps => status == AgentBridgeStatus.connected && features.contains('remove');

  AgentBridgeState copyWith({bool? enabled, AgentBridgeStatus? status, String? client, List<AgentActivity>? activity, List<String>? features}) =>
      AgentBridgeState(
        enabled: enabled ?? this.enabled,
        status: status ?? this.status,
        client: client ?? this.client,
        activity: activity ?? this.activity,
        features: features ?? this.features,
      );
}

final agentBridgeTransportProvider = Provider<AgentBridgeTransport>((ref) => createAgentBridgeTransport());

/// 사용법 검색 자료(assets/help/how_to.json). 처음 쓸 때 한 번 읽습니다.
final howToIndexProvider = FutureProvider<HowToIndex>((ref) async => HowToIndex.fromJson(await rootBundle.loadString('assets/help/how_to.json')));

final agentToolHandlerProvider = Provider<AgentToolHandler>((ref) {
  final transport = ref.watch(agentBridgeTransportProvider);
  return AgentToolHandler(
    projects: () => ref.read(projectListProvider.future),
    labels: ref.watch(labelUseCasesProvider),
    readBytes: (info) => ref.read(storageHelperProvider).readDataBytes(info),
    downscale: (bytes, mime) => transport.downscaleImage(bytes, mime),
    markReview: (projectId, marks) => ref.read(projectListProvider.notifier).setReviewMarks(projectId, marks),
    collab: (project, progress) => readCollabReview(ref, project, progress: progress),
    activity: (projectId) async => (await ref.read(activityLogProvider).load(projectId, months: 2)).events,
    howTo: () => ref.read(howToIndexProvider.future),
    proposals: AgentProposalSink(ref),
    onLabelsChanged: (projectId) {
      // 작업자는 사람이 아니라 연결된 에이전트로 남깁니다.
      ref.read(activityLogProvider).record(projectId, ActivityEvent.create(actor: ActivityActor.agent, type: ActivityType.agentLabeled));
      ref.invalidate(projectSummaryProvider(projectId));
      ref.invalidate(reviewLabelsProvider(projectId));
    },
  );
});

class AgentBridgeController extends Notifier<AgentBridgeState> {
  static const prefKey = 'agent_bridge_enabled';
  static const maxActivity = 50;

  /// 브릿지를 다시 찾는 간격
  @visibleForTesting
  static Duration retryInterval = const Duration(seconds: 3);

  Timer? _retry;
  StreamSubscription<BridgeEvent>? _sub;
  int? _port;

  /// 연결을 새로 시작할 때마다 바뀜(늦게 끝난 이전 시도 무시)
  int _generation = 0;

  AgentBridgeTransport get _transport => ref.read(agentBridgeTransportProvider);

  @override
  AgentBridgeState build() {
    ref.onDispose(_stop);
    final transport = ref.watch(agentBridgeTransportProvider);
    if (!transport.supported) return const AgentBridgeState(enabled: false, status: AgentBridgeStatus.unsupported);
    final enabled = ref.read(sharedPreferencesProvider).getBool(prefKey) ?? false;
    if (enabled) Future.microtask(_start);
    return AgentBridgeState(enabled: enabled, status: enabled ? AgentBridgeStatus.searching : AgentBridgeStatus.off);
  }

  Future<void> setEnabled(bool enabled) async {
    if (state.status == AgentBridgeStatus.unsupported) return;
    await ref.read(sharedPreferencesProvider).setBool(prefKey, enabled);
    if (enabled) {
      state = state.copyWith(enabled: true, status: AgentBridgeStatus.searching);
      _start();
    } else {
      _stop();
      state = state.copyWith(enabled: false, status: AgentBridgeStatus.off, client: '');
    }
  }

  /// 사용자가 아직 켜고 끈 적이 없으면 연결을 켭니다(연결 화면을 열었을 때).
  Future<void> enableIfUndecided() async {
    if (state.status == AgentBridgeStatus.unsupported || state.enabled) return;
    if (ref.read(sharedPreferencesProvider).containsKey(prefKey)) return;
    await setEnabled(true);
  }

  /// 다른 탭에 빼앗긴 연결을 이 탭으로 다시 가져옵니다.
  void reconnect() {
    if (!state.enabled) return;
    state = state.copyWith(status: AgentBridgeStatus.searching);
    _start();
  }

  void clearActivity() => state = state.copyWith(activity: const []);

  /// 연결된 브릿지에게 이 PC의 다른 에이전트 앱에도 등록해 달라고 합니다. 실패하면 null.
  Future<Map<String, dynamic>?> setupOtherApps() async {
    final port = _port;
    if (port == null || !state.canSetupOtherApps) return null;
    return _transport.setupOtherApps(port);
  }

  /// 연결 해제(웹): 연결된 브릿지에게 이 PC의 에이전트 앱에서 등록을 빼 달라고 합니다. 실패하면 null.
  Future<Map<String, dynamic>?> removeFromApps() async {
    final port = _port;
    if (port == null || !state.canRemoveFromApps) return null;
    return _transport.removeFromApps(port);
  }

  void _start() {
    _stop();
    final gen = ++_generation;
    unawaited(_probe(gen));
  }

  void _stop() {
    _generation++;
    _retry?.cancel();
    _retry = null;
    _sub?.cancel();
    _sub = null;
    _port = null;
    try {
      _transport.close();
    } catch (_) {}
  }

  Future<void> _probe(int gen) async {
    final hello = await _transport.probe();
    if (gen != _generation || !state.enabled) return;
    if (hello == null) {
      state = state.copyWith(status: AgentBridgeStatus.searching, client: '');
      _retry = Timer(retryInterval, () => _probe(gen));
      return;
    }
    _port = hello.port;
    state = state.copyWith(status: AgentBridgeStatus.connected, client: hello.client, features: hello.features);
    _sub = _transport.listen(hello.port).listen((e) => _onEvent(gen, e), onDone: () => _onDone(gen));
  }

  void _onDone(int gen) {
    if (gen != _generation || !state.enabled) return;
    _sub = null;
    if (state.status == AgentBridgeStatus.replaced) return;
    state = state.copyWith(status: AgentBridgeStatus.searching, client: '');
    _retry = Timer(retryInterval, () => _probe(gen));
  }

  Future<void> _onEvent(int gen, BridgeEvent e) async {
    if (gen != _generation) return;
    switch (e) {
      case BridgeClient(:final client):
        state = state.copyWith(client: client);
      case BridgeReplaced():
        state = state.copyWith(status: AgentBridgeStatus.replaced, client: '');
      case BridgeCall():
        await _handle(e);
    }
  }

  Future<void> _handle(BridgeCall call) async {
    final port = _port;
    final agent = call.client.isNotEmpty ? call.client : state.client;
    final result = await ref.read(agentToolHandlerProvider).call(call.tool, call.args, agentName: agent);
    final isError = result['isError'] == true;
    _log(AgentActivity(at: DateTime.now(), tool: call.tool, ok: !isError, detail: isError ? _firstText(result) : _summary(call), agent: agent));
    if (port == null) return;
    try {
      await _transport.respond(port, call.id, result);
    } catch (e) {
      debugPrint('⚠️ agent bridge respond failed: $e');
    }
  }

  void _log(AgentActivity a) {
    final next = [a, ...state.activity];
    state = state.copyWith(activity: next.length > maxActivity ? next.sublist(0, maxActivity) : next);
  }

  static String _firstText(Map<String, dynamic> result) {
    final c = result['content'];
    return c is List && c.isNotEmpty && c.first is Map ? '${(c.first as Map)['text'] ?? ''}' : '';
  }

  static String _summary(BridgeCall call) {
    final labels = call.args['labels'];
    if (call.tool == 'set_labels' && labels is List) return '${labels.length}';
    return '${call.args['item_id'] ?? ''}';
  }
}

final agentBridgeProvider = NotifierProvider<AgentBridgeController, AgentBridgeState>(AgentBridgeController.new);

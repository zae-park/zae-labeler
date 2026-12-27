// lib/src/features/agent/application/agent_proposals.dart
//
// PC 에이전트의 제안(propose_action): 앱 화면에 카드로 보이고, 사용자가 실행을 눌러야 바뀝니다.
// 에이전트는 proposal_status로 사용자가 실행했는지 확인합니다.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/project/project_model.dart';
import '../../project/project.dart';
import 'agent_tool_handler.dart' show ProposalSink;
import '../../review/review.dart';

@immutable
class AgentProposal {
  final AiAction action;
  final String projectId;
  final String projectName;

  /// 제안한 에이전트 앱 이름
  final String agent;
  final DateTime at;

  const AgentProposal({required this.action, required this.projectId, required this.projectName, this.agent = '', required this.at});

  int get id => action.id;
  AgentProposal withState(AiActionState s) => AgentProposal(action: action.withState(s), projectId: projectId, projectName: projectName, agent: agent, at: at);
}

/// 화면에 남겨 둘 최대 제안 수(오래된 것부터 지움)
const agentProposalMax = 20;

class AgentProposals extends Notifier<List<AgentProposal>> {
  var _next = 1;

  @override
  List<AgentProposal> build() => const [];

  /// 기다리는 제안
  List<AgentProposal> get pending => [
    for (final p in state)
      if (p.action.state == AiActionState.pending) p,
  ];

  int nextId() => _next++;

  void add(AgentProposal p) {
    final list = [...state, p];
    state = list.length > agentProposalMax ? list.sublist(list.length - agentProposalMax) : list;
  }

  AgentProposal? find(int id) => state.where((p) => p.id == id).firstOrNull;

  void _set(int id, AiActionState s) => state = [for (final p in state) p.id == id ? p.withState(s) : p];

  /// 사용자가 실행을 눌렀을 때. 검수 표시는 여기서 저장하고, 화면을 여는 동작은 완료로만 남깁니다.
  Future<bool> confirm(int id) async {
    final p = find(id);
    if (p == null || p.action.state != AiActionState.pending) return false;
    if (!p.action.isReview) {
      _set(id, AiActionState.done);
      return true;
    }
    try {
      await ref.read(projectListProvider.notifier).setReviewMarks(p.projectId, p.action.marks);
      ref.invalidate(reviewLabelsProvider(p.projectId));
      _set(id, AiActionState.done);
      return true;
    } catch (e) {
      debugPrint('⚠️ [AgentProposal] $e');
      _set(id, AiActionState.failed);
      return false;
    }
  }

  void dismiss(int id) {
    if (find(id)?.action.state == AiActionState.pending) _set(id, AiActionState.dismissed);
  }

  /// 다 처리한 카드는 화면에서 치웁니다.
  void clearHandled() => state = [
    for (final p in state)
      if (p.action.state == AiActionState.pending) p,
  ];
}

final agentProposalsProvider = NotifierProvider<AgentProposals, List<AgentProposal>>(AgentProposals.new);

/// 도구 처리기가 제안을 넣는 곳
class AgentProposalSink implements ProposalSink {
  final Ref ref;
  AgentProposalSink(this.ref);

  AgentProposals get _n => ref.read(agentProposalsProvider.notifier);

  @override
  int nextId() => _n.nextId();

  @override
  void add(Project project, AiAction action, String agentName) =>
      _n.add(AgentProposal(action: action, projectId: project.id, projectName: project.name, agent: agentName, at: DateTime.now()));

  @override
  AiActionState? stateOf(int id) => _n.find(id)?.action.state;
}

// lib/src/features/agent/domain/agent_progress.dart
//
// 연결 화면의 단계 판단(화면과 분리한 순수 계산). 실제 신호(브라우저 권한, 연결 여부, 첫 부탁)로만 정합니다.

/// 연결 단계(웹은 브라우저 허용부터, 데스크톱은 앱에 추가부터).
enum AgentStep { permission, add, connect, ask }

/// 단계 하나의 상태
enum AgentStepState { todo, active, done, error }

class AgentProgress {
  /// 보여 줄 단계(권한을 알 수 없는 브라우저·데스크톱은 권한 단계 없음)
  final List<AgentStep> steps;

  /// 브라우저 로컬 네트워크 권한 단계의 상태
  final AgentStepState permissionState;

  /// 지금 할 단계(모두 끝났으면 부탁하기)
  final AgentStep current;

  final bool _connected;
  final bool _asked;

  /// [permission]: 'granted' | 'prompt' | 'denied' | null(알 수 없음)
  /// [connected]: 도우미와 연결됨, [asked]: 에이전트가 한 번이라도 부탁함
  factory AgentProgress({required String? permission, required bool connected, required bool asked}) {
    final permissionState = switch (permission) {
      'granted' => AgentStepState.done,
      'denied' => AgentStepState.error,
      _ => connected ? AgentStepState.done : AgentStepState.todo,
    };
    final steps = [if (permission != null) AgentStep.permission, AgentStep.add, AgentStep.connect, AgentStep.ask];
    final p = AgentProgress._(steps, permissionState, AgentStep.ask, connected, asked);
    // 권한은 연결을 시도할 때 브라우저가 묻습니다. 막혔을 때만 앞을 가로막습니다.
    bool blocks(AgentStep s) => !p.isDone(s) && (s != AgentStep.permission || permissionState == AgentStepState.error);
    return AgentProgress._(steps, permissionState, steps.firstWhere(blocks, orElse: () => AgentStep.ask), connected, asked);
  }

  const AgentProgress._(this.steps, this.permissionState, this.current, this._connected, this._asked);

  bool isDone(AgentStep s) => switch (s) {
    AgentStep.permission => permissionState == AgentStepState.done,
    AgentStep.add => _connected || _asked,
    AgentStep.connect => _connected,
    AgentStep.ask => _asked,
  };

  int get doneCount => steps.where(isDone).length;
  bool get allDone => steps.every(isDone);

  AgentStepState stateOf(AgentStep s) {
    if (s == AgentStep.permission && permissionState == AgentStepState.error) return AgentStepState.error;
    if (isDone(s)) return AgentStepState.done;
    return s == current ? AgentStepState.active : AgentStepState.todo;
  }
}

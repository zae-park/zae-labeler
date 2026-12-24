// test/features/agent/agent_progress_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/features/agent/domain/agent_progress.dart';

void main() {
  test('권한을 알 수 없으면 3단계, 처음엔 앱에 추가가 지금 단계', () {
    final p = AgentProgress(permission: null, connected: false, asked: false);
    expect(p.steps, [AgentStep.add, AgentStep.connect, AgentStep.ask]);
    expect(p.current, AgentStep.add);
    expect(p.stateOf(AgentStep.add), AgentStepState.active);
    expect(p.stateOf(AgentStep.connect), AgentStepState.todo);
    expect(p.doneCount, 0);
  });

  test('권한을 아직 묻지 않았으면 막지 않고, 막혔으면 첫 단계에서 멈춘다', () {
    final prompt = AgentProgress(permission: 'prompt', connected: false, asked: false);
    expect(prompt.steps.first, AgentStep.permission);
    expect(prompt.current, AgentStep.add);
    final denied = AgentProgress(permission: 'denied', connected: false, asked: false);
    expect(denied.current, AgentStep.permission);
    expect(denied.stateOf(AgentStep.permission), AgentStepState.error);
  });

  test('연결되면 권한·추가·연결이 끝나고, 첫 부탁이 오면 모두 끝난다', () {
    final c = AgentProgress(permission: 'prompt', connected: true, asked: false);
    expect(c.permissionState, AgentStepState.done);
    expect(c.current, AgentStep.ask);
    expect(c.doneCount, 3);
    expect(c.allDone, isFalse);
    final all = AgentProgress(permission: null, connected: false, asked: true);
    expect(all.isDone(AgentStep.add), isTrue, reason: '부탁이 왔으면 추가는 된 것');
    expect(AgentProgress(permission: 'granted', connected: true, asked: true).allDone, isTrue);
  });
}

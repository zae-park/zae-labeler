// lib/src/features/agent/setup/agent_setup.dart
//
// 데스크톱 앱에서 "에이전트 앱에 연결" 버튼 하나로, 이 PC에 설치된 에이전트 앱에 브릿지를 등록합니다.
// (브라우저는 PC 파일을 고칠 수 없어서 웹에서는 쓰지 않습니다. 브릿지의 `--setup`과 같은 동작입니다.)
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'agent_setup_stub.dart' if (dart.library.io) 'agent_setup_io.dart' as impl;

enum AgentSetupStatus {
  added,
  updated,

  /// Claude 확장으로 이미 연결돼 있음(설정 파일에는 넣지 않음)
  extension,
  notFound,
  failed,

  /// 연결 해제: 등록을 뺌
  removed,

  /// 연결 해제: 원래 등록돼 있지 않음
  notRegistered,
}

class AgentSetupResult {
  final String id;
  final String name;
  final AgentSetupStatus status;
  final String? error;
  const AgentSetupResult({required this.id, required this.name, required this.status, this.error});

  bool get ok => status == AgentSetupStatus.added || status == AgentSetupStatus.updated || status == AgentSetupStatus.extension;

  /// 연결 해제 결과로 문제없음(뺐거나 원래 없음). Claude 확장은 직접 지워야 해서 제외.
  bool get removedOk => status == AgentSetupStatus.removed || status == AgentSetupStatus.notRegistered;

  /// 브릿지 `/setup`·`/remove` 응답 한 줄(`status`: added·updated·extension·skipped·failed·removed·absent).
  factory AgentSetupResult.fromBridge(Map<String, dynamic> j) => AgentSetupResult(
    id: '${j['id'] ?? ''}',
    name: '${j['name'] ?? ''}',
    status: switch (j['status']) {
      'added' => AgentSetupStatus.added,
      'updated' => AgentSetupStatus.updated,
      'extension' => AgentSetupStatus.extension,
      'skipped' => AgentSetupStatus.notFound,
      'removed' => AgentSetupStatus.removed,
      'absent' => AgentSetupStatus.notRegistered,
      _ => AgentSetupStatus.failed,
    },
    error: j['error'] as String?,
  );
}

abstract class AgentSetup {
  /// Node.js(npx)가 있는지. 없으면 Claude 확장 말고는 등록해도 실행되지 않습니다.
  Future<bool> hasNode();

  /// 찾은 앱마다 등록합니다(설치 안 된 앱은 notFound). 고치기 전 원본은 `.bak`으로 남깁니다.
  Future<List<AgentSetupResult>> run({required String packageUrl, required String skillMarkdown});

  /// 연결 해제: 찾은 앱마다 zae-labeler 등록(과 Claude Code 스킬)을 뺍니다. 다른 설정은 그대로, 원본은 `.bak`.
  /// Claude 확장은 파일로 지울 수 없어 [AgentSetupStatus.extension]으로 알립니다(Claude 설정에서 제거).
  Future<List<AgentSetupResult>> remove();

  /// Claude 확장(.mcpb)을 받아 운영체제로 엽니다(Claude가 설치 창을 띄움). Node.js 없이 됩니다.
  Future<bool> openClaudeExtension(String mcpbUrl);
}

/// 이 플랫폼에서 쓸 수 있으면 설정 도구, 아니면 null(웹·모바일).
AgentSetup? createAgentSetup() => impl.createAgentSetup();

final agentSetupProvider = Provider<AgentSetup?>((ref) => createAgentSetup());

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
}

class AgentSetupResult {
  final String id;
  final String name;
  final AgentSetupStatus status;
  final String? error;
  const AgentSetupResult({required this.id, required this.name, required this.status, this.error});

  bool get ok => status == AgentSetupStatus.added || status == AgentSetupStatus.updated || status == AgentSetupStatus.extension;

  /// 브릿지 `/setup` 응답 한 줄(`status`: added·updated·extension·skipped·failed).
  factory AgentSetupResult.fromBridge(Map<String, dynamic> j) => AgentSetupResult(
    id: '${j['id'] ?? ''}',
    name: '${j['name'] ?? ''}',
    status: switch (j['status']) {
      'added' => AgentSetupStatus.added,
      'updated' => AgentSetupStatus.updated,
      'extension' => AgentSetupStatus.extension,
      'skipped' => AgentSetupStatus.notFound,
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

  /// Claude 확장(.mcpb)을 받아 운영체제로 엽니다(Claude가 설치 창을 띄움). Node.js 없이 됩니다.
  Future<bool> openClaudeExtension(String mcpbUrl);
}

/// 이 플랫폼에서 쓸 수 있으면 설정 도구, 아니면 null(웹·모바일).
AgentSetup? createAgentSetup() => impl.createAgentSetup();

final agentSetupProvider = Provider<AgentSetup?>((ref) => createAgentSetup());

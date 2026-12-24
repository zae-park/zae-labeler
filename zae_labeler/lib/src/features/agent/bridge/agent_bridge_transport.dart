// lib/src/features/agent/bridge/agent_bridge_transport.dart
//
// 이 브라우저 탭 ↔ 내 PC에서 도는 에이전트 브릿지(zae-labeler-agent) 연결.
//
// 브라우저는 들어오는 연결을 받을 수 없으므로, 탭이 먼저 127.0.0.1의 브릿지에 접속합니다.
//   GET  /hello   브릿지가 떠 있는지 확인(포트 47821~47830 중 첫 번째)
//   GET  /events  SSE. 에이전트가 도구를 부르면 `call` 이벤트로 받습니다.
//   POST /respond 도구 결과를 돌려줍니다.
// 데스크톱 앱은 dart:io로 같은 주소에 붙습니다(모바일은 지원 안 함).
import 'dart:async';
import 'dart:typed_data';

import 'agent_bridge_transport_stub.dart'
    if (dart.library.js_interop) 'agent_bridge_transport_web.dart'
    if (dart.library.io) 'agent_bridge_transport_io.dart'
    as impl;

/// 브릿지가 쓰는 포트 범위(브릿지 쪽과 같아야 함).
const int bridgeFirstPort = 47821;
const int bridgeLastPort = 47830;

/// `/hello` 응답.
class BridgeHello {
  final int port;
  final String version;

  /// 연결된 에이전트 앱 이름(MCP clientInfo.name, 예: "claude-ai", "cursor")
  final String client;

  /// 브릿지가 할 수 있는 일(예: 'setup' = 다른 앱에도 등록, 1.4.0부터)
  final List<String> features;

  const BridgeHello({required this.port, required this.version, required this.client, this.features = const []});

  static List<String> featuresOf(Object? raw) => raw is List ? [for (final f in raw) '$f'] : const [];
}

sealed class BridgeEvent {
  const BridgeEvent();
}

/// 에이전트가 도구를 불렀음.
class BridgeCall extends BridgeEvent {
  final String id;
  final String tool;
  final Map<String, dynamic> args;
  final String client;
  const BridgeCall({required this.id, required this.tool, required this.args, required this.client});
}

/// 다른 탭이 연결을 가져감. 이 탭은 다시 연결하지 않습니다.
class BridgeReplaced extends BridgeEvent {
  const BridgeReplaced();
}

/// 연결된 에이전트 이름이 바뀜(연결 직후 hello 포함).
class BridgeClient extends BridgeEvent {
  final String client;
  const BridgeClient(this.client);
}

abstract class AgentBridgeTransport {
  /// 이 플랫폼에서 쓸 수 있는지(PC 웹·데스크톱 앱).
  bool get supported;

  /// 포트 범위를 훑어 떠 있는 브릿지를 찾습니다. 없으면 null.
  Future<BridgeHello?> probe();

  /// 이벤트 스트림을 엽니다. 연결이 끊기면 스트림이 닫힙니다(done).
  Stream<BridgeEvent> listen(int port);

  /// 도구 결과(MCP CallToolResult)를 돌려줍니다.
  Future<void> respond(int port, String id, Map<String, dynamic> result);

  /// 브릿지에게 이 PC의 다른 에이전트 앱에도 등록해 달라고 합니다(`POST /setup`).
  /// 반환: `{node: bool, results: [{id, name, status}]}`. 실패하면 null.
  Future<Map<String, dynamic>?> setupOtherApps(int port);

  /// 연결 해제: 브릿지에게 이 PC의 에이전트 앱에서 zae-labeler 등록을 빼 달라고 합니다(`POST /remove`).
  /// 반환: `{results: [{id, name, status}]}`. 실패하면 null.
  Future<Map<String, dynamic>?> removeFromApps(int port);

  /// 브라우저의 "로컬 네트워크 접근" 권한: 'granted' | 'prompt' | 'denied'. 알 수 없으면(다른 브라우저·데스크톱) null.
  Future<String?> localNetworkPermission();

  /// 열린 이벤트 스트림을 닫습니다.
  void close();

  /// 이 사이트에서 내려받을 수 있는 파일 주소(예: `agent/zae-labeler.mcpb`).
  String assetUrl(String path);

  /// 에이전트에 보낼 이미지를 줄입니다(긴 변 [maxSide] 이하 JPEG). 줄일 수 없으면 원본.
  Future<(Uint8List, String)> downscaleImage(Uint8List bytes, String mimeType, {int maxSide = 1568});
}

AgentBridgeTransport createAgentBridgeTransport() => impl.createTransport();

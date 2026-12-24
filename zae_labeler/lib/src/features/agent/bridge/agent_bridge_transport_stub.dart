// lib/src/features/agent/bridge/agent_bridge_transport_stub.dart
import 'dart:typed_data';

import 'agent_bridge_transport.dart';

AgentBridgeTransport createTransport() => _Unsupported();

class _Unsupported implements AgentBridgeTransport {
  @override
  bool get supported => false;

  @override
  Future<BridgeHello?> probe() async => null;

  @override
  Stream<BridgeEvent> listen(int port) => const Stream.empty();

  @override
  Future<void> respond(int port, String id, Map<String, dynamic> result) async {}

  @override
  Future<Map<String, dynamic>?> setupOtherApps(int port) async => null;

  @override
  Future<Map<String, dynamic>?> removeFromApps(int port) async => null;

  @override
  Future<String?> localNetworkPermission() async => null;

  @override
  void close() {}

  /// 웹이 아니면 정식 사이트 주소를 씁니다.
  @override
  String assetUrl(String path) => 'https://zae-labeler.web.app/$path';

  @override
  Future<(Uint8List, String)> downscaleImage(Uint8List bytes, String mimeType, {int maxSide = 1568}) async => (bytes, mimeType);
}

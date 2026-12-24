// lib/src/features/agent/bridge/agent_bridge_transport_io.dart
//
// 데스크톱 앱(Windows·macOS·Linux)에서 브릿지에 붙는 방법. 브라우저 탭과 똑같이 127.0.0.1로 접속합니다.
// 브릿지는 브라우저 출처를 확인하므로 로컬 출처(http://localhost)로 보냅니다.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'agent_bridge_transport.dart';

AgentBridgeTransport createTransport() => IoAgentBridgeTransport();

/// 앱이 내려받게 하는 브릿지 파일은 운영 사이트에 있습니다.
const String agentAssetBase = 'https://zae-labeler.web.app/';

class IoAgentBridgeTransport implements AgentBridgeTransport {
  static const _origin = 'http://localhost';

  HttpClient? _client;
  StreamController<BridgeEvent>? _events;
  StreamSubscription<String>? _lines;

  @override
  bool get supported => Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  Uri _uri(int port, String path) => Uri.parse('http://127.0.0.1:$port$path');

  Future<Map<String, dynamic>?> _getJson(Uri uri) async {
    final client = HttpClient()..connectionTimeout = const Duration(milliseconds: 800);
    try {
      final req = await client.getUrl(uri).timeout(const Duration(milliseconds: 1500));
      req.headers.set('origin', _origin);
      final resp = await req.close().timeout(const Duration(milliseconds: 1500));
      final text = await resp.transform(utf8.decoder).join().timeout(const Duration(milliseconds: 1500));
      try {
        final j = jsonDecode(text);
        return j is Map<String, dynamic> ? j : const {};
      } catch (_) {
        return const {};
      }
    } catch (_) {
      return null; // 아무것도 없는 포트
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<BridgeHello?> probe() async {
    for (var port = bridgeFirstPort; port <= bridgeLastPort; port++) {
      final j = await _getJson(_uri(port, '/hello'));
      if (j == null) return null;
      if (j['app'] == 'zae-labeler-agent') {
        return BridgeHello(port: port, version: '${j['version'] ?? ''}', client: '${j['client'] ?? ''}', features: BridgeHello.featuresOf(j['features']));
      }
    }
    return null;
  }

  @override
  Stream<BridgeEvent> listen(int port) {
    close();
    final controller = StreamController<BridgeEvent>();
    _events = controller;
    final client = HttpClient();
    _client = client;

    void emit(String type, String data) {
      if (controller.isClosed) return;
      Map<String, dynamic> j;
      try {
        final d = jsonDecode(data);
        j = d is Map<String, dynamic> ? d : const {};
      } catch (_) {
        j = const {};
      }
      switch (type) {
        case 'hello' || 'client':
          controller.add(BridgeClient('${j['client'] ?? ''}'));
        case 'call':
          final args = j['args'];
          controller.add(
            BridgeCall(id: '${j['id']}', tool: '${j['tool']}', args: args is Map<String, dynamic> ? args : const {}, client: '${j['client'] ?? ''}'),
          );
        case 'replaced':
          controller.add(const BridgeReplaced());
          close();
        case 'bye':
          close();
      }
    }

    () async {
      try {
        final req = await client.getUrl(_uri(port, '/events'));
        req.headers.set('origin', _origin);
        req.headers.set('accept', 'text/event-stream');
        final resp = await req.close();
        if (resp.statusCode != 200) throw HttpException('status ${resp.statusCode}');
        var type = 'message';
        final data = StringBuffer();
        _lines = resp
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen(
              (line) {
                if (line.isEmpty) {
                  if (data.isNotEmpty) emit(type, data.toString());
                  type = 'message';
                  data.clear();
                } else if (line.startsWith('event:')) {
                  type = line.substring(6).trim();
                } else if (line.startsWith('data:')) {
                  if (data.isNotEmpty) data.write('\n');
                  data.write(line.substring(5).trimLeft());
                }
              },
              onDone: close,
              onError: (_) => close(),
              cancelOnError: true,
            );
      } catch (_) {
        close();
      }
    }();
    return controller.stream;
  }

  @override
  Future<void> respond(int port, String id, Map<String, dynamic> result) async {
    final client = HttpClient();
    try {
      final req = await client.postUrl(_uri(port, '/respond'));
      req.headers.set('origin', _origin);
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({'id': id, 'result': result}));
      await (await req.close()).drain<void>();
    } finally {
      client.close();
    }
  }

  @override
  Future<Map<String, dynamic>?> setupOtherApps(int port) => _post(port, '/setup');

  @override
  Future<Map<String, dynamic>?> removeFromApps(int port) => _post(port, '/remove');

  Future<Map<String, dynamic>?> _post(int port, String path) async {
    final client = HttpClient();
    try {
      final req = await client.postUrl(_uri(port, path));
      req.headers.set('origin', _origin);
      final resp = await req.close().timeout(const Duration(seconds: 60));
      final j = jsonDecode(await resp.transform(utf8.decoder).join());
      return j is Map<String, dynamic> ? j : null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// 데스크톱 앱은 브라우저 권한이 없습니다.
  @override
  Future<String?> localNetworkPermission() async => null;

  @override
  String assetUrl(String path) => Uri.parse(agentAssetBase).resolve(path).toString();

  @override
  void close() {
    _lines?.cancel();
    _lines = null;
    _client?.close(force: true);
    _client = null;
    final c = _events;
    _events = null;
    if (c != null && !c.isClosed) c.close();
  }

  /// 긴 변이 [maxSide]보다 크거나 파일이 크면 줄여 PNG로 보냅니다. 줄일 수 없으면 원본.
  @override
  Future<(Uint8List, String)> downscaleImage(Uint8List bytes, String mimeType, {int maxSide = 1568}) async {
    try {
      final probe = await ui.instantiateImageCodec(bytes);
      final frame = await probe.getNextFrame();
      final w = frame.image.width, h = frame.image.height;
      frame.image.dispose();
      probe.dispose();
      final longSide = w > h ? w : h;
      if (longSide <= maxSide && bytes.length <= 1500 * 1024) return (bytes, mimeType);
      final scale = longSide > maxSide ? maxSide / longSide : 1.0;
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: (w * scale).round().clamp(1, maxSide),
        targetHeight: (h * scale).round().clamp(1, maxSide),
      );
      final img = (await codec.getNextFrame()).image;
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      codec.dispose();
      return png == null ? (bytes, mimeType) : (png.buffer.asUint8List(), 'image/png');
    } catch (_) {
      return (bytes, mimeType);
    }
  }
}

// lib/src/features/agent/bridge/agent_bridge_transport_web.dart
import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:web/web.dart' as web;

import 'agent_bridge_transport.dart';

AgentBridgeTransport createTransport() => _WebTransport();

class _WebTransport implements AgentBridgeTransport {
  web.EventSource? _source;
  StreamController<BridgeEvent>? _events;

  /// 휴대폰·태블릿 브라우저에는 에이전트 앱이 없으므로 PC에서만 씁니다.
  @override
  bool get supported => defaultTargetPlatform != TargetPlatform.android && defaultTargetPlatform != TargetPlatform.iOS;

  String _base(int port) => 'http://127.0.0.1:$port';

  /// 응답이 없으면(꺼진 포트) null, 응답했지만 JSON이 아니면 빈 맵.
  Future<Map<String, dynamic>?> _getJson(String url, {int timeoutMs = 1500}) async {
    final web.Response resp;
    try {
      resp = await web.window.fetch(url.toJS, web.RequestInit(signal: web.AbortSignal.timeout(timeoutMs))).toDart;
    } catch (_) {
      return null;
    }
    try {
      final j = jsonDecode((await resp.text().toDart).toDart);
      return j is Map<String, dynamic> ? j : const {};
    } catch (_) {
      return const {};
    }
  }

  @override
  Future<BridgeHello?> probe() async {
    // 브릿지는 비어 있는 첫 포트를 씁니다. 그래서 앞 포트부터 묻고, 아무것도 없는 포트를 만나면 멈춥니다
    // (다른 프로그램이 쓰고 있는 포트만 건너뜀). 콘솔에 연결 실패가 여러 줄 찍히지 않게 합니다.
    for (var port = bridgeFirstPort; port <= bridgeLastPort; port++) {
      final j = await _getJson('${_base(port)}/hello');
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
    final source = web.EventSource('${_base(port)}/events');
    _source = source;
    _events = controller;

    Map<String, dynamic> data(web.Event e) {
      final raw = (e as web.MessageEvent).data.dartify();
      if (raw is! String) return const {};
      final j = jsonDecode(raw);
      return j is Map<String, dynamic> ? j : const {};
    }

    void on(String type, void Function(Map<String, dynamic>) handler) {
      source.addEventListener(
        type,
        ((web.Event e) {
          if (controller.isClosed) return;
          try {
            handler(data(e));
          } catch (_) {}
        }).toJS,
      );
    }

    on('hello', (j) => controller.add(BridgeClient('${j['client'] ?? ''}')));
    on('client', (j) => controller.add(BridgeClient('${j['client'] ?? ''}')));
    on('call', (j) {
      final args = j['args'];
      controller.add(BridgeCall(id: '${j['id']}', tool: '${j['tool']}', args: args is Map<String, dynamic> ? args : const {}, client: '${j['client'] ?? ''}'));
    });
    on('replaced', (_) {
      controller.add(const BridgeReplaced());
      close();
    });
    on('bye', (_) => close());
    // EventSource는 끊기면 혼자 다시 붙으려 하지만, 브릿지가 꺼졌을 수 있으니 닫고 컨트롤러가 다시 찾게 합니다.
    source.onerror = ((web.Event _) => close()).toJS;
    return controller.stream;
  }

  @override
  Future<void> respond(int port, String id, Map<String, dynamic> result) async {
    final body = jsonEncode({'id': id, 'result': result});
    await web.window
        .fetch(
          '${_base(port)}/respond'.toJS,
          web.RequestInit(method: 'POST', headers: {'content-type': 'application/json'}.jsify() as web.HeadersInit, body: body.toJS),
        )
        .toDart;
  }

  @override
  Future<Map<String, dynamic>?> setupOtherApps(int port) => _post(port, '/setup');

  @override
  Future<Map<String, dynamic>?> removeFromApps(int port) => _post(port, '/remove');

  Future<Map<String, dynamic>?> _post(int port, String path) async {
    try {
      final resp = await web.window.fetch('${_base(port)}$path'.toJS, web.RequestInit(method: 'POST', signal: web.AbortSignal.timeout(60000))).toDart;
      final j = jsonDecode((await resp.text().toDart).toDart);
      return j is Map<String, dynamic> ? j : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> localNetworkPermission() async {
    // 크롬·엣지 142+만 이 권한 이름을 압니다. 모르는 브라우저는 오류 → null.
    for (final name in const ['local-network-access', 'loopback-network']) {
      try {
        final status = await web.window.navigator.permissions.query({'name': name}.jsify() as JSObject).toDart;
        return status.state;
      } catch (_) {}
    }
    return null;
  }

  /// `<base href>` 기준(GitHub Pages 개발판은 /zae-labeler/ 아래)
  @override
  String assetUrl(String path) => Uri.parse(web.document.baseURI).resolve(path).toString();

  @override
  void close() {
    _source?.close();
    _source = null;
    final c = _events;
    _events = null;
    if (c != null && !c.isClosed) c.close();
  }

  @override
  Future<(Uint8List, String)> downscaleImage(Uint8List bytes, String mimeType, {int maxSide = 1568}) async {
    try {
      final blob = web.Blob(<JSAny>[bytes.toJS].toJS, web.BlobPropertyBag(type: mimeType));
      final bitmap = await web.window.createImageBitmap(blob).toDart;
      final w = bitmap.width, h = bitmap.height;
      final longSide = w > h ? w : h;
      if (longSide <= maxSide && bytes.length <= 1500 * 1024) {
        bitmap.close();
        return (bytes, mimeType);
      }
      final scale = longSide > maxSide ? maxSide / longSide : 1.0;
      final tw = (w * scale).round().clamp(1, maxSide), th = (h * scale).round().clamp(1, maxSide);
      final canvas = web.HTMLCanvasElement()
        ..width = tw
        ..height = th;
      final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
      ctx.drawImage(bitmap, 0, 0, tw, th);
      bitmap.close();
      final url = canvas.toDataURL('image/jpeg', 0.85.toJS);
      return (base64Decode(url.substring(url.indexOf(',') + 1)), 'image/jpeg');
    } catch (_) {
      return (bytes, mimeType);
    }
  }
}

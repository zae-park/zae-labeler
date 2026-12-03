// lib/src/platform_helpers/web/browser.dart
//
// 브라우저 API 래퍼 (웹 전용, package:web + dart:js_interop).
// dart:html은 Wasm 빌드에서 쓸 수 없고 지원이 끝나 가므로, 웹 코드는 이 파일을 거쳐 브라우저를 씁니다.
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// 바이트로 Blob을 만들고 Object URL을 돌려줍니다. 다 쓰면 [revokeObjectUrl]로 해제하세요.
String createObjectUrl(Uint8List bytes, {String? mimeType}) {
  final blob = web.Blob(<JSAny>[bytes.toJS].toJS, web.BlobPropertyBag(type: mimeType ?? 'application/octet-stream'));
  return web.URL.createObjectURL(blob);
}

void revokeObjectUrl(String url) => web.URL.revokeObjectURL(url);

/// 바이트를 파일로 내려받게 합니다.
void downloadBytes(Uint8List bytes, String fileName, {String? mimeType}) {
  final url = createObjectUrl(bytes, mimeType: mimeType);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  revokeObjectUrl(url);
}

/// 텍스트를 파일로 내려받게 합니다(UTF-8).
void downloadText(String text, String fileName, {String mimeType = 'text/plain'}) =>
    downloadBytes(Uint8List.fromList(_utf8(text)), fileName, mimeType: '$mimeType;charset=utf-8');

List<int> _utf8(String s) => (web.TextEncoder().encode(s)).toDart;

/// 파일 선택 창을 열어 고른 파일의 텍스트를 돌려줍니다. 취소하면 null.
Future<String?> pickTextFile({String accept = ''}) async {
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = accept;
  final changed = input.onChange.first;
  input.click();
  await changed;
  final files = input.files;
  if (files == null || files.length == 0) return null;
  final file = files.item(0)!;
  return (await file.text().toDart).toDart;
}

/// `window.localStorage` 접근.
abstract final class BrowserStorage {
  static web.Storage get _ls => web.window.localStorage;

  static String? get(String key) => _ls.getItem(key);
  static void set(String key, String value) => _ls.setItem(key, value);
  static void remove(String key) => _ls.removeItem(key);

  static List<String> get keys => [for (var i = 0; i < _ls.length; i++) _ls.key(i)].whereType<String>().toList();
}

/// 브라우저에 이 사이트 저장소(IndexedDB 등)를 공간이 부족해도 지우지 말아 달라고 요청합니다.
/// 브라우저가 판단해 허용하며(사파리·크롬은 사용 빈도 등으로 결정), 결과를 돌려줍니다.
Future<bool> requestPersistentStorage() async {
  try {
    final storage = web.window.navigator.storage;
    if ((await storage.persisted().toDart).toDart) return true;
    return (await storage.persist().toDart).toDart;
  } catch (_) {
    return false;
  }
}

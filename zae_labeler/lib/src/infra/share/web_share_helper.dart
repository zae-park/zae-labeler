// lib/src/infra/share/web_share_helper.dart
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../web/browser.dart' as browser;
import 'interface_share_helper.dart';

class ShareHelperImpl implements ShareHelperInterface {
  /// Web Share API(`navigator.share`)를 쓸 수 있는지.
  bool get _canUseWebShare => (web.window.navigator as JSObject).has('share');

  @override
  Future<void> shareText(String text) async {
    if (_canUseWebShare) {
      try {
        await web.window.navigator.share(web.ShareData(text: text)).toDart;
        return;
      } catch (_) {
        // 사용자가 취소했거나 권한이 없으면 아래 폴백으로
      }
    }
    // 폴백: 클립보드 복사 + 안내
    await web.window.navigator.clipboard.writeText(text).toDart;
    web.window.alert('Sharing is not supported here, so the text was copied to the clipboard.');
  }

  @override
  Future<void> shareFile(String filePath, {String? fileName, String? mimeType}) async {
    // Web에선 로컬 파일 경로 공유가 불가 → 안내 후 종료
    web.window.alert('Sharing a file path is not supported here. Use download instead.');
  }

  @override
  Future<void> shareFiles(List<String> filePaths, {List<String>? fileNames, String? mimeType}) async {
    web.window.alert('Sharing several files is not supported here.');
  }

  @override
  Future<void> shareBytes(Uint8List bytes, {String fileName = 'share.bin', String? mimeType}) async {
    // navigator.share의 File 공유는 https+권한 필요, 호환성 이슈가 있으므로 기본은 다운로드 폴백
    browser.downloadBytes(bytes, fileName, mimeType: mimeType);
  }
}

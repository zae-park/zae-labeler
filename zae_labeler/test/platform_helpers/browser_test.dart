@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;

import 'package:zae_labeler/src/platform_helpers/web/browser.dart';

void main() {
  group('BrowserStorage (package:web localStorage)', () {
    tearDown(() {
      for (final k in BrowserStorage.keys.where((k) => k.startsWith('zae_test:'))) {
        BrowserStorage.remove(k);
      }
    });

    test('set / get / keys / remove', () {
      BrowserStorage.set('zae_test:a', '1');
      BrowserStorage.set('zae_test:b', '한글');
      expect(BrowserStorage.get('zae_test:a'), '1');
      expect(BrowserStorage.get('zae_test:b'), '한글');
      expect(BrowserStorage.keys, containsAll(['zae_test:a', 'zae_test:b']));

      BrowserStorage.remove('zae_test:a');
      expect(BrowserStorage.get('zae_test:a'), isNull);
      expect(BrowserStorage.get('zae_test:missing'), isNull);
    });
  });

  group('Blob / 다운로드', () {
    test('createObjectUrl은 내용을 그대로 담은 blob: URL을 만든다', () async {
      final bytes = Uint8List.fromList([1, 2, 3, 250]);
      final url = createObjectUrl(bytes, mimeType: 'application/octet-stream');
      expect(url, startsWith('blob:'));

      final resp = await web.window.fetch(url.toJS).toDart;
      final buf = await resp.arrayBuffer().toDart;
      expect(buf.toDart.asUint8List(), bytes);
      revokeObjectUrl(url);
    });

    test('다운로드는 예외 없이 끝나고 임시 링크를 남기지 않는다', () {
      downloadText('{"a":"한"}', 'x.json', mimeType: 'application/json');
      downloadBytes(Uint8List.fromList([1]), 'x.bin');
      expect(web.document.querySelectorAll('a[download]').length, 0);
    });
  });
}

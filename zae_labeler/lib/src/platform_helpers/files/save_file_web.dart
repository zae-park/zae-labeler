import 'dart:typed_data';

import '../web/browser.dart' as browser;

Future<String?> saveFileToUser(Uint8List bytes, String fileName, {String? mimeType}) async {
  browser.downloadBytes(bytes, fileName, mimeType: mimeType);
  return fileName;
}

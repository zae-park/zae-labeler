import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

Future<String?> saveFileToUser(Uint8List bytes, String fileName, {String? mimeType}) async {
  final path = await FilePicker.platform.saveFile(fileName: fileName, bytes: bytes);
  if (path == null) return null;
  // 데스크톱 구현에 따라 bytes를 쓰지 않고 경로만 돌려주는 경우가 있어 직접 씁니다.
  final file = File(path);
  if (!await file.exists() || await file.length() != bytes.length) await file.writeAsBytes(bytes, flush: true);
  return path;
}

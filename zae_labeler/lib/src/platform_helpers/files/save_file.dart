// lib/src/platform_helpers/files/save_file.dart
//
// 만든 파일을 사용자에게 건넵니다. 웹: 브라우저 다운로드, 데스크톱: 저장 위치 선택.
import 'dart:typed_data';

import 'save_file_io.dart' if (dart.library.js_interop) 'save_file_web.dart' as impl;

/// 저장(다운로드)한 파일 이름 또는 경로. 사용자가 취소하면 null.
Future<String?> saveFileToUser(Uint8List bytes, String fileName, {String? mimeType}) => impl.saveFileToUser(bytes, fileName, mimeType: mimeType);

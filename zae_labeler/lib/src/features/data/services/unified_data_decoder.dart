// lib/src/features/data/services/unified_data_decoder.dart
import 'dart:convert' show base64Decode, base64Encode, jsonDecode, utf8;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path/path.dart' as p;

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';

/// 파일 이름·MIME으로 데이터 종류를 추정합니다.
FileType inferFileType(DataInfo info) {
  final mime = (info.mimeType ?? '').toLowerCase();
  final ext = p.extension(info.fileName).toLowerCase();
  if (mime.startsWith('image/') || const ['.png', '.jpg', '.jpeg', '.webp', '.gif', '.bmp'].contains(ext)) return FileType.image;
  if (mime == 'text/csv' || ext == '.csv') return FileType.series;
  if (mime.contains('json') || ext == '.json') return FileType.object;
  return FileType.unsupported;
}

/// `data:<mime>;base64,XXXX` → `XXXX`
String stripDataUrl(String s) {
  final i = s.indexOf(',');
  return s.startsWith('data:') && i != -1 ? s.substring(i + 1) : s;
}

/// [DataInfo.base64Content]가 있으면 원본 바이트로 바꿉니다. 없거나 깨졌으면 null.
Uint8List? inlineBytesOf(DataInfo info) {
  final b64 = info.base64Content?.trim();
  if (b64 == null || b64.isEmpty) return null;
  try {
    return base64Decode(stripDataUrl(b64));
  } catch (e) {
    debugPrint('[decoder] invalid base64 for ${info.fileName}: $e');
    return null;
  }
}

/// 원본 바이트를 종류에 맞는 [UnifiedData]로 만듭니다.
UnifiedData decodeUnifiedData(DataInfo info, Uint8List bytes) {
  switch (inferFileType(info)) {
    case FileType.image:
      return UnifiedData(dataInfo: info, fileType: FileType.image, imageBase64: base64Encode(bytes));
    case FileType.series:
      return UnifiedData(dataInfo: info, fileType: FileType.series, seriesData: parseCsvToSeries(utf8.decode(bytes, allowMalformed: true)));
    case FileType.object:
      return UnifiedData(dataInfo: info, fileType: FileType.object, objectData: parseJsonObject(utf8.decode(bytes, allowMalformed: true)));
    case FileType.unsupported:
      return UnifiedData(dataInfo: info, fileType: FileType.unsupported);
  }
}

/// 내용을 구할 수 없을 때: 종류는 유지하고 내용만 비운 항목.
UnifiedData emptyUnifiedData(DataInfo info) {
  switch (inferFileType(info)) {
    case FileType.image:
      return UnifiedData(dataInfo: info, fileType: FileType.image, imageBase64: '');
    case FileType.series:
      return UnifiedData(dataInfo: info, fileType: FileType.series, seriesData: const <double>[]);
    case FileType.object:
      return UnifiedData(dataInfo: info, fileType: FileType.object, objectData: <String, dynamic>{});
    case FileType.unsupported:
      return UnifiedData(dataInfo: info, fileType: FileType.unsupported);
  }
}

/// 숫자만 뽑아 한 줄 시계열로 만듭니다(줄바꿈·쉼표 구분).
List<double> parseCsvToSeries(String text) => text
    .split(RegExp(r'[\r\n]+'))
    .expand((line) => line.split(','))
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .map(double.tryParse)
    .whereType<double>()
    .toList();

/// JSON을 Map으로. 배열/값이면 `_root`/`_value`로 감쌉니다. 실패하면 빈 Map.
Map<String, dynamic> parseJsonObject(String text) {
  try {
    final parsed = jsonDecode(text);
    if (parsed is Map) return parsed.cast<String, dynamic>();
    if (parsed is List) return {'_root': parsed};
    return {'_value': parsed};
  } catch (e) {
    debugPrint('[decoder] json parse error: $e');
    return <String, dynamic>{};
  }
}

// lib/src/infra/pickers/data_info_picker_web.dart
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:mime/mime.dart' as mime;

import '../../core/models/data/data_info.dart';
import 'data_info_picker_interface.dart';

/// 웹 파일 선택기 (로컬 우선).
///
/// 선택한 파일을 클라우드에 올리지 않고 내용(base64)을 담은 [DataInfo]로 돌려줍니다.
/// 프로젝트를 저장할 때 `ProjectRepository`가 원본을 브라우저 IndexedDB에 보관하고,
/// 저장 문서에서는 base64를 뺍니다. 다음에 열 때는 데이터 로더가 IndexedDB에서 다시 읽습니다.
class PlatformDataInfoPicker implements DataInfoPicker {
  PlatformDataInfoPicker();

  static const _allowExts = ['png', 'jpg', 'jpeg', 'webp', 'bmp', 'gif', 'avif', 'tif', 'tiff', 'json', 'txt', 'md', 'csv', 'tsv', 'jsonl', 'ndjson', 'zip'];

  @override
  Future<List<DataInfo>> pick({List<String>? extensions}) async {
    final allowed = extensions == null || extensions.isEmpty ? _allowExts : extensions;
    final res = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
      withReadStream: true,
      type: FileType.custom,
      allowedExtensions: allowed,
    );
    if (res == null) return const [];

    final out = <DataInfo>[];
    for (final f in res.files) {
      final lower = f.name.toLowerCase();
      final ext = lower.contains('.') ? lower.split('.').last : '';
      // 라벨링 종류에 맞지 않는 형식은 편집기가 걸러 내고 몇 개를 건너뛰었는지 알려 줍니다. 여기서는 모르는 형식만 뺍니다.
      if (!_allowExts.contains(ext)) {
        debugPrint('⚠️ [Picker.web] unsupported: ${f.name}, skip.');
        continue;
      }
      final bytes = await _readBytes(f);
      if (bytes == null) continue;

      final mimeType = switch (ext) {
        'json' => 'application/json',
        'md' => 'text/markdown',
        'txt' => 'text/plain',
        'csv' => 'text/csv',
        'tsv' => 'text/tab-separated-values',
        'tif' || 'tiff' => 'image/tiff',
        'avif' => 'image/avif',
        'zip' => 'application/zip',
        'jsonl' || 'ndjson' => 'application/x-ndjson',
        _ => mime.lookupMimeType(f.name, headerBytes: bytes) ?? 'application/octet-stream',
      };
      out.add(DataInfo.create(fileName: f.name, filePath: null, mimeType: mimeType, base64Content: 'data:$mimeType;base64,${base64Encode(bytes)}'));
    }

    debugPrint('[Picker.web] produced DataInfos=${out.length}');
    return out;
  }

  Future<Uint8List?> _readBytes(PlatformFile f) async {
    if (f.bytes != null) return f.bytes;
    final stream = f.readStream;
    if (stream == null) {
      debugPrint('⚠️ [Picker.web] no bytes & no stream for ${f.name}, skip.');
      return null;
    }
    try {
      final collected = <int>[];
      await for (final chunk in stream) {
        collected.addAll(chunk);
      }
      return Uint8List.fromList(collected);
    } catch (e, st) {
      debugPrint('❌ [Picker.web] stream read failed: ${f.name}: $e\n$st');
      return null;
    }
  }
}

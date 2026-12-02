// lib/src/features/data/services/data_loader_io.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';
import 'package:zae_labeler/src/platform_helpers/files/local_file_store_factory.dart';

import 'data_loader_interface.dart';
import 'unified_data_decoder.dart';

/// 데스크톱/모바일 데이터 로더 (로컬 우선).
/// 내용을 찾는 순서: ① 원본 파일 경로 ② DataInfo의 base64 ③ 앱에 보관된 원본([LocalFileStore], dataId 기준)
/// 셋 다 없으면 종류만 유지한 빈 항목을 돌려줍니다.
class IoDataLoader implements DataLoader {
  IoDataLoader({LocalFileStore? files}) : _files = files;

  final LocalFileStore? _files;

  @override
  Future<UnifiedData> fromDataInfo(DataInfo info) async {
    final bytes = await _contentOf(info);
    return bytes == null ? emptyUnifiedData(info) : decodeUnifiedData(info, bytes);
  }

  Future<Uint8List?> _contentOf(DataInfo info) async {
    final path = info.filePath;
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (await file.exists()) return file.readAsBytes();
    }

    final inline = inlineBytesOf(info);
    if (inline != null) return inline;

    try {
      return await (_files ?? defaultLocalFileStore).get(info.id);
    } catch (e) {
      debugPrint('[IoDataLoader] local file read failed for ${info.fileName}: $e');
      return null;
    }
  }
}

/// data_loader.dart의 조건부 import에서 호출
DataLoader createDataLoader({LocalFileStore? files}) => IoDataLoader(files: files);

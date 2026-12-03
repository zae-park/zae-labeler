// lib/src/features/data/services/data_loader_web.dart
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';
import 'package:zae_labeler/src/platform_helpers/files/local_file_store_factory.dart';
import 'package:zae_labeler/src/platform_helpers/folder/folder_access.dart';

import 'data_loader_interface.dart';
import 'unified_data_decoder.dart';

/// 웹 데이터 로더 (로컬 우선).
/// 내용을 찾는 순서: ① DataInfo의 base64 ② 연결한 폴더(`folder://`) ③ http(s) 경로 ④ 브라우저에 보관된 원본([LocalFileStore], dataId 기준)
/// 셋 다 없으면 종류만 유지한 빈 항목을 돌려줍니다.
class WebDataLoader implements DataLoader {
  WebDataLoader({LocalFileStore? files, http.Client? client, FolderAccess? folders})
    : _files = files ?? defaultLocalFileStore,
      _client = client,
      _folders = folders ?? defaultFolderAccess;

  final LocalFileStore _files;
  final FolderAccess _folders;
  final http.Client? _client;

  @override
  Future<UnifiedData> fromDataInfo(DataInfo info) async {
    final bytes = await _contentOf(info);
    return bytes == null ? emptyUnifiedData(info) : decodeUnifiedData(info, bytes);
  }

  Future<Uint8List?> _contentOf(DataInfo info) async {
    final inline = inlineBytesOf(info);
    if (inline != null) return inline;

    final path = info.filePath?.trim() ?? '';
    if (parseFolderPath(path) case (final folderId, final rel)) {
      final bytes = await _folders.readFile(folderId, rel);
      if (bytes != null) return bytes;
      debugPrint('[WebDataLoader] linked folder not readable for ${info.fileName} (permission or missing file)');
    }
    if (path.startsWith('http://') || path.startsWith('https://')) {
      try {
        final resp = await (_client?.get(Uri.parse(path)) ?? http.get(Uri.parse(path)));
        if (resp.statusCode == 200) return resp.bodyBytes;
        debugPrint('[WebDataLoader] HTTP ${resp.statusCode} for ${info.fileName}');
      } catch (e) {
        debugPrint('[WebDataLoader] fetch failed for ${info.fileName}: $e');
      }
    }

    try {
      return await _files.get(info.id);
    } catch (e) {
      debugPrint('[WebDataLoader] local file read failed for ${info.fileName}: $e');
      return null;
    }
  }
}

/// data_loader.dart의 조건부 import에서 호출
DataLoader createDataLoader({LocalFileStore? files}) => WebDataLoader(files: files);

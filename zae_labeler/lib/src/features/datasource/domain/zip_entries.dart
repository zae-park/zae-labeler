// lib/src/features/datasource/domain/zip_entries.dart
//
// ZIP 한 개로 데이터·라벨을 한 번에 올리기: 브라우저에서 풀어 파일 목록으로 돌려줍니다(서버로 보내지 않음).
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// ZIP 안 파일 하나(경로는 ZIP 안 상대 경로)
class ZipEntry {
  final String path;
  final Uint8List bytes;
  const ZipEntry(this.path, this.bytes);

  /// 폴더를 뺀 파일 이름
  String get name => path.split('/').last;
}

bool isZipName(String name) => name.toLowerCase().endsWith('.zip');

/// 파일 하나 최대 크기(브라우저 메모리)
const zipMaxEntryBytes = 100 * 1024 * 1024;

/// ZIP을 풉니다. 폴더·숨김 파일(`.`으로 시작, `__MACOSX`)·너무 큰 파일은 뺍니다. [accept]가 false인 파일도 뺍니다.
/// ZIP이 아니거나 깨졌으면 [FormatException].
List<ZipEntry> expandZip(Uint8List bytes, {bool Function(String name)? accept}) {
  if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4B) throw const FormatException('Not a ZIP file');
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes);
  } catch (e) {
    throw FormatException('Not a ZIP file: $e');
  }
  final out = <ZipEntry>[];
  for (final f in archive.files) {
    if (!f.isFile) continue;
    final path = f.name.replaceAll('\\', '/');
    final parts = path.split('/');
    if (parts.any((p) => p.startsWith('.') || p == '__MACOSX')) continue;
    if (f.size > zipMaxEntryBytes) continue;
    if (accept != null && !accept(parts.last)) continue;
    out.add(ZipEntry(path, Uint8List.fromList(f.content)));
  }
  out.sort((a, b) => a.path.compareTo(b.path));
  return out;
}

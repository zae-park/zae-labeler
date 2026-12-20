// lib/src/platform_helpers/files/local_file_store_io.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'local_file_store.dart';

/// 데스크톱/모바일: 앱 데이터 폴더(`<application support>/local_files/<dataId>`)에 파일로 보관합니다.
class FileLocalFileStore extends LocalFileStore {
  /// 테스트에서는 임시 폴더를 넣습니다. 비우면 path_provider로 앱 데이터 폴더를 찾습니다.
  FileLocalFileStore({Future<Directory> Function()? baseDir}) : _baseDir = baseDir ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _baseDir;
  Future<Directory>? _dir;

  Future<Directory> get _root => _dir ??= () async {
    final d = Directory(p.join((await _baseDir()).path, 'local_files'));
    await d.create(recursive: true);
    return d;
  }();

  /// dataId는 UUID지만, 경로 문자가 섞여도 폴더 밖으로 나가지 않게 정리합니다.
  static String _safe(String id) => id.replaceAll(RegExp(r'[^A-Za-z0-9_.-]'), '_');

  Future<File> _file(String dataId) async => File(p.join((await _root).path, _safe(dataId)));

  @override
  Future<void> put(String dataId, Uint8List bytes, {String? mimeType}) async {
    final f = await _file(dataId);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(f.path); // 쓰는 도중 꺼져도 반쯤 쓴 파일이 남지 않게
  }

  @override
  Future<Uint8List?> get(String dataId) async {
    final f = await _file(dataId);
    return await f.exists() ? f.readAsBytes() : null;
  }

  @override
  Future<bool> has(String dataId) async => (await _file(dataId)).exists();

  @override
  Future<void> delete(String dataId) async {
    final f = await _file(dataId);
    if (await f.exists()) await f.delete();
  }
}

LocalFileStore createDefaultLocalFileStore() => FileLocalFileStore();

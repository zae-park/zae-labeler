@TestOn('browser')
library;

// 실제 브라우저에서 폴더 연결 읽기를 확인합니다. 폴더 선택창은 사용자 동작이 필요해 테스트에서 열 수 없으므로,
// 같은 종류의 핸들을 주는 브라우저 전용 파일 시스템(OPFS) 폴더를 "연결한 폴더"로 씁니다.
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/features/data/services/data_loader_web.dart';
import 'package:zae_labeler/src/platform_helpers/files/local_file_store.dart';
import 'package:zae_labeler/src/platform_helpers/folder/folder_access.dart';
import 'package:zae_labeler/src/platform_helpers/folder/folder_access_web.dart';

Future<void> _write(web.FileSystemDirectoryHandle dir, String name, List<int> bytes) async {
  final file = await dir.getFileHandle(name, web.FileSystemGetFileOptions(create: true)).toDart;
  final w = await file.createWritable().toDart;
  await w.write(Uint8List.fromList(bytes).toJS).toDart;
  await w.close().toDart;
}

void main() {
  late web.FileSystemDirectoryHandle root;
  late web.FileSystemDirectoryHandle folder;
  late String dbName;
  var n = 0;

  setUp(() async {
    root = await web.window.navigator.storage.getDirectory().toDart;
    final name = 'zae_test_${DateTime.now().microsecondsSinceEpoch}_${n++}';
    dbName = 'zae_test_folders_$name';
    folder = await root.getDirectoryHandle(name, web.FileSystemGetDirectoryOptions(create: true)).toDart;
    await _write(folder, 'a.png', [1, 2, 3]);
    await _write(folder, 'notes.docx', utf8.encode('skip'));
    await _write(folder, '.hidden.png', [9]);
    final sub = await folder.getDirectoryHandle('sub', web.FileSystemGetDirectoryOptions(create: true)).toDart;
    await _write(sub, 'b.json', utf8.encode('{"k": 1}'));
  });

  tearDown(() async {
    await root.removeEntry(folder.name, web.FileSystemRemoveOptions(recursive: true)).toDart;
    web.window.indexedDB.deleteDatabase(dbName);
  });

  test('폴더를 연결하면 지원 파일 목록(하위 폴더 포함, 숨김·기타 제외)을 돌려주고 내용을 읽는다', () async {
    final access = WebFolderAccess(dbName: dbName);
    final linked = await access.linkHandle(folder);

    expect(linked.files, ['a.png', 'sub/b.json']);
    expect(await access.readFile(linked.id, 'a.png'), [1, 2, 3]);
    expect(utf8.decode((await access.readFile(linked.id, 'sub/b.json'))!), '{"k": 1}');
    expect(await access.readFile(linked.id, 'missing.png'), isNull);
    expect(await access.readFile(linked.id, '../a.png'), isNull, reason: '폴더 밖으로 나가는 경로는 거부');
    expect(await access.permission(linked.id), FolderPermission.granted);
  });

  test('새로 열어도(새로고침과 같은 상황) IndexedDB에 보관한 핸들로 읽는다, 모르는 id는 missing', () async {
    final linked = await WebFolderAccess(dbName: dbName).linkHandle(folder);

    final fresh = WebFolderAccess(dbName: dbName);
    expect(await fresh.nameOf(linked.id), folder.name);
    expect(await fresh.readFile(linked.id, 'a.png'), [1, 2, 3]);
    expect(await fresh.permission('nope'), FolderPermission.missing);
  });

  test('웹 데이터 로더는 folder:// 경로를 연결한 폴더에서 읽는다(복사 없음)', () async {
    final access = WebFolderAccess(dbName: dbName);
    final linked = await access.linkHandle(folder);
    final store = MemoryLocalFileStore();

    final data = await WebDataLoader(
      files: store,
      folders: access,
    ).fromDataInfo(DataInfo(id: 'x', fileName: 'sub/b.json', filePath: folderPath(linked.id, 'sub/b.json')));

    expect(data.fileType, FileType.object);
    expect(data.objectData, {'k': 1});
    expect(store.data, isEmpty);
  });
}

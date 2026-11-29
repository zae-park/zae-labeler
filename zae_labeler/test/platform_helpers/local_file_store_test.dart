// test/platform_helpers/local_file_store_test.dart
@TestOn('vm')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_client_memory.dart';

import 'package:zae_labeler/src/platform_helpers/files/local_file_store.dart';
import 'package:zae_labeler/src/platform_helpers/files/local_file_store_io.dart';

/// 모든 구현이 지켜야 하는 계약
void contract(String name, Future<LocalFileStore> Function() create) {
  group(name, () {
    late LocalFileStore store;
    setUp(() async => store = await create());

    test('저장한 바이트를 그대로 돌려준다', () async {
      final bytes = Uint8List.fromList(List.generate(300, (i) => i % 256));
      await store.put('d1', bytes, mimeType: 'image/png');
      expect(await store.get('d1'), bytes);
    });

    test('없는 키는 null', () async {
      expect(await store.get('missing'), isNull);
    });

    test('같은 키에 다시 저장하면 덮어쓴다', () async {
      await store.put('d1', Uint8List.fromList([1]));
      await store.put('d1', Uint8List.fromList([2, 3]));
      expect(await store.get('d1'), [2, 3]);
    });

    test('delete / deleteAll', () async {
      for (final id in ['a', 'b', 'c']) {
        await store.put(id, Uint8List.fromList([1]));
      }
      await store.delete('a');
      await store.deleteAll(['b', 'missing']);
      expect(await store.get('a'), isNull);
      expect(await store.get('b'), isNull);
      expect(await store.get('c'), [1]);
    });
  });
}

void main() {
  contract('MemoryLocalFileStore', () async => MemoryLocalFileStore());
  contract('IdbLocalFileStore (memory factory)', () async => IdbLocalFileStore(newIdbFactoryMemory()));
  contract('FileLocalFileStore', () async {
    final dir = await Directory.systemTemp.createTemp('zae_files_');
    addTearDown(() => dir.delete(recursive: true));
    return FileLocalFileStore(baseDir: () async => dir);
  });

  test('FileLocalFileStore: 이상한 dataId도 저장 폴더 밖으로 나가지 않는다', () async {
    final dir = await Directory.systemTemp.createTemp('zae_files_');
    addTearDown(() => dir.delete(recursive: true));
    final store = FileLocalFileStore(baseDir: () async => dir);

    await store.put('../../escape', Uint8List.fromList([9]));

    expect(await store.get('../../escape'), [9]);
    final written = dir.listSync(recursive: true).whereType<File>().map((f) => f.path).toList();
    expect(written, hasLength(1));
    expect(written.single.startsWith(dir.path), isTrue);
  });
}

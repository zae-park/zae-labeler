@TestOn('browser')
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_browser.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/features/data/services/data_loader_web.dart';
import 'package:zae_labeler/src/platform_helpers/files/local_file_store.dart';
import 'package:zae_labeler/src/platform_helpers/storage/web_storage_helper.dart';

void main() {
  // 테스트마다 다른 DB 이름을 써서 서로 간섭하지 않게 합니다.
  // 열린 연결이 있으면 deleteDatabase가 끝나지 않으므로, 만든 저장소를 모두 닫은 뒤 지웁니다.
  var n = 0;
  late String dbName;
  final opened = <IdbLocalFileStore>[];
  IdbLocalFileStore open() {
    final s = IdbLocalFileStore(idbFactoryBrowser, dbName: dbName);
    opened.add(s);
    return s;
  }

  setUp(() => dbName = 'zae_test_files_${DateTime.now().microsecondsSinceEpoch}_${n++}');
  tearDown(() async {
    for (final s in opened) {
      await s.close();
    }
    opened.clear();
    await idbFactoryBrowser.deleteDatabase(dbName);
  });

  final png = Uint8List.fromList(List.generate(32, (i) => i));

  test('실제 IndexedDB: 새로 열어도(새로고침과 같은 상황) 원본이 남아 있다', () async {
    await open().put('d1', png, mimeType: 'image/png');

    final reopened = open();
    expect(await reopened.get('d1'), png);

    await reopened.delete('d1');
    expect(await open().get('d1'), isNull);
  });

  test('웹 데이터 로더는 경로·base64가 없으면 IndexedDB에서 읽는다', () async {
    final files = open();
    await files.put('img', png);

    final data = await WebDataLoader(files: files).fromDataInfo(const DataInfo(id: 'img', fileName: 'a.png', mimeType: 'image/png'));

    expect(data.fileType, FileType.image);
    expect(base64Decode(data.imageBase64!), png);
  });

  test('예전 Storage 경로가 남은 데이터도 IndexedDB 원본으로 읽는다', () async {
    final files = open();
    await files.put('old', png);

    final data = await WebDataLoader(files: files)
        .fromDataInfo(const DataInfo(id: 'old', fileName: 'a.png', mimeType: 'image/png', filePath: 'users/u1/projects/p1/data/1_a.png'));
    expect(base64Decode(data.imageBase64!), png);
  });

  test('웹 저장소의 readDataBytes도 IndexedDB 원본으로 대체한다', () async {
    final files = open();
    await files.put('d1', png);

    final helper = StorageHelperImpl(files: files);
    expect(await helper.readDataBytes(const DataInfo(id: 'd1', fileName: 'a.png')), png);
    await expectLater(helper.readDataBytes(const DataInfo(id: 'missing', fileName: 'b.png')), throwsStateError);
  });
}

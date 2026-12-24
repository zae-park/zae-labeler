// test/features/project/local_first_files_test.dart
//
// 로컬 우선 저장: 데이터 파일 원본은 기기에만 두고, 저장 문서(로컬 레지스트리·Firestore)에는 넣지 않는다.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/datasource/data/data_loader_io.dart';
import 'package:zae_labeler/src/features/project/application/project_providers.dart';
import 'package:zae_labeler/src/infra/repositories/project_repository.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

import 'package:zae_labeler/src/features/project/application/project_editor_provider.dart';

final _bytes = Uint8List.fromList(List.generate(64, (i) => i));
final _b64 = 'data:image/png;base64,${base64Encode(_bytes)}';

DataInfo _picked(String id) => DataInfo(id: id, fileName: '$id.png', mimeType: 'image/png', base64Content: _b64);

Project _project(List<DataInfo> infos) => Project(id: 'p1', name: 'P', mode: LabelingMode.singleClassification, classes: const ['A'], dataInfos: infos);

class _BrokenStore extends LocalFileStore {
  @override
  Future<void> put(String dataId, Uint8List bytes, {String? mimeType}) => throw StateError('quota exceeded');
  @override
  Future<Uint8List?> get(String dataId) async => null;
  @override
  Future<void> delete(String dataId) async {}
}

void main() {
  late InMemoryStorageHelper storage;
  late MemoryLocalFileStore files;

  setUp(() {
    storage = InMemoryStorageHelper();
    files = MemoryLocalFileStore();
  });

  group('ProjectRepository', () {
    test('저장하면 원본은 기기에 보관하고, 저장 문서에서는 base64를 뺀다', () async {
      final repo = ProjectRepository(storageHelper: storage, files: files);

      await repo.saveProject(_project([_picked('d1'), _picked('d2')]));

      expect(files.data.keys, {'d1', 'd2'});
      expect(files.data['d1'], _bytes);
      final saved = storage.projects.single.dataInfos;
      expect(saved.map((d) => d.base64Content), everyElement(isNull));
      expect(saved.map((d) => d.mimeType), everyElement('image/png'), reason: '메타데이터는 유지');
    });

    test('saveAll도 같은 규칙을 따른다', () async {
      final repo = ProjectRepository(storageHelper: storage, files: files);
      await repo.saveAll([
        _project([_picked('d1')]),
      ]);
      expect(files.data.keys, {'d1'});
      expect(storage.projects.single.dataInfos.single.base64Content, isNull);
    });

    test('기기 보관에 실패하면 데이터를 잃지 않도록 base64를 남긴다', () async {
      final repo = ProjectRepository(storageHelper: storage, files: _BrokenStore());
      await repo.saveProject(_project([_picked('d1')]));
      expect(storage.projects.single.dataInfos.single.base64Content, _b64);
    });

    test('경로가 있는 데이터(데스크톱)는 기기 저장소를 쓰지 않는다', () async {
      final repo = ProjectRepository(storageHelper: storage, files: files);
      await repo.saveProject(_project([const DataInfo(id: 'd1', fileName: 'a.png', filePath: '/data/a.png')]));
      expect(files.data, isEmpty);
      expect(storage.projects.single.dataInfos.single.filePath, '/data/a.png');
    });
  });

  group('데이터 로더', () {
    test('저장 후 다시 열면 기기에 보관된 원본을 읽는다 (왕복)', () async {
      await ProjectRepository(storageHelper: storage, files: files).saveProject(_project([_picked('d1')]));
      final reloaded = (await ProjectRepository(storageHelper: storage, files: files).fetchAllProjects()).single.dataInfos.single;
      expect(reloaded.base64Content, isNull);

      final data = await IoDataLoader(files: files).fromDataInfo(reloaded);

      expect(data.fileType, FileType.image);
      expect(base64Decode(data.imageBase64!), _bytes);
    });

    test('base64가 있으면 기기 저장소보다 우선한다', () async {
      await files.put('d1', Uint8List.fromList([9, 9]));
      final data = await IoDataLoader(files: files).fromDataInfo(_picked('d1'));
      expect(base64Decode(data.imageBase64!), _bytes);
    });

    test('어디에도 없으면 종류만 유지한 빈 항목', () async {
      final data = await IoDataLoader(files: files).fromDataInfo(const DataInfo(id: 'x', fileName: 'x.json'));
      expect(data.fileType, FileType.object);
      expect(data.objectData, isEmpty);
    });

    test('JSON·CSV도 기기 저장소에서 읽는다', () async {
      await files.put('j', Uint8List.fromList(utf8.encode('{"a": 1}')));
      await files.put('c', Uint8List.fromList(utf8.encode('1,2\n3')));
      final loader = IoDataLoader(files: files);
      expect((await loader.fromDataInfo(const DataInfo(id: 'j', fileName: 'j.json'))).objectData, {'a': 1});
      expect((await loader.fromDataInfo(const DataInfo(id: 'c', fileName: 'c.csv'))).seriesData, [1, 2, 3]);
    });
  });

  group('삭제 시 기기 파일 정리', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(overrides: [storageHelperProvider.overrideWithValue(storage), localFileStoreProvider.overrideWithValue(files)]);
    });
    tearDown(() => container.dispose());

    test('데이터를 지우면 그 파일만, 프로젝트를 지우면 전부 지운다', () async {
      storage.projects = [
        _project([_picked('d1'), _picked('d2'), _picked('d3')]),
      ];
      await files.put('d1', _bytes);
      await files.put('d2', _bytes);
      await files.put('d3', _bytes);
      final list = await container.read(projectListProvider.future);

      final provider = projectEditorProvider(list.single);
      container.listen(provider, (_, __) {});
      expect(await container.read(provider.notifier).removeDataInfoAt(0), isTrue);
      expect(files.data.keys, {'d2', 'd3'});

      await container.read(projectListProvider.notifier).remove('p1');
      expect(files.data, isEmpty);
    });
  });
}

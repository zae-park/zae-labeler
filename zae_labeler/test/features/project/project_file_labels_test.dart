// test/features/project/project_file_labels_test.dart
//
// 프로젝트 파일(설정 JSON)로 다른 기기에 옮길 때 라벨이 함께 따라가는지.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/project/project.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';

import '../../support/in_memory_storage_helper.dart';

void main() {
  final project = Project(
    id: 'p1',
    name: 'P',
    mode: LabelingMode.boundingBox,
    classes: const ['car', 'person'],
    dataInfos: const [
      DataInfo(id: 'd0', fileName: 'a.png'),
      DataInfo(id: 'd1', fileName: 'b.png'),
    ],
  );
  final box = BoundingBoxLabelModel(
    dataId: 'd0',
    labeledAt: DateTime(2026),
    label: const [BoundingBox(classLabel: 'car', x: 0.1, y: 0.2, w: 0.3, h: 0.4)],
  );

  test('설정 JSON에 담은 라벨이 다시 읽힌다', () {
    final json = jsonDecode(jsonEncode(project.copyWith(labels: [box]).toJson()));
    final back = Project.fromJson(json);
    expect(back.labels.single, isA<BoundingBoxLabelModel>());
    expect((back.labels.single as BoundingBoxLabelModel).label!.single.classLabel, 'car');
  });

  test('가져오기: 파일 속 라벨은 라벨 저장소로, 프로젝트 목록에는 라벨 없이', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = InMemoryStorageHelper();
    final c = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(storage),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(c.dispose);
    await c.read(projectListProvider.future);

    final imported = Project.fromJson(jsonDecode(jsonEncode(project.copyWith(labels: [box]).toJson())));
    final count = await c.read(projectListProvider.notifier).importProject(imported);

    expect(count, 1);
    expect(storage.stored('p1', 'd0'), isA<BoundingBoxLabelModel>());
    expect(storage.projects.single.labels, isEmpty);
  });
}

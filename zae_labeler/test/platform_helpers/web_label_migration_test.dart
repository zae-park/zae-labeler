@TestOn('browser')
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_browser.dart';

import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/platform_helpers/storage/web_local_store.dart';
import 'package:zae_labeler/src/platform_helpers/storage/web_storage_helper.dart';
import 'package:zae_labeler/src/platform_helpers/web/browser.dart';

/// 예전 앱 버전이 쓰던 포맷 그대로: 프로젝트당 배열 1개.
void _seedLegacy(String projectId, List<LabelModel> labels) {
  BrowserStorage.set(
    'zae_labeler:labels:$projectId',
    jsonEncode([
      for (final m in labels)
        {
          'data_id': m.dataId,
          'data_path': m.dataPath,
          'mode': m.mode.name,
          'labeled_at': m.labeledAt.toIso8601String(),
          'label_data': LabelModelConverter.toJson(m),
        },
    ]),
  );
}

Iterable<String> _keys(String prefix) => BrowserStorage.keys.where((k) => k.startsWith(prefix));

void main() {
  // 테스트마다 새 IndexedDB를 써서 서로 간섭하지 않게 합니다(실제 앱과 같은 열기·마이그레이션 경로).
  var n = 0;
  final opened = <IdbWebLocalStore>[];
  late String dbName;

  Future<StorageHelperImpl> newHelper() async {
    final idb = IdbWebLocalStore(idbFactoryBrowser, dbName: dbName);
    opened.add(idb);
    return StorageHelperImpl(
      local: await openWebLocalStore(idb: idb, fallback: KeyValueWebLocalStore(LocalStorageBackend())),
    );
  }

  setUp(() {
    dbName = 'zae_test_data_${DateTime.now().microsecondsSinceEpoch}_${n++}';
    for (final k in _keys('zae_labeler:').toList()) {
      BrowserStorage.remove(k);
    }
  });

  tearDown(() async {
    for (final s in opened) {
      await s.close();
    }
    opened.clear();
    await idbFactoryBrowser.deleteDatabase(dbName);
  });

  test('예전 포맷 라벨이 첫 접근 시 그대로 읽히고 항목별 키로 옮겨진다', () async {
    final t = DateTime(2025, 1, 1);
    _seedLegacy('p1', [
      SingleClassificationLabelModel(dataId: 'a', label: 'cat', labeledAt: t),
      SingleClassificationLabelModel(dataId: 'b', label: 'dog', labeledAt: t),
    ]);

    final helper = await newHelper();
    final labels = await helper.loadAllLabelModels('p1');

    expect({for (final l in labels) l.dataId: l.label}, {'a': 'cat', 'b': 'dog'});
    expect(BrowserStorage.get('zae_labeler:labels:p1'), isNull, reason: 'localStorage에서는 지워짐');
    expect(_keys('zae_labeler:labels:'), isEmpty, reason: 'IndexedDB로 옮겨져 localStorage에 남지 않음');
    expect(await opened.single.countLabels('p1'), 2);
  });

  test('세그멘테이션·교차 라벨도 손실 없이 옮겨진다', () async {
    final t = DateTime(2025, 1, 1);
    _seedLegacy('seg', [
      MultiClassSegmentationLabelModel(
        dataId: 'img',
        labeledAt: t,
        label: const SegmentationData(
          segments: {
            'road': Segment(indices: {(0, 0), (1, 0)}, classLabel: 'road'),
          },
        ),
      ),
    ]);
    _seedLegacy('cross', [
      CrossClassificationLabelModel(
        dataId: 'a_b',
        labeledAt: t,
        label: const CrossDataPair(sourceId: 'a', targetId: 'b', relation: 'same'),
      ),
    ]);

    final helper = await newHelper();
    final seg = await helper.loadLabelData('seg', 'img', '', LabelingMode.multiClassSegmentation);
    final cross = await helper.loadLabelData('cross', 'a_b', '', LabelingMode.crossClassification);

    expect((seg.label as SegmentationData).segments['road']!.indices, {(0, 0), (1, 0)});
    expect((cross.label as CrossDataPair).relation, 'same');
  });

  test('마이그레이션 후 저장·교체·삭제가 새 포맷으로 동작한다', () async {
    final t = DateTime(2025, 1, 1);
    _seedLegacy('p2', [SingleClassificationLabelModel(dataId: 'a', label: 'cat', labeledAt: t)]);
    final helper = await newHelper();

    await helper.saveLabelData('p2', 'b', '', SingleClassificationLabelModel(dataId: 'b', label: 'dog', labeledAt: t));
    expect((await helper.loadAllLabelModels('p2')).map((l) => l.dataId).toSet(), {'a', 'b'});
    expect(BrowserStorage.get('zae_labeler:labels:p2'), isNull);

    await helper.saveAllLabels('p2', [SingleClassificationLabelModel(dataId: 'c', label: 'cat', labeledAt: t)]);
    expect((await helper.loadAllLabelModels('p2')).map((l) => l.dataId), ['c']);

    await helper.deleteProjectLabels('p2');
    expect(await helper.loadAllLabelModels('p2'), isEmpty);
    expect(await opened.single.countLabels('p2'), 0);
  });

  test('예전 localStorage 프로젝트 목록도 IndexedDB로 옮겨지고, 새로 열어도 유지된다', () async {
    BrowserStorage.set('zae_labeler:project_registry', '[{"id":"p9","name":"Old","mode":"singleClassification","classes":["a"],"dataInfos":[]}]');
    final helper = await newHelper();
    expect((await helper.loadProjectList()).single.name, 'Old');
    expect(BrowserStorage.get('zae_labeler:project_registry'), isNull);

    final reopened = await newHelper();
    expect((await reopened.loadProjectList()).single.id, 'p9');
  });
}

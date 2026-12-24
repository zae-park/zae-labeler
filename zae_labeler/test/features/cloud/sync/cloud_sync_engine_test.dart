// test/features/cloud/sync/cloud_sync_engine_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/cloud/application/cloud_sync_engine.dart';
import 'package:zae_labeler/src/infra/storage/sync_tracker.dart';

import '../../../support/in_memory_storage_helper.dart';
import '../../../support/memory_cloud_sync_remote.dart';

Project _project({String id = 'p1', String name = 'P', int items = 3, LabelingMode mode = LabelingMode.singleClassification}) => Project(
  id: id,
  name: name,
  mode: mode,
  classes: const ['cat', 'dog'],
  dataInfos: [for (var i = 0; i < items; i++) DataInfo(id: 'd$i', fileName: 'f$i.png')],
);

LabelModel _label(String id, String v, DateTime t) => SingleClassificationLabelModel(dataId: id, label: v, labeledAt: t);

/// 한 기기: 로컬 저장소 + 변경 기록 + 동기화 엔진
class _Device {
  _Device(this.remote, SharedPreferences prefs) : local = InMemoryStorageHelper(), tracker = SyncTracker(prefs) {
    app = SyncTrackingStorageHelper(local, tracker);
    engine = CloudSyncEngine(local: local, remote: remote, tracker: tracker);
  }

  final MemoryCloudSyncRemote remote;
  final InMemoryStorageHelper local;
  final SyncTracker tracker;

  /// 앱 코드가 쓰는 저장소(변경 기록)
  late final SyncTrackingStorageHelper app;
  late final CloudSyncEngine engine;

  Future<Map<String, String?>> labels(String pid) async => {for (final m in await local.loadAllLabelModels(pid)) m.dataId: m.label as String?};
}

void main() {
  late MemoryCloudSyncRemote remote;
  final t0 = DateTime(2025, 1, 1);

  setUp(() {
    remote = MemoryCloudSyncRemote();
  });

  Future<_Device> device([Map<String, Object> prefs = const {}]) async {
    SharedPreferences.setMockInitialValues(prefs);
    return _Device(remote, await SharedPreferences.getInstance());
  }

  test('묶음 번호는 기기와 상관없이 같고 범위 안', () {
    expect(CloudSyncEngine.bucketOf('abc', 7), CloudSyncEngine.bucketOf('abc', 7));
    for (var i = 0; i < 100; i++) {
      expect(CloudSyncEngine.bucketOf('id$i', 3), inInclusiveRange(0, 2));
    }
    expect(CloudSyncEngine.bucketCountFor(0), 1);
    expect(CloudSyncEngine.bucketCountFor(401), 3);
    expect(CloudSyncEngine.bucketCountFor(1000000), CloudSyncEngine.maxBuckets);
  });

  test('처음 동기화: 라벨 450개를 문서 몇 개로 올린다(라벨마다 문서 쓰던 방식은 450회)', () async {
    final a = await device();
    await a.app.saveProjectList([_project(items: 450)]);
    for (var i = 0; i < 450; i++) {
      await a.app.saveLabelData('p1', 'd$i', '', _label('d$i', 'cat', t0));
    }

    final r = await a.engine.syncAll();

    expect(remote.labelsOf('p1'), hasLength(450));
    expect(remote.bucketCounts['p1'], 3);
    expect(remote.writes, 4, reason: '묶음 3개 + 프로젝트 문서 1개');
    expect(r.labelsUp, 450);
    expect(a.tracker.hasPending, isFalse);
  });

  test('라벨 하나만 바꾸면 그 묶음 하나만 쓴다(프로젝트 문서는 그대로)', () async {
    final a = await device();
    await a.app.saveProjectList([_project(items: 450)]);
    for (var i = 0; i < 450; i++) {
      await a.app.saveLabelData('p1', 'd$i', '', _label('d$i', 'cat', t0));
    }
    await a.engine.syncAll();
    remote.writes = 0;

    await a.app.saveLabelData('p1', 'd7', '', _label('d7', 'dog', t0.add(const Duration(hours: 1))));
    expect(a.tracker.dirty, {'p1'});
    expect(a.tracker.infoDirty, isEmpty);
    final r = await a.engine.syncPending();

    expect(remote.writes, 1);
    expect(r.labelsUp, 1);
    expect(remote.labelsOf('p1')['d7']!['label_data'], isNotNull);
    expect(CloudSyncEngine.modelOf(remote.labelsOf('p1')['d7']!, LabelingMode.singleClassification).label, 'dog');
  });

  test('바뀐 것이 없으면 아무것도 쓰지 않는다', () async {
    final a = await device();
    await a.app.saveProjectList([_project()]);
    await a.app.saveLabelData('p1', 'd0', '', _label('d0', 'cat', t0));
    await a.engine.syncAll();
    remote.writes = 0;
    await a.engine.syncAll();
    expect(remote.writes, 0);
  });

  test('다른 기기: 프로젝트와 라벨을 받아오고, 같은 항목은 나중에 라벨링한 값이 이긴다', () async {
    final a = await device();
    await a.app.saveProjectList([_project()]);
    await a.app.saveLabelData('p1', 'd0', '', _label('d0', 'cat', t0));
    await a.app.saveLabelData('p1', 'd1', '', _label('d1', 'cat', t0));
    await a.engine.syncAll();

    final b = await device();
    final r = await b.engine.syncAll();
    expect(r.projectsDown, 1);
    expect((await b.local.loadProjectList()).single.name, 'P');
    expect(await b.labels('p1'), {'d0': 'cat', 'd1': 'cat'});

    // A는 d0을 나중에 dog로, B는 d1을 나중에 dog로 + d0을 더 먼저 다른 값으로
    await a.app.saveLabelData('p1', 'd0', '', _label('d0', 'dog', t0.add(const Duration(minutes: 10))));
    await b.app.saveLabelData('p1', 'd0', '', _label('d0', 'cat', t0.add(const Duration(minutes: 5))));
    await b.app.saveLabelData('p1', 'd1', '', _label('d1', 'dog', t0.add(const Duration(minutes: 7))));
    await a.engine.syncPending();
    await b.engine.syncPending();
    await a.engine.syncAll();

    expect(await a.labels('p1'), {'d0': 'dog', 'd1': 'dog'});
    expect(await b.labels('p1'), {'d0': 'dog', 'd1': 'dog'});
  });

  test('프로젝트 정보: 이 기기에서 안 바꿨으면 원격 내용을 받는다', () async {
    final a = await device();
    await a.app.saveProjectList([_project()]);
    await a.engine.syncAll();
    final b = await device();
    await b.engine.syncAll();

    await a.app.saveProject(_project(name: 'Renamed'));
    await a.engine.syncPending();
    final r = await b.engine.syncAll();

    expect(r.projectsDown, 1);
    expect((await b.local.loadProjectList()).single.name, 'Renamed');
  });

  test('라벨을 모두 지운 프로젝트(모드 변경)는 원격의 예전 라벨이 되살아나지 않는다', () async {
    final a = await device();
    await a.app.saveProjectList([_project()]);
    await a.app.saveLabelData('p1', 'd0', '', _label('d0', 'cat', t0));
    await a.engine.syncAll();

    await a.app.deleteProjectLabels('p1');
    await a.engine.syncPending();

    expect(remote.labelsOf('p1'), isEmpty);
    expect(await a.labels('p1'), isEmpty);
  });

  test('지운 프로젝트는 원격에서도 지운다', () async {
    final a = await device();
    await a.app.saveProjectList([_project()]);
    await a.app.saveLabelData('p1', 'd0', '', _label('d0', 'cat', t0));
    await a.engine.syncAll();

    await a.app.deleteProject('p1');
    await a.app.saveProjectList([]);
    await a.engine.syncPending();

    expect(remote.projects, isEmpty);
    expect(remote.buckets['p1'], isNull);
    expect(a.tracker.hasPending, isFalse);
  });

  test('예전 방식(라벨마다 문서)의 클라우드 데이터를 받아 묶음 방식으로 옮긴다', () async {
    remote.projects['old'] = CloudSyncEngine.projectJson(_project(id: 'old', name: 'Old'));
    remote.bucketCounts['old'] = null;
    remote.legacy['old'] = [CloudSyncEngine.entryOf(_label('d0', 'dog', t0))];

    final b = await device();
    await b.engine.syncAll();

    expect((await b.local.loadProjectList()).single.name, 'Old');
    expect(await b.labels('old'), {'d0': 'dog'});
    expect(remote.bucketCounts['old'], 1, reason: '프로젝트 문서가 묶음 방식으로 바뀜');
    expect(remote.labelsOf('old').keys, ['d0']);
  });

  test('변경 기록은 앱을 다시 열어도 남는다', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final t = SyncTracker(prefs);
    await t.markDirty('p1');
    await t.markInfoDirty('p2');
    await t.markLabelsReset('p3');
    await t.markDeleted('p4');

    final again = SyncTracker(prefs);
    expect(again.dirty, {'p1', 'p2', 'p3'});
    expect(again.infoDirty, {'p2'});
    expect(again.resetAt.keys, ['p3']);
    expect(again.deleted, {'p4'});
    expect(again.pendingCount, 4);
  });
}

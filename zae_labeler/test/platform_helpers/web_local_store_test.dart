// test/platform_helpers/web_local_store_test.dart
//
// 웹 로컬 저장소(IndexedDB)와 localStorage → IndexedDB 마이그레이션. 메모리 IndexedDB로 VM에서 검증합니다.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb.dart';
import 'package:idb_shim/idb_client_memory.dart';

import 'package:zae_labeler/src/platform_helpers/storage/local_label_store.dart';
import 'package:zae_labeler/src/platform_helpers/storage/web_local_store.dart';

Map<String, dynamic> _e(String id, String label) => {'data_id': id, 'mode': 'singleClassification', 'label_data': label};

/// IndexedDB를 열 수 없는 브라우저 흉내.
class _BrokenFactory implements IdbFactory {
  @override
  Future<Database> open(String dbName, {int? version, OnUpgradeNeededFunction? onUpgradeNeeded, OnBlockedFunction? onBlocked}) =>
      Future.error(StateError('IndexedDB disabled'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late IdbFactory factory;
  late IdbWebLocalStore idb;
  late MemoryKeyValueBackend kv;
  late KeyValueWebLocalStore legacy;

  setUp(() {
    factory = newIdbFactoryMemory();
    idb = IdbWebLocalStore(factory);
    kv = MemoryKeyValueBackend();
    legacy = KeyValueWebLocalStore(kv);
  });

  group('IdbWebLocalStore', () {
    test('라벨: 저장·교체·프로젝트 단위 조회·삭제, 다른 프로젝트와 섞이지 않음', () async {
      await idb.saveLabel('p1', _e('a', 'x'));
      await idb.saveLabel('p1', _e('b', 'y'));
      await idb.saveLabel('p1', _e('a', 'z'));
      await idb.saveLabel('p10', _e('a', 'other'));
      await idb.saveLabel('p', _e('a', 'prefix'));

      expect((await idb.loadLabel('p1', 'a'))?['label_data'], 'z');
      expect((await idb.loadAllLabels('p1')).map((e) => e['data_id']).toSet(), {'a', 'b'});
      expect(await idb.loadAllLabels('p10'), hasLength(1));
      expect(await idb.loadAllLabels('p'), hasLength(1));

      await idb.replaceAllLabels('p1', [_e('c', 'w')]);
      expect((await idb.loadAllLabels('p1')).single['data_id'], 'c');

      await idb.deleteAllLabels('p1');
      expect(await idb.loadAllLabels('p1'), isEmpty);
      expect(await idb.loadAllLabels('p10'), hasLength(1), reason: '다른 프로젝트는 그대로');
    });

    test('프로젝트 목록은 다시 열어도 유지된다', () async {
      await idb.saveRegistry([
        {'id': 'p1', 'name': 'A'},
      ]);
      await idb.close();
      expect(await IdbWebLocalStore(factory).loadRegistry(), [
        {'id': 'p1', 'name': 'A'},
      ]);
    });

    test('localStorage 한도(약 5MB)를 넘는 양도 저장된다', () async {
      final big = 'x' * 1000; // 1KB × 6000 ≈ 6MB
      await idb.replaceAllLabels('p', [
        for (var i = 0; i < 6000; i++) {'data_id': 'd$i', 'label_data': big},
      ]);
      expect(await idb.countLabels('p'), 6000);
      await idb.saveLabel('p', {'data_id': 'one-more', 'label_data': big});
      expect((await idb.loadLabel('p', 'one-more'))?['label_data'], big);
    });
  });

  group('마이그레이션', () {
    test('예전 v1 배열·v2 항목 키·프로젝트 목록·스냅샷을 옮기고 localStorage를 비운다', () async {
      kv.set(
        'zae_labeler:project_registry',
        jsonEncode([
          {'id': 'p1', 'name': 'A'},
        ]),
      );
      kv.set('zae_labeler:project_config_snapshots', '[]');
      kv.set('zae_labeler:labels:p1', jsonEncode([_e('a', 'v1'), _e('b', 'v1')]));
      kv.set('zae_labeler:labels:v2:p2:c', jsonEncode(_e('c', 'v2')));
      kv.set('unrelated', 'keep');

      final r = await migrateKeyValueToIdb(legacy, idb);

      expect(r.moved, isTrue);
      expect(r.projects, 1);
      expect(r.labels, 3);
      expect((await idb.loadRegistry())!.single['name'], 'A');
      expect((await idb.loadAllLabels('p1')).map((e) => e['data_id']).toSet(), {'a', 'b'});
      expect((await idb.loadLabel('p2', 'c'))?['label_data'], 'v2');
      expect(kv.data.keys, ['unrelated'], reason: '앱 키만 지우고 다른 키는 그대로');
    });

    test('옮길 것이 없으면 아무것도 하지 않는다', () async {
      expect((await migrateKeyValueToIdb(legacy, idb)).moved, isFalse);
    });

    test('IndexedDB에 이미 있는 값(더 최신)은 덮어쓰지 않는다', () async {
      await idb.saveLabel('p1', _e('a', 'new'));
      await idb.saveRegistry([
        {'id': 'new'},
      ]);
      kv.set('zae_labeler:labels:v2:p1:a', jsonEncode(_e('a', 'old')));
      kv.set(
        'zae_labeler:project_registry',
        jsonEncode([
          {'id': 'old'},
        ]),
      );

      await migrateKeyValueToIdb(legacy, idb);
      expect((await idb.loadLabel('p1', 'a'))?['label_data'], 'new');
      expect((await idb.loadRegistry())!.single['id'], 'new');
    });

    test('openWebLocalStore: IndexedDB를 열 수 없으면 localStorage로 동작한다', () async {
      kv.set('zae_labeler:labels:v2:p1:a', jsonEncode(_e('a', 'x')));
      final store = await openWebLocalStore(idb: IdbWebLocalStore(_BrokenFactory()), fallback: legacy);
      expect(store, same(legacy));
      expect((await store.loadLabel('p1', 'a'))?['label_data'], 'x');
    });

    test('openWebLocalStore: 정상이면 옮긴 뒤 IndexedDB를 쓴다', () async {
      kv.set('zae_labeler:labels:v2:p1:a', jsonEncode(_e('a', 'x')));
      final store = await openWebLocalStore(idb: idb, fallback: legacy);
      expect(store, same(idb));
      expect(kv.data, isEmpty);
      expect((await store.loadLabel('p1', 'a'))?['label_data'], 'x');
    });
  });
}

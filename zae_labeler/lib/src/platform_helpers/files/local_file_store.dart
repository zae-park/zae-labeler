// lib/src/platform_helpers/files/local_file_store.dart
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:idb_shim/idb.dart';

/// 데이터 파일(이미지·JSON·CSV)의 **원본 바이트를 기기에 보관**하는 저장소.
///
/// 이 앱은 "로컬 우선" 방식입니다. 클라우드(Firestore)에는 프로젝트 정보와 라벨만 올리고,
/// 데이터 파일은 사용자의 기기에만 둡니다.
/// - 웹: 브라우저 IndexedDB ([IdbLocalFileStore])
/// - 데스크톱/모바일: 앱 데이터 폴더의 파일 (`local_file_store_io.dart`)
///   (파일 선택기가 원본 경로를 쓰므로, 경로가 없는 데이터(웹에서 가져온 설정 등)만 여기 보관됩니다)
///
/// 키는 [DataInfo.id] (UUID)입니다.
abstract class LocalFileStore {
  Future<void> put(String dataId, Uint8List bytes, {String? mimeType});

  /// 없으면 null.
  Future<Uint8List?> get(String dataId);

  Future<void> delete(String dataId);

  /// 보관한 원본이 있는지(내용을 읽지 않고 확인할 수 있으면 구현이 덮어씁니다).
  Future<bool> has(String dataId) async => await get(dataId) != null;

  Future<void> deleteAll(Iterable<String> dataIds) async {
    for (final id in dataIds) {
      await delete(id);
    }
  }
}

/// 메모리 구현(테스트용). 앱을 다시 켜면 사라집니다.
class MemoryLocalFileStore extends LocalFileStore {
  final Map<String, Uint8List> data = {};

  @override
  Future<void> put(String dataId, Uint8List bytes, {String? mimeType}) async => data[dataId] = Uint8List.fromList(bytes);

  @override
  Future<Uint8List?> get(String dataId) async => data[dataId];

  @override
  Future<void> delete(String dataId) async => data.remove(dataId);
}

/// IndexedDB 구현. 웹은 브라우저 IndexedDB, 테스트는 `idbFactoryMemory`를 넣어 씁니다.
class IdbLocalFileStore extends LocalFileStore {
  IdbLocalFileStore(this.factory, {this.dbName = 'zae_labeler_files'});

  final IdbFactory factory;
  final String dbName;

  static const _store = 'files';
  Future<Database>? _db;

  Future<Database> get _database => _db ??= factory.open(
    dbName,
    version: 1,
    onUpgradeNeeded: (e) {
      if (!e.database.objectStoreNames.contains(_store)) e.database.createObjectStore(_store);
    },
  );

  /// 열린 연결을 닫습니다(다음 호출 때 다시 엽니다). DB 삭제 전에는 반드시 닫아야 합니다.
  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null) (await db).close();
  }

  @override
  Future<void> put(String dataId, Uint8List bytes, {String? mimeType}) async {
    final db = await _database;
    final txn = db.transaction(_store, idbModeReadWrite);
    await txn.objectStore(_store).put({'bytes': bytes, 'mime': mimeType, 'saved_at': DateTime.now().toIso8601String()}, dataId);
    await txn.completed;
  }

  @override
  Future<Uint8List?> get(String dataId) async {
    final db = await _database;
    final txn = db.transaction(_store, idbModeReadOnly);
    final value = await txn.objectStore(_store).getObject(dataId);
    await txn.completed;
    if (value is! Map) return null;
    final bytes = value['bytes'];
    if (bytes is Uint8List) return bytes;
    if (bytes is List) return Uint8List.fromList(bytes.cast<int>());
    debugPrint('⚠️ [IdbLocalFileStore] unexpected value type for $dataId: ${bytes.runtimeType}');
    return null;
  }

  @override
  Future<bool> has(String dataId) async {
    final db = await _database;
    final txn = db.transaction(_store, idbModeReadOnly);
    final key = await txn.objectStore(_store).getKey(dataId);
    await txn.completed;
    return key != null;
  }

  @override
  Future<void> delete(String dataId) async {
    final db = await _database;
    final txn = db.transaction(_store, idbModeReadWrite);
    await txn.objectStore(_store).delete(dataId);
    await txn.completed;
  }

  @override
  Future<void> deleteAll(Iterable<String> dataIds) async {
    final ids = dataIds.toList();
    if (ids.isEmpty) return;
    final db = await _database;
    final txn = db.transaction(_store, idbModeReadWrite);
    final store = txn.objectStore(_store);
    for (final id in ids) {
      await store.delete(id);
    }
    await txn.completed;
  }
}

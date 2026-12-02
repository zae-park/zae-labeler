// lib/src/platform_helpers/storage/web_local_store.dart
//
// 웹(로그인하지 않은 상태)의 로컬 저장소: 프로젝트 목록·설계도 스냅샷·라벨.
//
// - 기본은 IndexedDB([IdbWebLocalStore]). localStorage는 브라우저당 약 5MB라
//   데이터가 많은 프로젝트의 라벨이 쌓이면 저장이 막히지만, IndexedDB는 디스크 여유 공간까지 쓸 수 있습니다.
// - IndexedDB를 열 수 없는 브라우저(일부 사생활 보호 모드 등)는 예전처럼 localStorage([KeyValueWebLocalStore])를 씁니다.
// - 예전 버전이 localStorage에 남긴 데이터는 첫 실행 때 [migrateKeyValueToIdb]가 옮깁니다(복사 → 확인 → 삭제).
//
// 순수 Dart(idb_shim)라 VM 테스트에서는 메모리 IndexedDB로 검증합니다.
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:idb_shim/idb.dart';

import 'local_label_store.dart';

/// 웹 로컬 저장소 계약(비동기). 값은 JSON 호환 Map/List입니다.
abstract class WebLocalStore {
  /// 프로젝트 목록(슬림 JSON 배열). 없으면 null.
  Future<List<dynamic>?> loadRegistry();
  Future<void> saveRegistry(List<dynamic> projects);

  /// 설계도 스냅샷(슬림 JSON 배열).
  Future<void> saveConfigSnapshot(List<dynamic> projects);

  /// 라벨 1건(래퍼 JSON). 같은 data_id면 교체.
  Future<void> saveLabel(String projectId, Map<String, dynamic> entry);
  Future<Map<String, dynamic>?> loadLabel(String projectId, String dataId);
  Future<List<Map<String, dynamic>>> loadAllLabels(String projectId);
  Future<void> replaceAllLabels(String projectId, List<Map<String, dynamic>> entries);
  Future<void> deleteAllLabels(String projectId);
}

// ─────────────────────────────────────────────────────────────────────────────
// IndexedDB
// ─────────────────────────────────────────────────────────────────────────────

/// IndexedDB 구현.
/// - `kv` 스토어: `project_registry`, `project_config_snapshots`, `meta:*`
/// - `labels` 스토어: 키 `{projectId}/{dataId}` → 라벨 래퍼 JSON 문자열 (프로젝트 단위로 범위 조회)
class IdbWebLocalStore implements WebLocalStore {
  IdbWebLocalStore(this.factory, {this.dbName = 'zae_labeler_data'});

  final IdbFactory factory;
  final String dbName;

  static const _kv = 'kv';
  static const _labels = 'labels';
  static const registryKey = 'project_registry';
  static const configKey = 'project_config_snapshots';

  Future<Database>? _db;

  Future<Database> get _database => _db ??= factory.open(
    dbName,
    version: 1,
    onUpgradeNeeded: (e) {
      final db = e.database;
      if (!db.objectStoreNames.contains(_kv)) db.createObjectStore(_kv);
      if (!db.objectStoreNames.contains(_labels)) db.createObjectStore(_labels);
    },
  );

  /// DB를 실제로 엽니다(열 수 없는 환경이면 여기서 예외).
  Future<void> open() async => _database;

  /// 열린 연결을 닫습니다(다음 호출 때 다시 엽니다). DB 삭제 전에는 반드시 닫아야 합니다.
  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null) (await db).close();
  }

  static String _labelKey(String projectId, String dataId) => '$projectId/$dataId';

  /// `{projectId}/` 로 시작하는 모든 키. (`/` 다음 코드 포인트인 `0`을 상한으로 씁니다.)
  static KeyRange _projectRange(String projectId) => KeyRange.bound('$projectId/', '${projectId}0', false, true);

  Future<T> _run<T>(String store, String mode, Future<T> Function(ObjectStore s) body) async {
    final db = await _database;
    final txn = db.transaction(store, mode);
    final result = await body(txn.objectStore(store));
    await txn.completed;
    return result;
  }

  Future<Object?> getKv(String key) => _run(_kv, idbModeReadOnly, (s) => s.getObject(key));
  Future<void> putKv(String key, Object value) => _run(_kv, idbModeReadWrite, (s) => s.put(value, key));

  static List<dynamic>? _decodeList(Object? raw) {
    if (raw is! String) return null;
    try {
      final v = jsonDecode(raw);
      return v is List ? v : null;
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic>? _decodeMap(Object? raw) {
    if (raw is! String) return null;
    try {
      final v = jsonDecode(raw);
      return v is Map ? v.cast<String, dynamic>() : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<dynamic>?> loadRegistry() async => _decodeList(await getKv(registryKey));

  @override
  Future<void> saveRegistry(List<dynamic> projects) => putKv(registryKey, jsonEncode(projects));

  @override
  Future<void> saveConfigSnapshot(List<dynamic> projects) => putKv(configKey, jsonEncode(projects));

  @override
  Future<void> saveLabel(String projectId, Map<String, dynamic> entry) =>
      _run(_labels, idbModeReadWrite, (s) => s.put(jsonEncode(entry), _labelKey(projectId, entry['data_id'] as String)));

  @override
  Future<Map<String, dynamic>?> loadLabel(String projectId, String dataId) async =>
      _decodeMap(await _run(_labels, idbModeReadOnly, (s) => s.getObject(_labelKey(projectId, dataId))));

  @override
  Future<List<Map<String, dynamic>>> loadAllLabels(String projectId) async {
    final values = await _run(_labels, idbModeReadOnly, (s) => s.getAll(_projectRange(projectId)));
    return [for (final v in values) ?_decodeMap(v)];
  }

  @override
  Future<void> replaceAllLabels(String projectId, List<Map<String, dynamic>> entries) => _run(_labels, idbModeReadWrite, (s) async {
    await s.delete(_projectRange(projectId));
    for (final e in entries) {
      await s.put(jsonEncode(e), _labelKey(projectId, e['data_id'] as String));
    }
  });

  @override
  Future<void> deleteAllLabels(String projectId) => _run(_labels, idbModeReadWrite, (s) => s.delete(_projectRange(projectId)));

  /// 여러 프로젝트의 라벨을 한 트랜잭션으로 씁니다(마이그레이션용). 기존 값은 덮어쓰지 않습니다.
  Future<void> putLabelsIfAbsent(Map<String, List<Map<String, dynamic>>> byProject) => _run(_labels, idbModeReadWrite, (s) async {
    for (final MapEntry(key: projectId, value: entries) in byProject.entries) {
      for (final e in entries) {
        final key = _labelKey(projectId, e['data_id'] as String);
        if (await s.getObject(key) == null) await s.put(jsonEncode(e), key);
      }
    }
  });

  /// 라벨 키 개수(마이그레이션 확인용).
  Future<int> countLabels(String projectId) => _run(_labels, idbModeReadOnly, (s) => s.count(_projectRange(projectId)));
}

// ─────────────────────────────────────────────────────────────────────────────
// localStorage (폴백 · 예전 포맷)
// ─────────────────────────────────────────────────────────────────────────────

/// localStorage 등 동기 key-value 위의 구현. IndexedDB를 쓸 수 없을 때의 폴백이자, 예전 데이터의 원본입니다.
class KeyValueWebLocalStore implements WebLocalStore {
  KeyValueWebLocalStore(this.backend, {this.prefix = 'zae_labeler:'}) : labels = LocalLabelStore(backend, prefix: prefix);

  final KeyValueBackend backend;
  final String prefix;
  final LocalLabelStore labels;

  String get registryKey => '${prefix}project_registry';
  String get configKey => '${prefix}project_config_snapshots';

  @override
  Future<List<dynamic>?> loadRegistry() async {
    final raw = backend.get(registryKey);
    if (raw == null) return null;
    final v = jsonDecode(raw);
    return v is List ? v : null;
  }

  @override
  Future<void> saveRegistry(List<dynamic> projects) async => backend.set(registryKey, jsonEncode(projects));

  @override
  Future<void> saveConfigSnapshot(List<dynamic> projects) async => backend.set(configKey, jsonEncode(projects));

  @override
  Future<void> saveLabel(String projectId, Map<String, dynamic> entry) async => labels.save(projectId, entry);

  @override
  Future<Map<String, dynamic>?> loadLabel(String projectId, String dataId) async => labels.load(projectId, dataId);

  @override
  Future<List<Map<String, dynamic>>> loadAllLabels(String projectId) async => labels.loadAll(projectId);

  @override
  Future<void> replaceAllLabels(String projectId, List<Map<String, dynamic>> entries) async => labels.replaceAll(projectId, entries);

  @override
  Future<void> deleteAllLabels(String projectId) async => labels.deleteAll(projectId);

  /// 이 저장소에 라벨이 있는 프로젝트 id(예전 v1 배열과 v2 항목 키 모두).
  @visibleForTesting
  Set<String> labelProjectIds() {
    final v2 = '${prefix}labels:v2:';
    final v1 = '${prefix}labels:';
    final ids = <String>{};
    for (final k in backend.keys) {
      if (k.startsWith(v2)) {
        final rest = k.substring(v2.length);
        final i = rest.indexOf(':');
        if (i > 0) ids.add(rest.substring(0, i));
      } else if (k.startsWith(v1)) {
        ids.add(k.substring(v1.length));
      }
    }
    return ids;
  }

  /// 앱이 이 저장소에 쓴 모든 키(마이그레이션 후 정리용).
  Iterable<String> appKeys() => backend.keys.where((k) => k == registryKey || k == configKey || k.startsWith('${prefix}labels:')).toList();
}

// ─────────────────────────────────────────────────────────────────────────────
// 마이그레이션
// ─────────────────────────────────────────────────────────────────────────────

/// 마이그레이션 결과.
class WebStoreMigrationResult {
  final bool moved;
  final int projects;
  final int labels;
  const WebStoreMigrationResult({required this.moved, this.projects = 0, this.labels = 0});

  @override
  String toString() => 'WebStoreMigrationResult(moved: $moved, projects: $projects, labels: $labels)';
}

/// 예전 localStorage 데이터를 IndexedDB로 옮깁니다.
///
/// 1. IndexedDB에 **먼저 씁니다**(이미 있는 값은 덮어쓰지 않음 — 그 사이 새로 저장한 값이 우선).
/// 2. 옮긴 라벨 수를 다시 세어 확인합니다.
/// 3. 확인되면 localStorage에서 지웁니다.
///
/// 어느 단계에서든 실패하면 localStorage를 지우지 않으므로 데이터가 사라지지 않고, 다음 실행 때 다시 시도합니다.
/// 옮길 것이 없으면 아무것도 하지 않습니다.
Future<WebStoreMigrationResult> migrateKeyValueToIdb(KeyValueWebLocalStore from, IdbWebLocalStore to) async {
  if (from.appKeys().isEmpty) return const WebStoreMigrationResult(moved: false);

  // 1) 프로젝트 목록·스냅샷: IndexedDB에 아직 없을 때만
  final registry = await from.loadRegistry();
  final projectCount = registry?.length ?? 0;
  if (registry != null && await to.loadRegistry() == null) await to.saveRegistry(registry);
  final snapshot = from.backend.get(from.configKey);
  if (snapshot != null && await to.getKv(IdbWebLocalStore.configKey) == null) await to.putKv(IdbWebLocalStore.configKey, snapshot);

  // 2) 라벨: 예전 v1 배열도 LocalLabelStore가 합쳐서 읽어 줍니다.
  final byProject = <String, List<Map<String, dynamic>>>{};
  for (final id in from.labelProjectIds()) {
    final entries = from.labels.loadAll(id).where((e) => e['data_id'] is String).toList();
    if (entries.isNotEmpty) byProject[id] = entries;
  }
  await to.putLabelsIfAbsent(byProject);

  // 3) 확인: 프로젝트마다 IndexedDB의 라벨 수가 옮긴 수 이상이어야 함
  var total = 0;
  for (final MapEntry(key: id, value: entries) in byProject.entries) {
    final ids = {for (final e in entries) e['data_id']};
    if (await to.countLabels(id) < ids.length) {
      throw StateError('migration check failed for project $id');
    }
    total += ids.length;
  }

  // 4) 정리 — 읽는 동안 예전 v1 배열이 v2 키로 바뀌었을 수 있으므로 키를 지금 다시 모읍니다.
  for (final k in from.appKeys().toList()) {
    from.backend.remove(k);
  }
  debugPrint('✅ [WebLocalStore] moved $projectCount projects and $total labels from localStorage to IndexedDB');
  return WebStoreMigrationResult(moved: true, projects: projectCount, labels: total);
}

/// IndexedDB를 열고 예전 데이터를 옮긴 뒤 돌려줍니다. IndexedDB를 쓸 수 없으면 [fallback](localStorage)을 돌려줍니다.
/// 마이그레이션이 실패하면 IndexedDB를 쓰되, 아직 옮기지 못한 예전 데이터도 읽히도록 [fallback]과 합친 저장소를 돌려줍니다.
Future<WebLocalStore> openWebLocalStore({required IdbWebLocalStore idb, required KeyValueWebLocalStore fallback}) async {
  try {
    await idb.open();
  } catch (e) {
    debugPrint('⚠️ [WebLocalStore] IndexedDB unavailable, using localStorage: $e');
    return fallback;
  }
  try {
    await migrateKeyValueToIdb(fallback, idb);
    return idb;
  } catch (e) {
    debugPrint('⚠️ [WebLocalStore] migration failed, will retry next launch: $e');
    return _MergedWebLocalStore(idb, fallback);
  }
}

/// 마이그레이션이 덜 끝났을 때: 쓰기는 IndexedDB, 읽기는 IndexedDB 우선 + 예전 데이터 보충.
class _MergedWebLocalStore implements WebLocalStore {
  _MergedWebLocalStore(this.primary, this.legacy);
  final IdbWebLocalStore primary;
  final KeyValueWebLocalStore legacy;

  @override
  Future<List<dynamic>?> loadRegistry() async => await primary.loadRegistry() ?? await legacy.loadRegistry();

  @override
  Future<void> saveRegistry(List<dynamic> projects) => primary.saveRegistry(projects);

  @override
  Future<void> saveConfigSnapshot(List<dynamic> projects) => primary.saveConfigSnapshot(projects);

  @override
  Future<void> saveLabel(String projectId, Map<String, dynamic> entry) => primary.saveLabel(projectId, entry);

  @override
  Future<Map<String, dynamic>?> loadLabel(String projectId, String dataId) async =>
      await primary.loadLabel(projectId, dataId) ?? await legacy.loadLabel(projectId, dataId);

  @override
  Future<List<Map<String, dynamic>>> loadAllLabels(String projectId) async {
    final byId = <Object?, Map<String, dynamic>>{for (final e in await legacy.loadAllLabels(projectId)) e['data_id']: e};
    for (final e in await primary.loadAllLabels(projectId)) {
      byId[e['data_id']] = e;
    }
    return byId.values.toList();
  }

  @override
  Future<void> replaceAllLabels(String projectId, List<Map<String, dynamic>> entries) async {
    await primary.replaceAllLabels(projectId, entries);
    await legacy.deleteAllLabels(projectId);
  }

  @override
  Future<void> deleteAllLabels(String projectId) async {
    await primary.deleteAllLabels(projectId);
    await legacy.deleteAllLabels(projectId);
  }
}

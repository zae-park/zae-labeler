// lib/src/infra/storage/sync_tracker.dart
import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/models/data/data_info.dart';
import '../../core/models/label/label_model.dart';
import '../../core/models/project/project_model.dart';
import 'interface_storage_helper.dart';

/// 아직 클라우드에 올리지 않은 변경 목록(작고 프로젝트 단위).
/// - 바뀐 프로젝트 id(라벨이든 프로젝트 정보든)
/// - 라벨을 모두 지운 시각(모드 변경 등): 이 시각보다 오래된 원격 라벨은 지워진 것으로 봅니다
/// - 지운 프로젝트 id
/// 라벨 하나하나의 목록은 두지 않습니다. 동기화할 때 원격 묶음과 비교해 바뀐 것만 올립니다.
class SyncTracker {
  SyncTracker(this._prefs) {
    _load();
  }

  final SharedPreferences _prefs;
  static const _key = 'cloud_sync_state';

  final Set<String> dirty = {};

  /// [dirty] 중 프로젝트 정보(이름·클래스·데이터 목록 등)가 바뀐 것. 라벨만 바뀌면 프로젝트 문서는 다시 쓰지 않습니다.
  final Set<String> infoDirty = {};

  /// 프로젝트별로 이 기기에서 바꾼 검수 표시 항목. 검수 표시만 바뀌면 [infoDirty]로 두지 않고 항목만 기록해,
  /// 동기화할 때 원격(다른 검수자) 표시 위에 이 항목들만 얹습니다(서로의 표시를 덮어쓰지 않게).
  final Map<String, Set<String>> reviewDirty = {};
  final Map<String, DateTime> resetAt = {};
  final Set<String> deleted = {};
  DateTime? lastSyncedAt;

  /// 프로젝트별 마지막 동기화 시각(라벨 충돌을 가릴 때 기준)
  final Map<String, DateTime> syncedAt = {};

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      dirty.addAll((j['dirty'] as List? ?? const []).cast<String>());
      infoDirty.addAll((j['info_dirty'] as List? ?? const []).cast<String>());
      deleted.addAll((j['deleted'] as List? ?? const []).cast<String>());
      (j['review_dirty'] as Map? ?? const {}).forEach((k, v) {
        if (v is List) reviewDirty['$k'] = {for (final id in v) '$id'};
      });
      (j['reset'] as Map? ?? const {}).forEach((k, v) {
        final t = DateTime.tryParse('$v');
        if (t != null) resetAt['$k'] = t;
      });
      lastSyncedAt = DateTime.tryParse('${j['last_synced_at']}');
      (j['synced'] as Map? ?? const {}).forEach((k, v) {
        final t = DateTime.tryParse('$v');
        if (t != null) syncedAt['$k'] = t;
      });
    } catch (_) {
      // 읽을 수 없으면 비운 상태로 시작(다음 전체 동기화가 원격과 비교해 맞춥니다)
    }
  }

  Future<void> _save() => _prefs.setString(
    _key,
    jsonEncode({
      'dirty': dirty.toList(),
      'info_dirty': infoDirty.toList(),
      'deleted': deleted.toList(),
      if (reviewDirty.isNotEmpty) 'review_dirty': reviewDirty.map((k, v) => MapEntry(k, v.toList())),
      'reset': resetAt.map((k, v) => MapEntry(k, v.toIso8601String())),
      'last_synced_at': lastSyncedAt?.toIso8601String(),
      'synced': syncedAt.map((k, v) => MapEntry(k, v.toIso8601String())),
    }),
  );

  bool get hasPending => dirty.isNotEmpty || deleted.isNotEmpty;
  int get pendingCount => dirty.length + deleted.length;

  /// 라벨이 바뀜.
  Future<void> markDirty(String projectId) async {
    if (dirty.add(projectId)) await _save();
  }

  /// 프로젝트 정보가 바뀜.
  Future<void> markInfoDirty(String projectId) async {
    final a = dirty.add(projectId);
    final b = infoDirty.add(projectId);
    if (a || b) await _save();
  }

  /// 검수 표시만 바뀜([ids] 항목).
  Future<void> markReviewDirty(String projectId, Iterable<String> ids) async {
    if (ids.isEmpty) return;
    dirty.add(projectId);
    (reviewDirty[projectId] ??= {}).addAll(ids);
    await _save();
  }

  Future<void> markLabelsReset(String projectId) async {
    dirty.add(projectId);
    resetAt[projectId] = DateTime.now();
    await _save();
  }

  Future<void> markDeleted(String projectId) async {
    dirty.remove(projectId);
    infoDirty.remove(projectId);
    reviewDirty.remove(projectId);
    resetAt.remove(projectId);
    syncedAt.remove(projectId);
    deleted.add(projectId);
    await _save();
  }

  /// 프로젝트를 맞춘 뒤 부릅니다. [syncedAt]을 주면 그 시각을 이 프로젝트의 마지막 동기화로 기록합니다.
  Future<void> clearProject(String projectId, {DateTime? syncedAt}) async {
    dirty.remove(projectId);
    infoDirty.remove(projectId);
    reviewDirty.remove(projectId);
    resetAt.remove(projectId);
    if (syncedAt != null) this.syncedAt[projectId] = syncedAt;
    await _save();
  }

  Future<void> clearDeleted(String projectId) async {
    if (deleted.remove(projectId)) await _save();
  }

  /// 기록을 모두 비웁니다(이 기기 데이터를 지울 때).
  Future<void> clearAll() async {
    dirty.clear();
    infoDirty.clear();
    reviewDirty.clear();
    resetAt.clear();
    deleted.clear();
    syncedAt.clear();
    lastSyncedAt = null;
    await _save();
  }

  Future<void> setLastSynced(DateTime t) async {
    lastSyncedAt = t;
    await _save();
  }
}

/// 로컬 저장소를 감싸 바뀐 것을 [SyncTracker]에 기록합니다. 읽기·쓰기는 그대로 로컬로 갑니다.
class SyncTrackingStorageHelper implements StorageHelperInterface {
  SyncTrackingStorageHelper(this.inner, this.tracker);

  final StorageHelperInterface inner;
  final SyncTracker tracker;

  // ── 기록하는 쓰기 ──
  @override
  Future<void> saveProjectList(List<Project> projects) async {
    final before = {for (final p in await inner.loadProjectList()) p.id: p};
    await inner.saveProjectList(projects);
    for (final p in projects) {
      await _record(before[p.id], p);
    }
  }

  @override
  Future<void> saveProject(Project project) async {
    final before = (await inner.loadProjectList()).where((p) => p.id == project.id).firstOrNull;
    await inner.saveProject(project);
    await _record(before, project);
  }

  /// 무엇이 바뀌었는지 기록합니다: 검수 표시만 바뀌었으면 그 항목만, 그 밖의 정보가 바뀌었으면 프로젝트 정보.
  Future<void> _record(Project? before, Project after) async {
    if (before == null) return tracker.markInfoDirty(after.id);
    if (_infoJson(before) != _infoJson(after)) await tracker.markInfoDirty(after.id);
    await tracker.markReviewDirty(after.id, before.review.changedIds(after.review));
  }

  static String _infoJson(Project p) => jsonEncode(p.toJson(includeLabels: false)..remove('review'));

  @override
  Future<void> saveLabelData(String projectId, String dataId, String dataPath, LabelModel labelModel) async {
    await inner.saveLabelData(projectId, dataId, dataPath, labelModel);
    await tracker.markDirty(projectId);
  }

  @override
  Future<void> saveAllLabels(String projectId, List<LabelModel> labels) async {
    await inner.saveAllLabels(projectId, labels);
    await tracker.markLabelsReset(projectId);
  }

  @override
  Future<void> deleteProjectLabels(String projectId) async {
    await inner.deleteProjectLabels(projectId);
    await tracker.markLabelsReset(projectId);
  }

  @override
  Future<void> deleteProject(String projectId) async {
    await inner.deleteProject(projectId);
    await tracker.markDeleted(projectId);
  }

  // ── 그대로 전달 ──
  @override
  Future<void> saveProjectConfig(List<Project> projects) => inner.saveProjectConfig(projects);
  @override
  Future<List<Project>> loadProjectFromConfig(String projectConfig) => inner.loadProjectFromConfig(projectConfig);
  @override
  Future<String> downloadProjectConfig(Project project) => inner.downloadProjectConfig(project);
  @override
  Future<List<Project>> loadProjectList() => inner.loadProjectList();
  @override
  Future<LabelModel> loadLabelData(String projectId, String dataId, String dataPath, LabelingMode mode) =>
      inner.loadLabelData(projectId, dataId, dataPath, mode);
  @override
  Future<List<LabelModel>> loadAllLabelModels(String projectId) => inner.loadAllLabelModels(projectId);
  @override
  Future<String> exportAllLabels(Project project, List<LabelModel> labelModels, List<DataInfo> fileDataList) =>
      inner.exportAllLabels(project, labelModels, fileDataList);
  @override
  Future<List<LabelModel>> importAllLabels() => inner.importAllLabels();
  @override
  Future<Uint8List> readDataBytes(DataInfo info) => inner.readDataBytes(info);
  @override
  Future<String?> ensureLocalObjectUrl(DataInfo info) => inner.ensureLocalObjectUrl(info);
  @override
  Future<void> revokeLocalObjectUrl(String url) => inner.revokeLocalObjectUrl(url);
  @override
  Future<void> clearAllCache() => inner.clearAllCache();
}

// test/support/memory_cloud_sync_remote.dart
import 'dart:convert';

import 'package:zae_labeler/src/features/cloud/data/cloud_sync_remote.dart';

/// 메모리 원격 저장소. 문서 쓰기 수를 셉니다(Firestore 과금 단위와 같음).
class MemoryCloudSyncRemote implements CloudSyncRemote {
  final Map<String, Map<String, dynamic>> projects = {};
  final Map<String, int?> bucketCounts = {};
  final Map<String, Map<int, Map<String, Map<String, dynamic>>>> buckets = {};
  final Map<String, List<Map<String, dynamic>>> legacy = {};
  int writes = 0;
  int reads = 0;

  static Map<String, dynamic> _copy(Map v) => (jsonDecode(jsonEncode(v)) as Map).cast<String, dynamic>();
  static Map<String, Map<String, dynamic>> _copyBucket(Map<String, Map<String, dynamic>> v) => {for (final e in v.entries) e.key: _copy(e.value)};

  @override
  Future<List<RemoteProject>> listProjects() async {
    reads += projects.length;
    return [for (final e in projects.entries) RemoteProject(id: e.key, json: _copy(e.value), buckets: bucketCounts[e.key])];
  }

  @override
  Future<RemoteProject?> getProject(String projectId) async {
    reads++;
    final p = projects[projectId];
    return p == null ? null : RemoteProject(id: projectId, json: _copy(p), buckets: bucketCounts[projectId]);
  }

  @override
  Future<void> putProject(String projectId, Map<String, dynamic> json, {required int buckets}) async {
    writes++;
    projects[projectId] = _copy(json);
    bucketCounts[projectId] = buckets;
  }

  @override
  Future<Map<int, Map<String, Map<String, dynamic>>>> getBuckets(String projectId) async {
    final b = buckets[projectId] ?? {};
    reads += b.length;
    return {for (final e in b.entries) e.key: _copyBucket(e.value)};
  }

  @override
  Future<void> putBuckets(String projectId, Map<int, Map<String, Map<String, dynamic>>> next, {Iterable<int> delete = const []}) async {
    final b = buckets.putIfAbsent(projectId, () => {});
    for (final e in next.entries) {
      writes++;
      e.value.isEmpty ? b.remove(e.key) : b[e.key] = _copyBucket(e.value);
    }
    for (final i in delete) {
      if (next.containsKey(i)) continue;
      writes++;
      b.remove(i);
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getLegacyLabels(String projectId) async {
    final l = legacy[projectId] ?? const [];
    reads += l.length;
    return [for (final e in l) _copy(e)];
  }

  @override
  Future<void> deleteProject(String projectId) async {
    writes += 1 + (buckets[projectId]?.length ?? 0);
    projects.remove(projectId);
    bucketCounts.remove(projectId);
    buckets.remove(projectId);
  }

  /// 원격의 모든 라벨(dataId → 래퍼).
  Map<String, Map<String, dynamic>> labelsOf(String projectId) => {for (final b in (buckets[projectId] ?? {}).values) ...b};
}

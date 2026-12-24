// lib/src/features/cloud/sync/firestore_cloud_sync_remote.dart
import 'package:cloud_firestore/cloud_firestore.dart';

import 'cloud_sync_remote.dart';

/// Firestore 구현. 경로는 [CloudSyncRemote] 설명 참고. 보안 규칙: `users/{uid}/**`는 본인만.
class FirestoreCloudSyncRemote implements CloudSyncRemote {
  FirestoreCloudSyncRemote({FirebaseFirestore? firestore, required this.uid}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  /// 실제로 쓸 때 가져옵니다(앱 상태를 만들 때 Firebase를 건드리지 않도록).
  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  final String uid;

  static const layout = 'buckets_v1';

  CollectionReference<Map<String, dynamic>> get _projects => firestore.collection('users').doc(uid).collection('projects');
  CollectionReference<Map<String, dynamic>> _buckets(String pid) => _projects.doc(pid).collection('label_buckets');

  static RemoteProject _toRemote(String id, Map<String, dynamic> data) {
    final json = Map<String, dynamic>.from(data);
    final isBuckets = json.remove('label_layout') == layout;
    final b = json.remove('label_buckets');
    json.remove('updated_at');
    return RemoteProject(id: id, json: json, buckets: isBuckets && b is num ? b.toInt() : null);
  }

  @override
  Future<List<RemoteProject>> listProjects() async {
    final snap = await _projects.get();
    return [for (final d in snap.docs) _toRemote(d.id, d.data())];
  }

  @override
  Future<RemoteProject?> getProject(String projectId) async {
    final d = await _projects.doc(projectId).get();
    final data = d.data();
    return data == null ? null : _toRemote(d.id, data);
  }

  @override
  Future<void> putProject(String projectId, Map<String, dynamic> json, {required int buckets}) =>
      _projects.doc(projectId).set({...json, 'label_layout': layout, 'label_buckets': buckets, 'updated_at': FieldValue.serverTimestamp()});

  @override
  Future<Map<int, Map<String, Map<String, dynamic>>>> getBuckets(String projectId) async {
    final snap = await _buckets(projectId).get();
    final out = <int, Map<String, Map<String, dynamic>>>{};
    for (final d in snap.docs) {
      final i = int.tryParse(d.id);
      final labels = d.data()['labels'];
      if (i == null || labels is! Map) continue;
      out[i] = {
        for (final e in labels.entries)
          if (e.value is Map) '${e.key}': Map<String, dynamic>.from(e.value as Map),
      };
    }
    return out;
  }

  @override
  Future<void> putBuckets(String projectId, Map<int, Map<String, Map<String, dynamic>>> buckets, {Iterable<int> delete = const []}) async {
    final ops = <void Function(WriteBatch)>[
      for (final e in buckets.entries)
        e.value.isEmpty ? (b) => b.delete(_buckets(projectId).doc('${e.key}')) : (b) => b.set(_buckets(projectId).doc('${e.key}'), {'labels': e.value}),
      for (final i in delete)
        if (!buckets.containsKey(i)) (b) => b.delete(_buckets(projectId).doc('$i')),
    ];
    // Firestore 배치는 500건까지
    for (var i = 0; i < ops.length; i += 450) {
      final batch = firestore.batch();
      for (final op in ops.skip(i).take(450)) {
        op(batch);
      }
      await batch.commit();
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getLegacyLabels(String projectId) async {
    final snap = await _projects.doc(projectId).collection('labels').get();
    return [for (final d in snap.docs) d.data()];
  }

  @override
  Future<void> deleteProject(String projectId) async {
    final buckets = await _buckets(projectId).get();
    final batch = firestore.batch();
    for (final d in buckets.docs) {
      batch.delete(d.reference);
    }
    batch.delete(_projects.doc(projectId));
    await batch.commit();
  }
}

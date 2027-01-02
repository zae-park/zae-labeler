// lib/src/features/cloud/data/firestore_shared_remote.dart
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/models/project/project_model.dart';
import 'cloud_sync_remote.dart';
import '../domain/label_dispute.dart';
import '../domain/shared_project.dart';
import 'shared_remote.dart';

/// Firestore 공동 작업 저장소. 경로와 권한은 firestore.rules 설명 참고.
class FirestoreSharedRemote extends SharedProjectsRemote {
  FirestoreSharedRemote({this.firestoreOverride, required this.uid, required this.userName});

  final FirebaseFirestore? firestoreOverride;
  FirebaseFirestore get firestore => firestoreOverride ?? FirebaseFirestore.instance;

  @override
  final String uid;
  @override
  final String userName;

  static const layout = 'buckets_v1';

  CollectionReference<Map<String, dynamic>> get _projects => firestore.collection('shared_projects');
  CollectionReference<Map<String, dynamic>> get _invites => firestore.collection('invites');
  CollectionReference<Map<String, dynamic>> _buckets(String pid) => _projects.doc(pid).collection('label_buckets');
  CollectionReference<Map<String, dynamic>> _disputes(String pid) => _projects.doc(pid).collection('disputes');
  CollectionReference<Map<String, dynamic>> _submissions(String pid) => _projects.doc(pid).collection('submissions');

  RemoteProject? _toRemote(String id, Map<String, dynamic> d) {
    final meta = SharedProjectMeta.fromDoc(id, d);
    if (meta != null) metas[id] = meta;
    final json = d['project'];
    if (json is! Map) return null;
    final b = d['label_buckets'];
    return RemoteProject(id: id, json: Map<String, dynamic>.from(json), buckets: b is num ? b.toInt() : 1);
  }

  static bool _denied(Object e) => e is FirebaseException && (e.code == 'permission-denied' || e.code == 'not-found');

  @override
  Future<List<RemoteProject>> listProjects() async {
    final snap = await _projects.where('member_ids', arrayContains: uid).get();
    listed
      ..clear()
      ..addAll(snap.docs.map((d) => d.id));
    return [
      for (final d in snap.docs)
        if (_toRemote(d.id, d.data()) case final r?) r,
    ];
  }

  @override
  Future<RemoteProject?> getProject(String projectId) async {
    try {
      final d = await _projects.doc(projectId).get();
      final data = d.data();
      if (data == null) throw SharedAccessLost(projectId);
      return _toRemote(d.id, data);
    } catch (e) {
      if (_denied(e)) throw SharedAccessLost(projectId);
      rethrow;
    }
  }

  @override
  Future<void> putProject(String projectId, Map<String, dynamic> json, {required int buckets}) async {
    try {
      await _projects.doc(projectId).update({'project': json, 'label_layout': layout, 'label_buckets': buckets, 'updated_at': FieldValue.serverTimestamp()});
    } catch (e) {
      if (_denied(e)) throw SharedAccessLost(projectId);
      rethrow;
    }
  }

  @override
  Future<Map<int, Map<String, Map<String, dynamic>>>> readBucketsRaw(String projectId) async {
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
  Future<void> writeBucketsRaw(String projectId, Map<int, Map<String, Map<String, dynamic>>> buckets, Iterable<int> delete) async {
    final ops = <void Function(WriteBatch)>[
      for (final e in buckets.entries)
        e.value.isEmpty ? (b) => b.delete(_buckets(projectId).doc('${e.key}')) : (b) => b.set(_buckets(projectId).doc('${e.key}'), {'labels': e.value}),
      for (final i in delete)
        if (!buckets.containsKey(i)) (b) => b.delete(_buckets(projectId).doc('$i')),
    ];
    for (var i = 0; i < ops.length; i += 450) {
      final batch = firestore.batch();
      for (final op in ops.skip(i).take(450)) {
        op(batch);
      }
      await batch.commit();
    }
  }

  @override
  Future<Map<String, Map<String, String>>> getSubmissions(String projectId) async {
    final snap = await _submissions(projectId).get();
    return {
      for (final d in snap.docs)
        if (d.data()['items'] case final Map items)
          d.id: {
            for (final e in items.entries)
              if (e.value is String) '${e.key}': e.value as String,
          },
    };
  }

  @override
  Future<void> putMySubmissions(String projectId, Map<String, String?> changes) async {
    if (changes.isEmpty) return;
    await _submissions(projectId).doc(uid).set({
      'items': {for (final e in changes.entries) e.key: e.value ?? FieldValue.delete()},
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<Map<String, LabelDispute>> getDisputes(String projectId) async {
    final snap = await _disputes(projectId).get();
    return {
      for (final d in snap.docs)
        if (LabelDispute.fromJson(d.data()) case final x?) x.itemId: x,
    };
  }

  @override
  Future<void> putDispute(String projectId, LabelDispute dispute, {bool merge = false}) async {
    final ref = _disputes(projectId).doc(dispute.docId);
    if (merge) {
      await ref.set({
        'item_id': dispute.itemId,
        'kind': dispute.kind.name,
        'status': 'open',
        'entries': dispute.entries,
        'updated_at': FieldValue.serverTimestamp(),
        'resolved_by': FieldValue.delete(),
        'chosen': FieldValue.delete(),
        'note': FieldValue.delete(),
      }, SetOptions(merge: true));
      return;
    }
    await ref.set({...dispute.toJson(), 'created_at': Timestamp.fromDate(dispute.createdAt), 'updated_at': FieldValue.serverTimestamp()});
  }

  @override
  Future<void> deleteDispute(String projectId, String itemId) => _disputes(projectId).doc(LabelDispute.docIdOf(itemId)).delete();

  @override
  Future<SharedProjectMeta> share(Project project, Map<String, dynamic> projectJson) async {
    final meta = SharedProjectMeta(id: project.id, owner: uid, roles: {uid: SharedRole.owner}, names: {uid: userName});
    await _projects.doc(project.id).set({
      'owner': uid,
      'member_ids': [uid],
      'roles': {uid: 'owner'},
      'names': {uid: userName},
      'project': projectJson,
      'label_layout': layout,
      'label_buckets': 1,
      'updated_at': FieldValue.serverTimestamp(),
    });
    metas[project.id] = meta;
    listed.add(project.id);
    return meta;
  }

  @override
  Future<void> setDriveData(String projectId, {String? folder, bool? public, Set<String>? shared, Map<String, int>? files}) async {
    final patch = <String, Object>{'drive_folder': ?folder, 'drive_public': ?public, if (shared != null) 'drive_shared': shared.toList(), 'data_files': ?files};
    if (patch.isEmpty) return;
    try {
      await _projects.doc(projectId).update(patch);
    } catch (e) {
      if (_denied(e)) throw SharedAccessLost(projectId);
      rethrow;
    }
    final m = metas[projectId];
    if (m != null) metas[projectId] = m.copyWith(driveFolder: folder, drivePublic: public, driveShared: shared, dataFiles: files);
  }

  @override
  Future<void> setMyEmail(String projectId, String email) async {
    await _projects.doc(projectId).update({'emails.$uid': email});
    final m = metas[projectId];
    if (m != null) metas[projectId] = m.copyWith(emails: {...m.emails, uid: email});
  }

  @override
  Future<void> endSharing(String projectId) async {
    await revokeInvites(projectId);
    // 데이터 파일은 소유자 Google Drive에 그대로 남습니다(소유자 파일).
    final children = [...(await _buckets(projectId).get()).docs, ...(await _disputes(projectId).get()).docs];
    for (var i = 0; i < children.length; i += 450) {
      final batch = firestore.batch();
      for (final d in children.skip(i).take(450)) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
    await _projects.doc(projectId).delete();
    metas.remove(projectId);
    listed.remove(projectId);
  }

  @override
  Future<void> leave(String projectId) async {
    try {
      await _projects.doc(projectId).update({
        'member_ids': FieldValue.arrayRemove([uid]),
        'roles.$uid': FieldValue.delete(),
        'names.$uid': FieldValue.delete(),
        'emails.$uid': FieldValue.delete(),
      });
    } catch (e) {
      // 이미 내보내졌거나 프로젝트가 끝났으면 나간 것과 같습니다.
      if (!_denied(e)) rethrow;
    }
    metas.remove(projectId);
    listed.remove(projectId);
  }

  @override
  Future<void> setRole(String projectId, String memberUid, SharedRole role) async {
    if (role == SharedRole.owner) throw ArgumentError('소유자는 넘길 수 없습니다');
    await _projects.doc(projectId).update({'roles.$memberUid': role.name});
    final m = metas[projectId];
    if (m != null) metas[projectId] = m.copyWith(roles: {...m.roles, memberUid: role});
  }

  @override
  Future<void> removeMember(String projectId, String memberUid) async {
    await _projects.doc(projectId).update({
      'member_ids': FieldValue.arrayRemove([memberUid]),
      'roles.$memberUid': FieldValue.delete(),
      'names.$memberUid': FieldValue.delete(),
    });
    final m = metas[projectId];
    if (m != null) metas[projectId] = m.copyWith(roles: {...m.roles}..remove(memberUid), names: {...m.names}..remove(memberUid));
  }

  static String newCode([Random? rng]) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789';
    final r = rng ?? Random.secure();
    return List.generate(20, (_) => chars[r.nextInt(chars.length)]).join();
  }

  @override
  Future<String> createInvite(String projectId, String projectName, SharedRole role, {Duration valid = const Duration(days: 7)}) async {
    final code = newCode();
    await _invites.doc(code).set({
      'project': projectId,
      'project_name': projectName,
      'role': role.name,
      'created_by': uid,
      'created_by_name': userName,
      'expires_at': Timestamp.fromDate(DateTime.now().add(valid)),
    });
    return code;
  }

  @override
  Future<void> revokeInvites(String projectId) async {
    final snap = await _invites.where('created_by', isEqualTo: uid).where('project', isEqualTo: projectId).get();
    if (snap.docs.isEmpty) return;
    final batch = firestore.batch();
    for (final d in snap.docs) {
      batch.delete(d.reference);
    }
    await batch.commit();
  }

  @override
  Future<InviteInfo?> lookupInvite(String code) async {
    final d = (await _invites.doc(code).get()).data();
    if (d == null) return null;
    final role = SharedRole.parse(d['role']);
    final exp = d['expires_at'];
    final project = d['project'];
    if (role == null || exp is! Timestamp || project is! String) return null;
    return InviteInfo(
      code: code,
      projectId: project,
      projectName: '${d['project_name'] ?? ''}',
      role: role,
      createdByName: '${d['created_by_name'] ?? ''}',
      expiresAt: exp.toDate(),
    );
  }

  @override
  Future<SharedProjectMeta?> join(InviteInfo invite) async {
    await _projects.doc(invite.projectId).update({
      'member_ids': FieldValue.arrayUnion([uid]),
      'roles.$uid': invite.role.name,
      'names.$uid': userName,
      'join_code': invite.code,
    });
    final d = await _projects.doc(invite.projectId).get();
    final data = d.data();
    if (data == null) return null;
    _toRemote(d.id, data);
    listed.add(d.id);
    return metas[d.id];
  }
}

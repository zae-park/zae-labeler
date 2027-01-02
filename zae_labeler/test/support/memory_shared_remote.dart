// test/support/memory_shared_remote.dart
//
// 공동 작업 저장소 메모리 구현. 여러 사용자가 같은 [MemorySharedBackend]를 쓰면 서로의 변경이 보입니다.
// 권한 검사는 firestore.rules와 같은 규칙을 간단히 흉내 냅니다(규칙 자체는 rules_test에서 검증).
import 'dart:convert';

import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/cloud/data/firestore_shared_remote.dart';
import 'package:zae_labeler/src/features/cloud/domain/label_dispute.dart';
import 'package:zae_labeler/src/features/cloud/domain/shared_project.dart';
import 'package:zae_labeler/src/features/cloud/data/shared_remote.dart';
import 'package:zae_labeler/src/features/cloud/data/cloud_sync_remote.dart';

import 'fake_data_drive.dart';

class MemorySharedBackend {
  /// 프로젝트 문서: owner, roles, names, project, label_buckets
  final Map<String, Map<String, dynamic>> docs = {};
  final Map<String, Map<int, Map<String, Map<String, dynamic>>>> buckets = {};
  final Map<String, Map<String, dynamic>> invites = {};

  /// pid → 항목 id → 불일치 문서(JSON)
  final Map<String, Map<String, Map<String, dynamic>>> disputes = {};

  int writes = 0;

  /// pid → uid → 항목 id → 제출 지문
  final Map<String, Map<String, Map<String, String>>> submissions = {};

  /// 사용자들의 Google Drive(데이터 파일)
  final drive = FakeDriveCloud();

  /// true면 불일치 읽기·쓰기를 권한 거부로 실패시킴(규칙이 예전 것일 때 흉내)
  bool denyDisputes = false;
}

class PermissionDenied implements Exception {
  @override
  String toString() => 'permission-denied';
}

class MemorySharedRemote extends SharedProjectsRemote {
  MemorySharedRemote(this.backend, {required this.uid, required this.userName});

  final MemorySharedBackend backend;
  @override
  final String uid;
  @override
  final String userName;

  static dynamic _copy(Object? v) => jsonDecode(jsonEncode(v));

  Map<String, dynamic> _doc(String pid) => backend.docs[pid] ?? (throw SharedAccessLost(pid));

  SharedRole? _role(String pid) => SharedRole.parse((backend.docs[pid]?['roles'] as Map?)?[uid]);

  void _need(String pid, bool Function(SharedRole?) ok) {
    if (!ok(_role(pid))) throw SharedAccessLost(pid);
  }

  RemoteProject _remote(String pid) {
    final d = _doc(pid);
    metas[pid] = SharedProjectMeta.fromDoc(pid, _copy(d))!;
    return RemoteProject(id: pid, json: _copy(Map<String, dynamic>.from(d['project'] as Map)), buckets: d['label_buckets'] as int? ?? 1);
  }

  @override
  Future<List<RemoteProject>> listProjects() async {
    final ids = [
      for (final e in backend.docs.entries)
        if ((e.value['roles'] as Map).containsKey(uid)) e.key,
    ];
    listed
      ..clear()
      ..addAll(ids);
    return [for (final id in ids) _remote(id)];
  }

  @override
  Future<RemoteProject?> getProject(String projectId) async {
    _need(projectId, (r) => r != null);
    return _remote(projectId);
  }

  @override
  Future<void> putProject(String projectId, Map<String, dynamic> json, {required int buckets}) async {
    _need(projectId, (r) => r?.canEdit ?? false);
    final d = _doc(projectId);
    d['project'] = _copy(json);
    d['label_buckets'] = buckets;
    backend.writes++;
  }

  @override
  Future<Map<int, Map<String, Map<String, dynamic>>>> readBucketsRaw(String projectId) async {
    _need(projectId, (r) => r != null);
    final src = backend.buckets[projectId] ?? const {};
    return {for (final e in src.entries) e.key: _labels(_copy(e.value))};
  }

  static Map<String, Map<String, dynamic>> _labels(Object? v) => {for (final e in (v as Map).entries) '${e.key}': Map<String, dynamic>.from(e.value as Map)};

  @override
  Future<void> writeBucketsRaw(String projectId, Map<int, Map<String, Map<String, dynamic>>> next, Iterable<int> delete) async {
    _need(projectId, (r) => r?.canEdit ?? false);
    final store = backend.buckets.putIfAbsent(projectId, () => {});
    next.forEach((i, labels) {
      if (labels.isEmpty) {
        store.remove(i);
      } else {
        store[i] = _labels(_copy(labels));
      }
      backend.writes++;
    });
    for (final i in delete) {
      store.remove(i);
      backend.writes++;
    }
  }

  @override
  Future<Map<String, Map<String, String>>> getSubmissions(String projectId) async {
    _need(projectId, (r) => r != null);
    return {for (final e in (backend.submissions[projectId] ?? const {}).entries) e.key: Map.of(e.value)};
  }

  @override
  Future<void> putMySubmissions(String projectId, Map<String, String?> changes) async {
    _need(projectId, (r) => r?.canEdit ?? false);
    final mine = backend.submissions.putIfAbsent(projectId, () => {}).putIfAbsent(uid, () => {});
    changes.forEach((id, fp) => fp == null ? mine.remove(id) : mine[id] = fp);
    backend.writes++;
  }

  @override
  Future<Map<String, LabelDispute>> getDisputes(String projectId) async {
    if (backend.denyDisputes) throw Exception('[cloud_firestore/permission-denied] Missing or insufficient permissions.');
    _need(projectId, (r) => r != null);
    return {
      for (final d in (backend.disputes[projectId] ?? const {}).values)
        if (LabelDispute.fromJson(_copy(d)) case final x?) x.itemId: x,
    };
  }

  @override
  Future<void> putDispute(String projectId, LabelDispute dispute, {bool merge = false}) async {
    if (backend.denyDisputes) throw Exception('[cloud_firestore/permission-denied] Missing or insufficient permissions.');
    final resolving = dispute.resolved && !merge && !dispute.agreedCheck;
    _need(projectId, (r) => resolving ? (r?.canResolve ?? false) : (r?.canEdit ?? false));
    final store = backend.disputes.putIfAbsent(projectId, () => {});
    final cur = store[dispute.itemId];
    final now = DateTime.now().toIso8601String();
    if (merge && cur != null) {
      cur
        ..['status'] = 'open'
        ..['kind'] = dispute.kind.name
        ..['updated_at'] = now
        ..remove('resolved_by')
        ..remove('chosen')
        ..remove('note');
      (cur['entries'] as Map).addAll(_copy(dispute.entries) as Map);
    } else {
      store[dispute.itemId] = _copy({...dispute.toJson(), 'updated_at': now});
    }
    backend.writes++;
  }

  @override
  Future<void> deleteDispute(String projectId, String itemId) async {
    _need(projectId, (r) => r?.canResolve ?? false);
    backend.disputes[projectId]?.remove(itemId);
    backend.writes++;
  }

  @override
  Future<void> setDriveData(String projectId, {String? folder, bool? public, Set<String>? shared, Map<String, int>? files}) async {
    _need(projectId, (r) => r == SharedRole.owner);
    final d = _doc(projectId);
    if (folder != null) d['drive_folder'] = folder;
    if (public != null) d['drive_public'] = public;
    if (shared != null) d['drive_shared'] = shared.toList();
    if (files != null) d['data_files'] = {...files};
    backend.writes++;
    _remote(projectId);
  }

  @override
  Future<void> setMyEmail(String projectId, String email) async {
    _need(projectId, (r) => r != null);
    (_doc(projectId).putIfAbsent('emails', () => <String, dynamic>{}) as Map)[uid] = email;
    backend.writes++;
    _remote(projectId);
  }

  @override
  Future<SharedProjectMeta> share(Project project, Map<String, dynamic> projectJson) async {
    backend.docs[project.id] = {
      'owner': uid,
      'roles': {uid: 'owner'},
      'names': {uid: userName},
      'project': _copy(projectJson),
      'label_buckets': 1,
    };
    listed.add(project.id);
    return metas[project.id] = SharedProjectMeta.fromDoc(project.id, _copy(backend.docs[project.id]!))!;
  }

  @override
  Future<void> endSharing(String projectId) async {
    _need(projectId, (r) => r == SharedRole.owner);
    await revokeInvites(projectId);
    backend.docs.remove(projectId);
    backend.buckets.remove(projectId);
    backend.disputes.remove(projectId);
    metas.remove(projectId);
    listed.remove(projectId);
  }

  @override
  Future<void> leave(String projectId) async {
    final d = backend.docs[projectId];
    if (d != null) {
      (d['roles'] as Map).remove(uid);
      (d['names'] as Map).remove(uid);
    }
    metas.remove(projectId);
    listed.remove(projectId);
  }

  @override
  Future<void> setRole(String projectId, String memberUid, SharedRole role) async {
    _need(projectId, (r) => r == SharedRole.owner);
    (_doc(projectId)['roles'] as Map)[memberUid] = role.name;
    _remote(projectId);
  }

  @override
  Future<void> removeMember(String projectId, String memberUid) async {
    _need(projectId, (r) => r == SharedRole.owner);
    (_doc(projectId)['roles'] as Map).remove(memberUid);
    (_doc(projectId)['names'] as Map).remove(memberUid);
    _remote(projectId);
  }

  @override
  Future<String> createInvite(String projectId, String projectName, SharedRole role, {Duration valid = const Duration(days: 7)}) async {
    _need(projectId, (r) => r == SharedRole.owner);
    final code = FirestoreSharedRemote.newCode();
    backend.invites[code] = {
      'project': projectId,
      'project_name': projectName,
      'role': role.name,
      'created_by': uid,
      'created_by_name': userName,
      'expires_at': DateTime.now().add(valid).toIso8601String(),
    };
    return code;
  }

  @override
  Future<void> revokeInvites(String projectId) async {
    backend.invites.removeWhere((_, v) => v['created_by'] == uid && v['project'] == projectId);
  }

  @override
  Future<InviteInfo?> lookupInvite(String code) async {
    final d = backend.invites[code];
    if (d == null) return null;
    return InviteInfo(
      code: code,
      projectId: d['project'] as String,
      projectName: d['project_name'] as String,
      role: SharedRole.parse(d['role'])!,
      createdByName: d['created_by_name'] as String,
      expiresAt: DateTime.parse(d['expires_at'] as String),
    );
  }

  @override
  Future<SharedProjectMeta?> join(InviteInfo invite) async {
    final d = backend.invites[invite.code];
    final doc = backend.docs[invite.projectId];
    if (d == null || doc == null || d['project'] != invite.projectId || DateTime.parse(d['expires_at'] as String).isBefore(DateTime.now())) {
      throw PermissionDenied();
    }
    if (_role(invite.projectId) != null) throw PermissionDenied();
    (doc['roles'] as Map)[uid] = d['role'];
    (doc['names'] as Map)[uid] = userName;
    listed.add(invite.projectId);
    _remote(invite.projectId);
    return metas[invite.projectId];
  }
}

// lib/src/features/cloud/application/collab_providers.dart
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';

import '../../../infra/infra_providers.dart';

import '../../../core/models/project/project_model.dart';
import '../../auth/auth.dart';
import 'cloud_sync_engine.dart';
import 'cloud_sync_provider.dart';
import 'collab_data.dart';
import '../data/firestore_shared_remote.dart';
import 'label_disputes.dart';
import '../domain/shared_project.dart';
import '../data/shared_remote.dart';

/// 이 기기가 아는 공동 작업 프로젝트(프로젝트 id → 멤버 정보). 동기화할 때마다 원격 값으로 갱신합니다.
/// 여기에 있는 프로젝트는 개인 클라우드가 아니라 공동 작업 저장소로 동기화됩니다.
class SharedRegistry extends Notifier<Map<String, SharedProjectMeta>> {
  static const _key = 'shared_projects_v1';

  @override
  Map<String, SharedProjectMeta> build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_key);
    if (raw == null) return const {};
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final out = <String, SharedProjectMeta>{};
      j.forEach((id, v) {
        final m = v is Map ? SharedProjectMeta.fromDoc(id, Map<String, dynamic>.from(v)) : null;
        if (m != null) out[id] = m;
      });
      return out;
    } catch (_) {
      return const {};
    }
  }

  bool contains(String projectId) => state.containsKey(projectId);

  Future<void> _save(Map<String, SharedProjectMeta> next) async {
    state = Map.unmodifiable(next);
    await ref.read(sharedPreferencesProvider).setString(_key, jsonEncode({for (final e in next.entries) e.key: e.value.toJson()}));
  }

  Future<void> put(SharedProjectMeta meta) => _save({...state, meta.id: meta});

  Future<void> putAll(Iterable<SharedProjectMeta> metas) => _save({...state, for (final m in metas) m.id: m});

  Future<void> remove(String projectId) async {
    if (!state.containsKey(projectId)) return;
    await _save({...state}..remove(projectId));
  }

  Future<void> removeAll(Iterable<String> ids) async {
    final next = {...state}..removeWhere((k, _) => ids.contains(k));
    if (next.length != state.length) await _save(next);
  }

  Future<void> clear() => _save(const {});
}

final sharedRegistryProvider = NotifierProvider<SharedRegistry, Map<String, SharedProjectMeta>>(SharedRegistry.new);

/// 프로젝트 하나의 공동 작업 정보(공동 작업이 아니면 null).
final sharedMetaProvider = Provider.family<SharedProjectMeta?, String>((ref, projectId) => ref.watch(sharedRegistryProvider)[projectId]);

/// 로그인한 사용자의 공동 작업 저장소(로그아웃이면 null). 테스트에서 메모리 구현으로 바꿉니다.
final sharedRemoteProvider = Provider<SharedProjectsRemote?>((ref) {
  final user = ref.watch(authProvider.select((a) => a.user));
  if (user == null) return null;
  final name = (user.displayName?.trim().isNotEmpty ?? false) ? user.displayName!.trim() : (user.email ?? '');
  return FirestoreSharedRemote(uid: user.uid, userName: name);
});

/// 지금 사용자 uid(로그아웃이면 null)
final currentUidProvider = Provider<String?>((ref) {
  try {
    return ref.watch(authProvider.select((a) => a.user?.uid));
  } catch (_) {
    return null; // 인증을 쓸 수 없는 환경(테스트 등)
  }
});

/// 이 프로젝트에서 검수 확인을 할 수 있는지: 혼자 쓰는 프로젝트는 언제나, 공동 작업은 소유자·검수자만.
/// (편집자가 자기 라벨을 스스로 확인하지 않게)
final canApproveProvider = Provider.family<bool, String>((ref, projectId) {
  final meta = ref.watch(sharedMetaProvider(projectId));
  if (meta == null) return true;
  return meta.roleOf(ref.watch(currentUidProvider))?.canResolve ?? false;
});

/// 열 때 받은 초대 코드(웹 주소의 `?join=`). 처리하면 비웁니다.
class PendingInvite extends Notifier<String?> {
  @override
  String? build() => parseInviteCode(Uri.base.toString());

  void set(String? code) => state = code;
}

final pendingInviteProvider = NotifierProvider<PendingInvite, String?>(PendingInvite.new);

/// 공동 작업 동작(시작·끝내기·초대·참여·권한). 화면은 이것만 부릅니다.
class CollabController {
  CollabController(this.ref);
  final Ref ref;

  SharedProjectsRemote get _remote => ref.read(sharedRemoteProvider) ?? (throw StateError('sign-in required'));
  SharedRegistry get _registry => ref.read(sharedRegistryProvider.notifier);

  Future<void> _refreshMeta(String projectId) async {
    final m = ref.read(sharedRemoteProvider)?.metas[projectId];
    if (m != null) await _registry.put(m.copyWith(labelCounts: ref.read(sharedRegistryProvider)[projectId]?.labelCounts));
  }

  /// 내 프로젝트를 공동 작업으로 바꾸고 라벨을 올립니다. 개인 클라우드 사본은 지웁니다(두 곳에 두지 않음).
  Future<void> share(Project project) async {
    final meta = await _remote.share(project, CloudSyncEngine.projectJson(project));
    await _registry.put(meta);
    await ref.read(syncTrackerProvider).markInfoDirty(project.id);
    final personal = ref.read(cloudSyncRemoteProvider);
    if (personal != null) {
      try {
        if (await personal.getProject(project.id) != null) await personal.deleteProject(project.id);
      } catch (e) {
        debugPrint('⚠️ [Collab] 개인 사본 정리 실패: $e');
      }
    }
    await ref.read(cloudSyncProvider.notifier).syncProject(project.id);
  }

  /// 소유자: 공동 작업을 끝냅니다. 내 기기의 프로젝트와 라벨은 개인 프로젝트로 남습니다.
  Future<void> endSharing(String projectId) async {
    await _remote.endSharing(projectId);
    await _registry.remove(projectId);
    await ref.read(labelDisputesProvider.notifier).clearProject(projectId);
    await ref.read(syncTrackerProvider).markInfoDirty(projectId);
    await ref.read(cloudSyncProvider.notifier).syncPending();
  }

  Future<String> createInviteLink(String projectId, String projectName, SharedRole role) async {
    final code = await _remote.createInvite(projectId, projectName, role);
    return inviteUrl(code);
  }

  Future<void> revokeInvites(String projectId) => _remote.revokeInvites(projectId);

  Future<void> setRole(String projectId, String uid, SharedRole role) async {
    await _remote.setRole(projectId, uid, role);
    await _refreshMeta(projectId);
  }

  Future<void> removeMember(String projectId, String uid) async {
    await _remote.removeMember(projectId, uid);
    await _refreshMeta(projectId);
  }

  Future<InviteInfo?> lookupInvite(String code) => _remote.lookupInvite(code);

  /// 초대로 참여하고 프로젝트를 받아 옵니다.
  Future<SharedProjectMeta?> join(InviteInfo invite) async {
    final meta = await _remote.join(invite);
    if (meta == null) return null;
    await _registry.put(meta);
    await ref.read(collabSetupProvider.notifier).markPending(meta.id);
    await ref.read(cloudSyncProvider.notifier).syncAll();
    ref.read(storageRevisionProvider.notifier).bump();
    return meta;
  }
}

final collabControllerProvider = Provider<CollabController>(CollabController.new);

/// 초대 링크(웹은 지금 주소, 앱은 운영 사이트).
String inviteUrl(String code) {
  final origin = kIsWeb ? Uri.base.origin : 'https://zae-labeler.web.app';
  return '$origin/?join=$code';
}

// lib/src/features/cloud/application/cloud_sync_provider.dart
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';

import '../../../infra/infra_providers.dart';

import '../../auth/auth.dart';
import 'collab_providers.dart';
import 'dispute_service.dart';
import '../domain/label_dispute.dart';
import 'label_disputes.dart';
import 'label_submissions.dart';
import '../data/shared_remote.dart';
import 'cloud_sync_engine.dart';
import '../data/cloud_sync_remote.dart';
import '../data/firestore_cloud_sync_remote.dart';

/// 로그인한 사용자의 원격 저장소(로그아웃이면 null). 테스트에서 메모리 구현으로 바꿉니다.
final cloudSyncRemoteProvider = Provider<CloudSyncRemote?>((ref) {
  final uid = ref.watch(authProvider.select((a) => a.user?.uid));
  if (uid == null) return null;
  return FirestoreCloudSyncRemote(uid: uid);
});

@immutable
class CloudSyncState {
  /// 사용자가 켰는지(설정). 로그인해야 실제로 동작합니다.
  final bool enabled;
  final bool signedIn;
  final bool syncing;
  final DateTime? lastSyncedAt;

  /// 아직 올리지 않은 변경이 있는 프로젝트 수
  final int pending;
  final String? error;

  /// 이 기기가 아는 공동 작업 프로젝트 수(개인 동기화를 꺼도 공동 작업은 동기화합니다)
  final int shared;

  const CloudSyncState({required this.enabled, required this.signedIn, this.syncing = false, this.lastSyncedAt, this.pending = 0, this.error, this.shared = 0});

  bool get active => enabled && signedIn;

  /// 동기화 버튼을 보여 줄지(개인 동기화를 켰거나 공동 작업 프로젝트가 있음)
  bool get visible => signedIn && (enabled || shared > 0);

  CloudSyncState copyWith({bool? syncing, DateTime? lastSyncedAt, int? pending, String? error, bool clearError = false, bool? enabled}) => CloudSyncState(
    enabled: enabled ?? this.enabled,
    signedIn: signedIn,
    syncing: syncing ?? this.syncing,
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    pending: pending ?? this.pending,
    error: clearError ? null : (error ?? this.error),
    shared: shared,
  );
}

/// 클라우드 동기화.
/// - 작업은 항상 로컬에 먼저 저장되고, 켜져 있으면 동기화 버튼·라벨링 화면 나가기·탭 숨김·로그인 때 올립니다.
/// - 동시에 한 번만 실행합니다(실행 중 요청은 끝난 뒤 한 번 더).
class CloudSyncNotifier extends Notifier<CloudSyncState> {
  Future<void>? _running;
  bool _again = false;

  @override
  CloudSyncState build() {
    final tracker = ref.watch(syncTrackerProvider);
    return CloudSyncState(
      enabled: ref.watch(userPreferenceServiceProvider).cloudSyncEnabled,
      signedIn: ref.watch(cloudSyncRemoteProvider) != null,
      lastSyncedAt: tracker.lastSyncedAt,
      pending: tracker.pendingCount,
      shared: ref.watch(sharedRegistryProvider.select((m) => m.length)),
    );
  }

  SharedRegistry get _registry => ref.read(sharedRegistryProvider.notifier);

  /// 개인 클라우드(공동 작업 프로젝트는 빼고).
  CloudSyncEngine? _personal() {
    final remote = ref.read(cloudSyncRemoteProvider);
    if (remote == null || !state.enabled) return null;
    final reg = _registry;
    return CloudSyncEngine(
      local: ref.read(switchableStorageProvider),
      remote: remote,
      tracker: ref.read(syncTrackerProvider),
      handles: (id) => !reg.contains(id),
    );
  }

  /// 공동 작업 저장소. [listing]이면 원격 목록에 있는 프로젝트(새로 참여한 것 포함)를 맡습니다.
  CloudSyncEngine? _shared({bool listing = false}) {
    final remote = ref.read(sharedRemoteProvider);
    if (remote == null) return null;
    final reg = _registry;
    final tracker = ref.read(syncTrackerProvider);
    return CloudSyncEngine(
      local: ref.read(switchableStorageProvider),
      remote: remote,
      tracker: tracker,
      handles: listing ? (id) => remote.listed.contains(id) || (reg.contains(id) && tracker.deleted.contains(id)) : reg.contains,
      readOnly: (id) => (remote.metas[id] ?? ref.read(sharedRegistryProvider)[id])?.roleOf(remote.uid)?.canEdit == false,
      canReview: (id) => (remote.metas[id] ?? ref.read(sharedRegistryProvider)[id])?.roleOf(remote.uid)?.canResolve ?? true,
      authorOf: remote.byOf,
      me: remote.uid,
      // 의견 불일치 기록은 부가 기능이라, 실패해도(권한·네트워크) 라벨 동기화는 계속합니다.
      onConflicts: (pid, list) async {
        try {
          await ref.read(disputeServiceProvider).record(remote, pid, list);
        } catch (e) {
          debugPrint('⚠️ [CloudSync] 의견 불일치 기록 실패($pid): $e');
        }
      },
      heldOf: (pid) async {
        // 제출 기록도 이때 함께 받습니다(프로젝트를 동기화할 때 한 번).
        await ref.read(submissionServiceProvider).refresh(remote, pid);
        Map<String, LabelDispute> all;
        try {
          all = await ref.read(disputeServiceProvider).refresh(remote, pid);
        } catch (e) {
          debugPrint('⚠️ [CloudSync] 의견 불일치 읽기 실패($pid): $e');
          all = ref.read(projectDisputesProvider(pid));
        }
        return (
          open: {
            for (final d in all.values)
              if (d.open) d.itemId,
          },
          recorded: all.keys.toSet(),
        );
      },
    );
  }

  bool get _available => (ref.read(cloudSyncRemoteProvider) != null && state.enabled) || ref.read(sharedRemoteProvider) != null;

  /// 공동 작업 전체: 목록 받기 → 맞추기 → 멤버 정보 저장 → 접근할 수 없게 된 프로젝트는 개인 프로젝트로.
  Future<SyncReport> _syncSharedAll() async {
    final remote = ref.read(sharedRemoteProvider);
    final engine = _shared(listing: true);
    if (remote == null || engine == null) return SyncReport();
    final report = await engine.syncAll();
    await _afterShared(remote, listed: true);
    return report;
  }

  Future<void> _afterShared(SharedProjectsRemote remote, {required bool listed}) async {
    final reg = _registry;
    final tracker = ref.read(syncTrackerProvider);
    final ids = listed ? remote.listed : ref.read(sharedRegistryProvider).keys.where(remote.metas.containsKey).toSet();
    await reg.putAll([
      for (final id in ids)
        if (remote.metas[id] case final m?) m.copyWith(labelCounts: remote.labelCountsOf(id) ?? ref.read(sharedRegistryProvider)[id]?.labelCounts),
    ]);
    final localIds = {for (final p in await ref.read(switchableStorageProvider).loadProjectList()) p.id};
    final gone = [
      for (final id in ref.read(sharedRegistryProvider).keys)
        if (!tracker.deleted.contains(id) && ((listed && !remote.listed.contains(id)) || !localIds.contains(id))) id,
    ];
    await reg.removeAll(gone);
    for (final id in gone) {
      await ref.read(labelDisputesProvider.notifier).clearProject(id);
      await ref.read(labelSubmissionsCacheProvider.notifier).clearProject(id);
    }
    // 내보내졌거나 끝난 프로젝트는 이 기기에 개인 프로젝트로 남깁니다(개인 동기화가 켜져 있으면 올라감).
    for (final id in gone) {
      if (localIds.contains(id)) await tracker.markInfoDirty(id);
    }
  }

  /// 공동 작업 프로젝트에 접근할 수 없게 됨 → 개인 프로젝트로.
  Future<void> _lost(String projectId) async {
    await _registry.remove(projectId);
    await ref.read(syncTrackerProvider).markInfoDirty(projectId);
  }

  Future<void> setEnabled(bool enabled) async {
    await ref.read(userPreferenceServiceProvider).setCloudSyncEnabled(enabled);
    state = state.copyWith(enabled: enabled, clearError: true);
    if (enabled) await syncAll();
  }

  /// 아직 올리지 않은 변경 수를 다시 읽습니다(저장 직후 표시용).
  void refreshPending() => state = state.copyWith(pending: ref.read(syncTrackerProvider).pendingCount);

  /// 전체 동기화(받기 + 올리기). 새로 받은 프로젝트가 있으면 목록을 다시 읽게 합니다.
  Future<SyncReport?> syncAll() => _run(() async {
    final report = SyncReport();
    final personal = _personal();
    if (personal != null) report.add(await personal.syncAll());
    report.add(await _syncSharedAll());
    return report;
  });

  /// 바뀐 프로젝트만 올립니다(조용히).
  Future<SyncReport?> syncPending() async {
    if (!ref.mounted) return null;
    if (!ref.read(syncTrackerProvider).hasPending) return null;
    return _run(() async {
      final report = SyncReport();
      final personal = _personal();
      if (personal != null) report.add(await personal.syncPending());
      final shared = _shared();
      if (shared != null && ref.read(sharedRegistryProvider).isNotEmpty) {
        try {
          report.add(await shared.syncPending());
        } on SharedAccessLost catch (e) {
          await _lost(e.projectId);
        }
        await _afterShared(ref.read(sharedRemoteProvider)!, listed: false);
      }
      return report;
    });
  }

  /// 프로젝트 하나(라벨링 화면을 나갈 때).
  Future<SyncReport?> syncProject(String projectId) async {
    if (!ref.mounted) return null;
    final t = ref.read(syncTrackerProvider);
    // 공동 작업 프로젝트는 바뀐 것이 없어도 다른 사람의 라벨을 받습니다.
    if (_registry.contains(projectId)) {
      return _run(() async {
        final shared = _shared();
        if (shared == null) return SyncReport();
        try {
          final report = await shared.syncProject(projectId);
          await _afterShared(ref.read(sharedRemoteProvider)!, listed: false);
          return report;
        } on SharedAccessLost {
          await _lost(projectId);
          return SyncReport();
        }
      });
    }
    if (!t.dirty.contains(projectId) && !t.deleted.contains(projectId)) return null;
    return _run(() async => await _personal()?.syncProject(projectId) ?? SyncReport());
  }

  Future<SyncReport?> _run(Future<SyncReport> Function() job) async {
    if (!_available) return null;
    if (_running != null) {
      _again = true;
      await _running;
      return null;
    }
    state = state.copyWith(syncing: true, clearError: true);
    SyncReport? report;
    final done = Completer<void>();
    _running = done.future;
    try {
      report = await job();
      if (report.projectsDown > 0 || report.labelsDown > 0 || report.projectsDeleted > 0) {
        ref.read(storageRevisionProvider.notifier).bump();
      }
    } catch (e, st) {
      debugPrint('❌ [CloudSync] $e\n$st');
      if (ref.mounted) state = state.copyWith(error: '$e');
    } finally {
      _running = null;
      done.complete();
      if (ref.mounted) {
        final t = ref.read(syncTrackerProvider);
        state = state.copyWith(syncing: false, lastSyncedAt: t.lastSyncedAt, pending: t.pendingCount);
      }
    }
    if (_again && ref.mounted) {
      _again = false;
      await syncPending();
    }
    return report;
  }
}

final cloudSyncProvider = NotifierProvider<CloudSyncNotifier, CloudSyncState>(CloudSyncNotifier.new);

/// 탭이 가려지거나 앱이 백그라운드로 갈 때 바뀐 것을 올립니다. 루트 위젯에서 watch합니다.
final cloudSyncLifecycleProvider = Provider<void>((ref) {
  final listener = AppLifecycleListener(
    onHide: () => unawaited(ref.read(cloudSyncProvider.notifier).syncPending()),
    onPause: () => unawaited(ref.read(cloudSyncProvider.notifier).syncPending()),
  );
  ref.onDispose(listener.dispose);
});

/// 동기화 notifier를 안전하게 얻습니다. 인증을 쓸 수 없는 환경(테스트 등)이면 null.
CloudSyncNotifier? trySyncNotifier(Ref ref) {
  try {
    return ref.read(cloudSyncProvider.notifier);
  } catch (_) {
    return null;
  }
}

/// 로그인하면(앱을 열 때 이미 로그인돼 있어도) 클라우드와 전체 동기화합니다. 루트 위젯에서 watch합니다.
/// 저장소는 항상 로컬이고, 클라우드는 동기화 대상일 뿐입니다(예전처럼 저장소 전체를 바꾸지 않음).
final authStorageSyncProvider = Provider<void>((ref) {
  ref.listen<String?>(authProvider.select((a) => a.user?.uid), (prev, uid) {
    if (uid != null && uid != prev) unawaited(ref.read(cloudSyncProvider.notifier).syncAll());
  }, fireImmediately: true);
});

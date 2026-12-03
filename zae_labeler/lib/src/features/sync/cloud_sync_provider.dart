// lib/src/features/sync/cloud_sync_provider.dart
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../auth/providers/auth_provider.dart';
import 'cloud_sync_engine.dart';
import 'cloud_sync_remote.dart';
import 'firestore_cloud_sync_remote.dart';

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

  const CloudSyncState({required this.enabled, required this.signedIn, this.syncing = false, this.lastSyncedAt, this.pending = 0, this.error});

  bool get active => enabled && signedIn;

  CloudSyncState copyWith({bool? syncing, DateTime? lastSyncedAt, int? pending, String? error, bool clearError = false, bool? enabled}) => CloudSyncState(
    enabled: enabled ?? this.enabled,
    signedIn: signedIn,
    syncing: syncing ?? this.syncing,
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    pending: pending ?? this.pending,
    error: clearError ? null : (error ?? this.error),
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
    );
  }

  CloudSyncEngine? _engine() {
    final remote = ref.read(cloudSyncRemoteProvider);
    if (remote == null || !state.enabled) return null;
    return CloudSyncEngine(local: ref.read(switchableStorageProvider), remote: remote, tracker: ref.read(syncTrackerProvider));
  }

  Future<void> setEnabled(bool enabled) async {
    await ref.read(userPreferenceServiceProvider).setCloudSyncEnabled(enabled);
    state = state.copyWith(enabled: enabled, clearError: true);
    if (enabled) await syncAll();
  }

  /// 아직 올리지 않은 변경 수를 다시 읽습니다(저장 직후 표시용).
  void refreshPending() => state = state.copyWith(pending: ref.read(syncTrackerProvider).pendingCount);

  /// 전체 동기화(받기 + 올리기). 새로 받은 프로젝트가 있으면 목록을 다시 읽게 합니다.
  Future<SyncReport?> syncAll() => _run((e) => e.syncAll());

  /// 바뀐 프로젝트만 올립니다(조용히).
  Future<SyncReport?> syncPending() async {
    if (!ref.mounted) return null;
    if (!ref.read(syncTrackerProvider).hasPending) return null;
    return _run((e) => e.syncPending());
  }

  /// 프로젝트 하나(라벨링 화면을 나갈 때).
  Future<SyncReport?> syncProject(String projectId) async {
    if (!ref.mounted) return null;
    final t = ref.read(syncTrackerProvider);
    if (!t.dirty.contains(projectId) && !t.deleted.contains(projectId)) return null;
    return _run((e) => e.syncProject(projectId));
  }

  Future<SyncReport?> _run(Future<SyncReport> Function(CloudSyncEngine) job) async {
    final engine = _engine();
    if (engine == null) return null;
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
      report = await job(engine);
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

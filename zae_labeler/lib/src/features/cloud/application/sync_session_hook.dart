// lib/src/features/cloud/application/sync_session_hook.dart
//
// 로그아웃할 때: 지우기 전에 클라우드에 모두 올립니다. 동기화가 켜져 있을 때만 지우기를 허용합니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth.dart';
import 'cloud_sync_provider.dart';

class SyncSessionHook extends SessionHook {
  const SyncSessionHook();

  @override
  bool backsUpToCloud(Ref ref) => ref.watch(cloudSyncProvider.select((s) => s.active));

  @override
  Future<bool> backUp(Ref ref) async {
    await ref.read(cloudSyncProvider.notifier).syncAll();
    return ref.read(cloudSyncProvider).error == null;
  }

  @override
  Future<void> afterClear(Ref ref) => ref.read(cloudSyncProvider.notifier).syncAll();
}

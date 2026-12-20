// test/support/collab_device.dart
//
// 공동 작업 테스트용 기기: 자기 로컬 저장소·데이터 파일·설정을 갖고, 같은 [MemorySharedBackend]를 공유합니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/auth/providers/auth_provider.dart';
import 'package:zae_labeler/src/features/collab/collab_providers.dart';
import 'package:zae_labeler/src/features/sync/cloud_sync_provider.dart';
import 'package:zae_labeler/src/platform_helpers/files/local_file_store.dart';
import 'package:zae_labeler/src/platform_helpers/storage/switchable_storage_helper.dart';

import 'fake_auth.dart';
import 'in_memory_storage_helper.dart';
import 'memory_cloud_sync_remote.dart';
import 'memory_shared_remote.dart';

/// 기기 하나: 자기 로컬 저장소와 설정(SharedPreferences는 테스트에서 전역이라 세션마다 바꿔 끼웁니다).
class Device {
  Device(this.uid, this.name, this.backend, {List<Project> projects = const []}) : local = InMemoryStorageHelper()..projects = [...projects];

  final String uid;
  final String name;
  final MemorySharedBackend backend;
  final InMemoryStorageHelper local;
  final personal = MemoryCloudSyncRemote();

  /// 이 기기에 보관한 데이터 파일(웹 IndexedDB·앱 데이터 폴더 역할)
  final files = MemoryLocalFileStore();
  Map<String, Object> _prefs = {'cloud_sync_enabled': true};

  Future<T> session<T>(Future<T> Function(ProviderContainer c) body) async {
    SharedPreferences.setMockInitialValues(_prefs);
    final prefs = await SharedPreferences.getInstance();
    final remote = MemorySharedRemote(backend, uid: uid, userName: name);
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        switchableStorageProvider.overrideWithValue(SwitchableStorageHelper(local)),
        localFileStoreProvider.overrideWithValue(files),
        authProvider.overrideWith(() => FakeAuth(FakeUser(uid: uid, displayName: name))),
        cloudSyncRemoteProvider.overrideWithValue(personal),
        sharedRemoteProvider.overrideWithValue(remote),
      ],
    );
    try {
      return await body(c);
    } finally {
      _prefs = {for (final k in prefs.getKeys()) k: prefs.get(k)!};
      c.dispose();
    }
  }
}

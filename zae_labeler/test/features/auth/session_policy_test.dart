// test/features/auth/session_policy_test.dart
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/features/cloud/application/collab_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/auth/application/auth_provider.dart';
import 'package:zae_labeler/src/app/session_hooks.dart';
import 'package:zae_labeler/src/features/auth/application/session_policy.dart';
import 'package:zae_labeler/src/features/cloud/application/cloud_sync_provider.dart';
import 'package:zae_labeler/src/features/cloud/data/cloud_sync_remote.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/storage/switchable_storage_helper.dart';

import '../../support/fake_auth.dart';
import '../../support/in_memory_storage_helper.dart';
import '../../support/memory_cloud_sync_remote.dart';

class _OfflineRemote extends MemoryCloudSyncRemote {
  @override
  Future<List<RemoteProject>> listProjects() => Future.error(StateError('offline'));
}

Project _project() => Project(
  id: 'p1',
  name: 'P',
  mode: LabelingMode.singleClassification,
  classes: const ['a'],
  dataInfos: const [DataInfo(id: 'd0', fileName: 'x.png')],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('유지 기간', () {
    final now = DateTime(2026, 3, 1);
    test('기간이 지나면 만료, 기간 제한이 없거나 기록이 없으면 만료 아님', () {
      expect(isSessionExpired(length: SessionLength.days7, lastActive: now.subtract(const Duration(days: 8)), now: now), isTrue);
      expect(isSessionExpired(length: SessionLength.days7, lastActive: now.subtract(const Duration(days: 6)), now: now), isFalse);
      expect(isSessionExpired(length: SessionLength.forever, lastActive: now.subtract(const Duration(days: 999)), now: now), isFalse);
      expect(isSessionExpired(length: SessionLength.browser, lastActive: now.subtract(const Duration(days: 999)), now: now), isFalse);
      expect(isSessionExpired(length: SessionLength.days1, lastActive: null, now: now), isFalse);
    });

    test('브라우저 세션 옵션은 웹에서만, 알 수 없는 값은 30일', () {
      expect(SessionLength.available(web: false), isNot(contains(SessionLength.browser)));
      expect(SessionLength.available(web: true), contains(SessionLength.browser));
      expect(SessionLength.parse('nope'), SessionLength.days30);
    });
  });

  group('로그아웃', () {
    late InMemoryStorageHelper local;
    late MemoryLocalFileStore files;
    late FakeAuth auth;

    Future<ProviderContainer> setup({MemoryCloudSyncRemote? remote, bool syncOn = true, Map<String, Object> prefs = const {}}) async {
      SharedPreferences.setMockInitialValues({'cloud_sync_enabled': syncOn, ...prefs});
      final p = await SharedPreferences.getInstance();
      local = InMemoryStorageHelper()..projects = [_project()];
      local.seed('p1', [SingleClassificationLabelModel(dataId: 'd0', label: 'a', labeledAt: DateTime(2026))]);
      files = MemoryLocalFileStore();
      await files.put('d0', Uint8List(1));
      auth = FakeAuth(FakeUser());
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(p),
          switchableStorageProvider.overrideWithValue(SwitchableStorageHelper(local)),
          localFileStoreProvider.overrideWithValue(files),
          authProvider.overrideWith(() => auth),
          cloudSyncRemoteProvider.overrideWithValue(remote ?? MemoryCloudSyncRemote()),
          sharedRemoteProvider.overrideWithValue(null),
          appSessionHooksOverride,
        ],
      );
      addTearDown(c.dispose);
      c.read(authProvider);
      return c;
    }

    test('지우기: 먼저 올리고 → 로그아웃 → 이 기기 데이터만 지움(클라우드는 그대로)', () async {
      final remote = MemoryCloudSyncRemote();
      final c = await setup(remote: remote);

      final r = await c.read(sessionControllerProvider).signOut(clearLocal: true);

      expect(r, SignOutResult.signedOutAndCleared);
      expect(auth.signOutCalls, 1);
      expect(remote.projects.keys, ['p1'], reason: '클라우드에 남음');
      expect(remote.labelsOf('p1').keys, ['d0']);
      expect(local.projects, isEmpty);
      expect(local.stored('p1', 'd0'), isNull);
      expect(files.data, isEmpty);
      expect(c.read(syncTrackerProvider).deleted, isEmpty, reason: '다음 동기화가 클라우드에서 지우지 않도록');
    });

    test('이 기기 비우기: 로그인은 그대로, 올린 뒤 지우고 클라우드에서 프로젝트·라벨을 다시 받는다', () async {
      final remote = MemoryCloudSyncRemote();
      final c = await setup(remote: remote);

      expect(await c.read(sessionControllerProvider).clearDevice(), isTrue);

      expect(auth.signOutCalls, 0);
      expect(remote.projects.keys, ['p1']);
      expect(local.projects.map((p) => p.id), ['p1'], reason: '클라우드에서 다시 받음');
      expect(local.stored('p1', 'd0'), isNotNull, reason: '라벨도 다시 받음');
      expect(files.data, isEmpty, reason: '데이터 파일은 지워짐');
    });

    test('이 기기 비우기: 올리지 못하거나 동기화가 꺼져 있으면 지우지 않는다', () async {
      final c = await setup(remote: _OfflineRemote());
      expect(await c.read(sessionControllerProvider).clearDevice(), isFalse);
      expect(local.projects, hasLength(1));
      final off = await setup(syncOn: false);
      expect(await off.read(sessionControllerProvider).clearDevice(), isFalse);
      expect(local.projects, hasLength(1));
      expect(files.data, isNotEmpty);
    });

    test('올리지 못하면 로그아웃도, 지우기도 하지 않는다', () async {
      final c = await setup(remote: _OfflineRemote());
      final r = await c.read(sessionControllerProvider).signOut(clearLocal: true);
      expect(r, SignOutResult.syncFailed);
      expect(auth.signOutCalls, 0);
      expect(local.projects, hasLength(1));
    });

    test('자동 로그아웃(force)은 올리지 못해도 로그아웃하되 데이터는 남긴다', () async {
      final c = await setup(remote: _OfflineRemote());
      final r = await c.read(sessionControllerProvider).signOut(clearLocal: true, force: true);
      expect(r, SignOutResult.signedOut);
      expect(auth.signOutCalls, 1);
      expect(local.projects, hasLength(1));
    });

    test('동기화가 꺼져 있으면 지우기를 허용하지 않는다(클라우드에 사본이 없음)', () async {
      final c = await setup(syncOn: false);
      expect(c.read(sessionControllerProvider).canClearOnSignOut, isFalse);
      final r = await c.read(sessionControllerProvider).signOut(clearLocal: true);
      expect(r, SignOutResult.signedOut);
      expect(local.projects, hasLength(1));
    });

    test('자동 로그아웃: 마지막 사용 후 기간이 지났으면 로그아웃, 아니면 사용 시각 갱신', () async {
      final old = DateTime.now().subtract(const Duration(days: 31)).toIso8601String();
      final c = await setup(prefs: {'last_active_at': old, 'session_length': 'days30'});
      c.listen(sessionGuardProvider, (_, __) {});
      await pumpEventQueue(times: 20);
      expect(auth.signOutCalls, 1);
      expect((await SharedPreferences.getInstance()).getString('last_active_at'), isNull, reason: '로그아웃하면 사용 시각을 지움');
      expect(local.projects, hasLength(1), reason: '기본은 데이터를 남김');
    });

    test('기간 안이면 로그인 유지, 사용 시각을 지금으로', () async {
      final recent = DateTime.now().subtract(const Duration(days: 2)).toIso8601String();
      final c = await setup(prefs: {'last_active_at': recent, 'session_length': 'days7'});
      c.listen(sessionGuardProvider, (_, __) {});
      await pumpEventQueue(times: 20);
      expect(auth.signOutCalls, 0);
      final saved = DateTime.parse((await SharedPreferences.getInstance()).getString('last_active_at')!);
      expect(DateTime.now().difference(saved).inMinutes, 0);
    });
  });
}

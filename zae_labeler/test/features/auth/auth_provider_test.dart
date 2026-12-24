// test/features/auth/auth_provider_test.dart
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/features/cloud/application/collab_providers.dart';

import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/features/auth/application/auth_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zae_labeler/src/features/cloud/application/cloud_sync_provider.dart';
import 'package:zae_labeler/src/infra/storage/sync_tracker.dart';
import 'package:zae_labeler/src/infra/storage/switchable_storage_helper.dart';

import '../../support/in_memory_storage_helper.dart';
import '../../support/memory_cloud_sync_remote.dart';

class _FakeUser implements User {
  _FakeUser(this.uid);

  @override
  final String uid;

  @override
  String? get displayName => 'Tester';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuth implements FirebaseAuth {
  final _controller = StreamController<User?>.broadcast();
  User? _current;

  void emit(User? u) {
    _current = u;
    _controller.add(u);
  }

  @override
  User? get currentUser => _current;

  /// 실제 FirebaseAuth처럼 구독 즉시 현재 상태를 한 번 방출합니다.
  @override
  Stream<User?> authStateChanges() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeAuth auth;
  late InMemoryStorageHelper local;
  late MemoryCloudSyncRemote remote;
  late ProviderContainer container;

  setUp(() async {
    auth = _FakeAuth();
    local = InMemoryStorageHelper();
    remote = MemoryCloudSyncRemote();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [
        firebaseAuthProvider.overrideWithValue(auth),
        switchableStorageProvider.overrideWithValue(SwitchableStorageHelper(local)),
        sharedPreferencesProvider.overrideWithValue(prefs),
        cloudSyncRemoteProvider.overrideWith((ref) => ref.watch(authProvider).isSignedIn ? remote : null),
        sharedRemoteProvider.overrideWithValue(null),
      ],
    );
  });

  tearDown(() => container.dispose());

  test('authProvider는 현재 사용자로 시작하고 인증 상태 변화를 따라간다', () async {
    container.listen(authProvider, (_, __) {});
    expect(container.read(authProvider).isSignedIn, isFalse);

    auth.emit(_FakeUser('u1'));
    await pumpEventQueue();
    expect(container.read(authProvider).isSignedIn, isTrue);
    expect(container.read(authProvider).userName, 'Tester');

    auth.emit(null);
    await pumpEventQueue();
    expect(container.read(authProvider).isSignedIn, isFalse);
  });

  test('authStorageSync: 저장소는 로컬 그대로, 로그인하면 클라우드에서 받아 오고 목록을 다시 읽게 한다', () async {
    remote.projects['cloud'] = {
      'id': 'cloud',
      'name': 'From cloud',
      'mode': 'singleClassification',
      'classes': ['a'],
      'dataInfos': [],
    };
    remote.bucketCounts['cloud'] = 1;

    container.listen(authStorageSyncProvider, (_, __) {});
    await pumpEventQueue();
    expect(local.projects, isEmpty, reason: '로그아웃 상태에서는 동기화하지 않음');
    expect(container.read(storageRevisionProvider), 0);

    auth.emit(_FakeUser('u1'));
    await pumpEventQueue(times: 50);
    expect(local.projects.map((p) => p.name), ['From cloud'], reason: '로컬에 받아 옴');
    expect(container.read(storageRevisionProvider), 1);
    expect(container.read(storageHelperProvider), isA<SyncTrackingStorageHelper>(), reason: '앱은 계속 로컬 저장소를 씀');

    auth.emit(null);
    await pumpEventQueue();
    expect(local.projects, hasLength(1), reason: '로그아웃해도 이 기기 데이터는 남음');
  });

  test('동기화를 끄면 로그인해도 받아 오지 않는다', () async {
    await container.read(userPreferenceServiceProvider).setCloudSyncEnabled(false);
    remote.projects['cloud'] = {
      'id': 'cloud',
      'name': 'From cloud',
      'mode': 'singleClassification',
      'classes': ['a'],
      'dataInfos': [],
    };
    container.listen(authStorageSyncProvider, (_, __) {});
    auth.emit(_FakeUser('u1'));
    await pumpEventQueue(times: 50);
    expect(local.projects, isEmpty);
  });
}

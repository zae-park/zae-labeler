// test/features/collab/collab_flow_test.dart
//
// 두 사람(두 기기)이 같은 공동 작업 저장소를 쓰는 흐름:
// 공유 시작 → 초대 → 참여 → 서로의 라벨 받기 → 권한 바꾸기(보기) → 나가기 → 끝내기.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/auth/providers/auth_provider.dart';
import 'package:zae_labeler/src/features/collab/collab_providers.dart';
import 'package:zae_labeler/src/features/collab/shared_project.dart';
import 'package:zae_labeler/src/features/sync/cloud_sync_provider.dart';
import 'package:zae_labeler/src/platform_helpers/files/local_file_store.dart';
import 'package:zae_labeler/src/platform_helpers/storage/switchable_storage_helper.dart';

import '../../support/fake_auth.dart';
import '../../support/in_memory_storage_helper.dart';
import '../../support/memory_cloud_sync_remote.dart';
import '../../support/memory_shared_remote.dart';

/// 기기 하나: 자기 로컬 저장소와 설정(SharedPreferences는 테스트에서 전역이라 세션마다 바꿔 끼웁니다).
class Device {
  Device(this.uid, this.name, this.backend, {List<Project> projects = const []}) : local = InMemoryStorageHelper()..projects = [...projects];

  final String uid;
  final String name;
  final MemorySharedBackend backend;
  final InMemoryStorageHelper local;
  final personal = MemoryCloudSyncRemote();
  Map<String, Object> _prefs = {'cloud_sync_enabled': true};

  Future<T> session<T>(Future<T> Function(ProviderContainer c) body) async {
    SharedPreferences.setMockInitialValues(_prefs);
    final prefs = await SharedPreferences.getInstance();
    final remote = MemorySharedRemote(backend, uid: uid, userName: name);
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        switchableStorageProvider.overrideWithValue(SwitchableStorageHelper(local)),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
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

LabelModel _label(String id, String v, DateTime at) => SingleClassificationLabelModel(dataId: id, dataPath: '$id.png', label: v, labeledAt: at);

void main() {
  final project = Project(
    id: 'p1',
    name: 'Pets',
    mode: LabelingMode.singleClassification,
    classes: const ['cat', 'dog'],
    dataInfos: const [
      DataInfo(id: 'd0', fileName: 'd0.png', filePath: 'https://x.com/d0.png'),
      DataInfo(id: 'd1', fileName: 'd1.png', filePath: 'https://x.com/d1.png'),
    ],
  );

  test('공유 → 초대 → 참여 → 서로의 라벨 → 보기 권한 → 나가기 → 끝내기', () async {
    final backend = MemorySharedBackend();
    final alice = Device('alice', 'Alice', backend, projects: [project])..local.seed('p1', [_label('d0', 'cat', DateTime(2026, 1, 1))]);
    final bob = Device('bob', 'Bob', backend);

    // 1) 앨리스: 공동 작업 시작 + 초대 링크(편집)
    final link = await alice.session((c) async {
      await c.read(collabControllerProvider).share(project);
      expect(c.read(sharedRegistryProvider).keys, ['p1']);
      return c.read(collabControllerProvider).createInviteLink('p1', 'Pets', SharedRole.editor);
    });
    expect(backend.buckets['p1']!.values.expand((b) => b.values).single['by'], 'alice');
    final code = parseInviteCode(link)!;

    // 2) 밥: 초대로 참여 → 프로젝트와 라벨을 받음 → 라벨 하나 추가해서 올림
    await bob.session((c) async {
      final invite = (await c.read(collabControllerProvider).lookupInvite(code))!;
      expect(invite.projectName, 'Pets');
      expect(invite.role, SharedRole.editor);
      final meta = await c.read(collabControllerProvider).join(invite);
      expect(meta!.roleOf('bob'), SharedRole.editor);
      expect(bob.local.projects.single.name, 'Pets');
      expect(bob.local.stored('p1', 'd0')?.label, 'cat');

      await c.read(storageHelperProvider).saveLabelData('p1', 'd1', 'd1.png', _label('d1', 'dog', DateTime(2026, 1, 2)));
      await c.read(cloudSyncProvider.notifier).syncPending();
      expect(c.read(cloudSyncProvider).error, isNull);
    });
    expect(bob.personal.projects, isEmpty, reason: '공동 작업 프로젝트는 개인 클라우드에 올리지 않음');

    // 3) 앨리스: 밥의 라벨을 받고, 멤버별 라벨 수를 봄 → 밥을 보기 권한으로
    await alice.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      expect(alice.local.stored('p1', 'd1')?.label, 'dog');
      final meta = c.read(sharedMetaProvider('p1'))!;
      expect(meta.memberNames, ['Alice', 'Bob']);
      expect(meta.labelCounts, {'alice': 1, 'bob': 1});
      expect(alice.personal.projects, isEmpty, reason: '공동 작업 중에는 개인 클라우드에 없음');
      await c.read(collabControllerProvider).setRole('p1', 'bob', SharedRole.viewer);
    });

    // 4) 밥(보기): 이 기기에서 고친 라벨은 올라가지 않고 원격 값으로 돌아감
    await bob.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      expect(c.read(sharedMetaProvider('p1'))!.roleOf('bob'), SharedRole.viewer);
      await c.read(storageHelperProvider).saveLabelData('p1', 'd0', 'd0.png', _label('d0', 'dog', DateTime(2026, 2, 1)));
      final writes = backend.writes;
      await c.read(cloudSyncProvider.notifier).syncProject('p1');
      expect(backend.writes, writes, reason: '보기 권한은 쓰지 않음');
      expect(bob.local.stored('p1', 'd0')?.label, 'cat');

      // 5) 나가기: 이 기기에서 지우면 멤버에서 빠짐
      await c.read(storageHelperProvider).deleteProject('p1');
      await c.read(cloudSyncProvider.notifier).syncPending();
      expect(c.read(sharedRegistryProvider), isEmpty);
    });
    expect((backend.docs['p1']!['roles'] as Map).keys, ['alice']);

    // 6) 앨리스: 공동 작업 끝내기 → 원격 사본은 지워지고 내 프로젝트는 개인 프로젝트로 남음
    await alice.session((c) async {
      await c.read(collabControllerProvider).endSharing('p1');
      expect(c.read(sharedRegistryProvider), isEmpty);
    });
    expect(backend.docs, isEmpty);
    expect(backend.invites, isEmpty);
    expect(alice.local.projects.single.id, 'p1');
    expect(alice.personal.projects.keys, ['p1'], reason: '끝내면 개인 클라우드로 올라감');
    expect(alice.personal.labelsOf('p1').keys, unorderedEquals(['d0', 'd1']));
  });

  test('멤버에서 내보내지면 다음 동기화 때 개인 프로젝트로 남는다', () async {
    final backend = MemorySharedBackend();
    final alice = Device('alice', 'Alice', backend, projects: [project]);
    final bob = Device('bob', 'Bob', backend);
    final code = await alice.session((c) async {
      await c.read(collabControllerProvider).share(project);
      return parseInviteCode(await c.read(collabControllerProvider).createInviteLink('p1', 'Pets', SharedRole.editor))!;
    });
    await bob.session((c) async {
      final invite = (await c.read(collabControllerProvider).lookupInvite(code))!;
      await c.read(collabControllerProvider).join(invite);
    });
    await alice.session((c) => c.read(collabControllerProvider).removeMember('p1', 'bob'));
    await bob.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      expect(c.read(sharedRegistryProvider), isEmpty);
      expect(bob.local.projects.single.id, 'p1');
      expect(c.read(syncTrackerProvider).infoDirty, contains('p1'));
    });
  });

  test('초대 링크·코드 읽기', () {
    expect(parseInviteCode('https://zae-labeler.web.app/?join=abcdefghijklmnop1234'), 'abcdefghijklmnop1234');
    expect(parseInviteCode('https://x.app/#/?join=abcdefghijklmnop1234'), 'abcdefghijklmnop1234');
    expect(parseInviteCode('  abcdefghijklmnop1234 '), 'abcdefghijklmnop1234');
    expect(parseInviteCode('https://x.app/'), isNull);
    expect(parseInviteCode('short'), isNull);
  });
}

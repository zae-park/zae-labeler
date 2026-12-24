// test/features/cloud/sync/cloud_sync_flow_test.dart
//
// 앱 흐름: 라벨은 로컬에 먼저 저장 → 라벨링 화면(provider)을 나가면 그 프로젝트만 올라감.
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
import 'package:zae_labeler/src/features/label/application/labeling_providers.dart';
import 'package:zae_labeler/src/features/label/application/view_models/classification_labeling_view_model.dart';
import 'package:zae_labeler/src/features/cloud/application/cloud_sync_provider.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/storage/switchable_storage_helper.dart';

import '../../../support/fake_auth.dart';
import '../../../support/in_memory_storage_helper.dart';
import '../../../support/memory_cloud_sync_remote.dart';

void main() {
  final project = Project(
    id: 'p1',
    name: 'P',
    mode: LabelingMode.singleClassification,
    classes: const ['cat', 'dog'],
    dataInfos: const [DataInfo(id: 'd0', fileName: 'a.json', base64Content: 'data:application/json;base64,e30=')],
  );

  Future<(ProviderContainer, InMemoryStorageHelper, MemoryCloudSyncRemote)> setup({bool enabled = true}) async {
    SharedPreferences.setMockInitialValues({'cloud_sync_enabled': enabled, 'labeling_auto_advance': false});
    final prefs = await SharedPreferences.getInstance();
    final local = InMemoryStorageHelper()..projects = [project];
    final remote = MemoryCloudSyncRemote();
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        switchableStorageProvider.overrideWithValue(SwitchableStorageHelper(local)),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        authProvider.overrideWith(() => FakeAuth(FakeUser())),
        cloudSyncRemoteProvider.overrideWithValue(remote),
        sharedRemoteProvider.overrideWithValue(null),
      ],
    );
    addTearDown(c.dispose);
    return (c, local, remote);
  }

  test('라벨링 중에는 로컬에만 저장하고, 화면을 나가면 한 번에 올린다', () async {
    final (c, local, remote) = await setup();
    final sub = c.listen(labelingViewModelProvider(project), (_, __) {});
    final vm = await c.read(labelingViewModelProvider(project).future) as ClassificationLabelingViewModel;

    await vm.toggleLabel('cat');
    await vm.toggleLabel('dog');
    expect(local.stored('p1', 'd0')?.label, 'dog', reason: '로컬에는 바로 저장');
    expect(remote.writes, 0, reason: '라벨링 중에는 올리지 않음');
    expect(c.read(syncTrackerProvider).dirty, {'p1'});

    sub.close();
    await c.pump();
    await pumpEventQueue(times: 50);

    expect(remote.labelsOf('p1').keys, ['d0']);
    expect(remote.writes, 2, reason: '묶음 1개 + 프로젝트 문서 1개(처음)');
    expect(c.read(syncTrackerProvider).hasPending, isFalse);
  });

  test('동기화가 꺼져 있으면 올리지 않고 변경 기록만 남긴다', () async {
    final (c, _, remote) = await setup(enabled: false);
    final sub = c.listen(labelingViewModelProvider(project), (_, __) {});
    final vm = await c.read(labelingViewModelProvider(project).future) as ClassificationLabelingViewModel;
    await vm.toggleLabel('cat');
    sub.close();
    await c.pump();
    await pumpEventQueue(times: 50);

    expect(remote.writes, 0);
    expect(c.read(syncTrackerProvider).dirty, {'p1'});

    // 나중에 켜면 전체 동기화로 올라감
    await c.read(cloudSyncProvider.notifier).setEnabled(true);
    expect(remote.labelsOf('p1').keys, ['d0']);
  });
}

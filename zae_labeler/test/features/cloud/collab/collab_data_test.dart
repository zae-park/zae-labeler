// test/features/cloud/collab/collab_data_test.dart
//
// 공동 작업 v2: 데이터 파일 올리기·받기, 이전 작업 가져오기, 의견 불일치 기록·확정.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/cloud/application/collab_data.dart';
import 'package:zae_labeler/src/features/cloud/application/collab_providers.dart';
import 'package:zae_labeler/src/features/cloud/application/dispute_service.dart';
import 'package:zae_labeler/src/features/cloud/domain/label_dispute.dart';
import 'package:zae_labeler/src/features/cloud/application/label_disputes.dart';
import 'package:zae_labeler/src/features/cloud/domain/shared_project.dart';
import 'package:zae_labeler/src/features/review/domain/quality_stats.dart';
import 'package:zae_labeler/src/features/cloud/application/cloud_sync_provider.dart';

import '../../../support/collab_device.dart';
import '../../../support/memory_shared_remote.dart';

LabelModel _label(String id, String v, DateTime at) => SingleClassificationLabelModel(dataId: id, dataPath: '', label: v, labeledAt: at);

Uint8List _bytes(int n) => Uint8List.fromList(List.filled(n, 7));

void main() {
  // d0·d1: 앨리스 브라우저에만 있는 파일, d2: 인터넷 주소
  const project = Project(
    id: 'p1',
    name: 'Pets',
    mode: LabelingMode.singleClassification,
    classes: ['cat', 'dog'],
    dataInfos: [
      DataInfo(id: 'd0', fileName: 'cat_0.png', mimeType: 'image/png'),
      DataInfo(id: 'd1', fileName: 'dog_1.png', mimeType: 'image/png'),
      DataInfo(id: 'd2', fileName: 'web.png', filePath: 'https://x.com/web.png'),
    ],
  );

  /// 앨리스가 공유하고 밥이 편집자로 참여한 상태
  Future<(MemorySharedBackend, Device, Device)> setUpShared({List<Project> bobProjects = const [], Project shared = project}) async {
    final backend = MemorySharedBackend();
    final alice = Device('alice', 'Alice', backend, projects: [shared]);
    await alice.files.put('d0', _bytes(10));
    await alice.files.put('d1', _bytes(20));
    final bob = Device('bob', 'Bob', backend, projects: bobProjects);
    final code = await alice.session((c) async {
      await c.read(collabControllerProvider).share(shared);
      return parseInviteCode(await c.read(collabControllerProvider).createInviteLink('p1', 'Pets', SharedRole.editor))!;
    });
    await bob.session((c) async {
      final invite = (await c.read(collabControllerProvider).lookupInvite(code))!;
      await c.read(collabControllerProvider).join(invite);
      expect(c.read(collabSetupProvider), {'p1'}, reason: '받은 프로젝트는 시작 준비가 필요함');
    });
    return (backend, alice, bob);
  }

  test('소유자가 Drive에 올리고, 멤버가 Drive를 연결하면 이메일로 공유받아 피커로 골라 받는다', () async {
    final (backend, alice, bob) = await setUpShared();

    await alice.session((c) async {
      final ctl = c.read(collabDataProvider);
      final a = await ctl.scan(project);
      expect(a.count(DataSource.local), 2);
      expect(a.count(DataSource.url), 1);
      expect(a.uploadable, unorderedEquals(['d0', 'd1']));
      final r = await ctl.uploadAll(project, a);
      expect(r.uploaded, 2);
      final meta = c.read(sharedMetaProvider('p1'))!;
      expect(meta.dataFiles, {'d0': 10, 'd1': 20});
      expect(meta.driveFolder, isNotNull);
      expect((await ctl.scan(project)).uploadable, isEmpty);
    });
    expect(backend.drive.files.values.map((f) => f.name), unorderedEquals(['d0__cat_0.png', 'd1__dog_1.png']));
    expect(backend.drive.files.values.map((f) => f.owner).toSet(), {'alice@example.com'}, reason: '소유자 Drive에 보관');

    // 밥: 아직 공유받지 않았으면 이메일만 남김
    await bob.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      final ctl = c.read(collabDataProvider);
      final p = bob.local.projects.single;
      final a = await ctl.scan(p);
      expect(a.count(DataSource.cloud), 2);
      expect(a.ready, 1);
      await expectLater(ctl.downloadAll(p, a.idsOf(DataSource.cloud)), throwsA(isA<DriveShareNeeded>()));
    });
    expect((backend.docs['p1']!['emails'] as Map)['bob'], 'bob@example.com');
    expect(backend.drive.picks, 0);

    // 앨리스: 기다리는 멤버에게 공유
    await alice.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      expect(c.read(sharedMetaProvider('p1'))!.unsharedEmails, ['bob@example.com']);
      expect(await c.read(collabDataProvider).shareWithMembers('p1'), 1);
      expect(c.read(sharedMetaProvider('p1'))!.unsharedEmails, isEmpty);
    });

    // 밥: 피커로 골라 받음
    await bob.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      final ctl = c.read(collabDataProvider);
      final p = bob.local.projects.single;
      var a = await ctl.scan(p);
      final progress = <int>[];
      expect(await ctl.downloadAll(p, a.idsOf(DataSource.cloud), onProgress: (d, _) => progress.add(d)), 2);
      expect(progress, [1, 2]);
      expect(backend.drive.picks, 1);
      expect((await bob.files.get('d1'))!.length, 20);
      a = await ctl.scan(p);
      expect(a.complete, isTrue);
      await c.read(collabSetupProvider.notifier).done('p1');
      expect(c.read(collabSetupProvider), isEmpty);
    });

    // 이미 고른 파일은 다시 고르지 않고 받음
    await bob.files.delete('d0');
    await bob.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      final p = bob.local.projects.single;
      expect(await c.read(collabDataProvider).downloadAll(p, ['d0']), 1);
    });
    expect(backend.drive.picks, 1);
  });

  test('링크 공유를 켜면 멤버가 Google 로그인 없이 받는다', () async {
    final (backend, alice, bob) = await setUpShared();
    await alice.session((c) async {
      final ctl = c.read(collabDataProvider);
      await ctl.uploadAll(project, await ctl.scan(project));
      await ctl.setLinkSharing('p1', true);
      expect(c.read(sharedMetaProvider('p1'))!.drivePublic, isTrue);
    });
    await bob.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      final p = bob.local.projects.single;
      expect(await c.read(collabDataProvider).downloadAll(p, ['d0', 'd1']), 2);
    });
    expect(bob.lastDrive!.connects, 0);

    // 끄면 다시 이메일 공유가 필요
    await alice.session((c) => c.read(collabDataProvider).setLinkSharing('p1', false));
    await bob.files.delete('d0');
    await bob.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      final p = bob.local.projects.single;
      await expectLater(c.read(collabDataProvider).downloadAll(p, ['d0']), throwsA(isA<DriveShareNeeded>()));
    });
  });

  test('Drive 공간이 가득 차면 건너뛴 수를 알려 준다', () async {
    final (backend, alice, _) = await setUpShared();
    backend.drive.quotaFull = true;
    await alice.session((c) async {
      final ctl = c.read(collabDataProvider);
      final r = await ctl.uploadAll(project, await ctl.scan(project));
      expect(r.uploaded, 0);
      expect(r.overQuota, 2);
    });
  });

  test('공동 작업을 끝내도 소유자 Drive의 파일은 남는다', () async {
    final (backend, alice, _) = await setUpShared();
    await alice.session((c) async {
      final ctl = c.read(collabDataProvider);
      await ctl.uploadAll(project, await ctl.scan(project));
      await c.read(collabControllerProvider).endSharing('p1');
    });
    expect(backend.drive.files, hasLength(2));
  });

  test('개인 프로젝트: 내 Drive에 올리고 같은 계정의 다른 기기에서 받는다', () async {
    final backend = MemorySharedBackend();
    final laptop = Device('me', 'Me', backend, projects: [project]);
    final phone = Device('me', 'Me', backend, projects: [project]);
    await laptop.files.put('d0', _bytes(10));
    await laptop.files.put('d1', _bytes(20));

    await laptop.session((c) async {
      final ctl = c.read(collabDataProvider);
      final s = await ctl.driveStatus(project);
      expect(s.availability.uploadable, unorderedEquals(['d0', 'd1']));
      expect((await ctl.backupToDrive(project, s)).uploaded, 2);
      expect((await ctl.driveStatus(project)).availability.uploadable, isEmpty);
    });

    await phone.session((c) async {
      final ctl = c.read(collabDataProvider);
      final s = await ctl.driveStatus(project);
      expect(s.downloadable, unorderedEquals(['d0', 'd1']));
      expect(await ctl.restoreFromDrive(project, s), 2);
      expect((await ctl.driveStatus(project)).availability.complete, isTrue);
    });
    expect((await phone.files.get('d1'))!.length, 20);
    expect(backend.drive.folders, hasLength(1), reason: '같은 계정은 같은 폴더를 씀');
  });

  test('혼자 하던 프로젝트의 라벨을 파일 이름으로 가져온다(더 새로운 것만)', () async {
    final mine = const Project(
      id: 'mine',
      name: 'My pets',
      mode: LabelingMode.singleClassification,
      classes: ['cat', 'dog'],
      dataInfos: [
        DataInfo(id: 'x0', fileName: 'Cat_0.PNG'),
        DataInfo(id: 'x1', fileName: 'dog_1.png'),
        DataInfo(id: 'x9', fileName: 'other.png'),
      ],
    );
    final (backend, alice, bob) = await setUpShared(bobProjects: [mine]);
    // 공동 작업 쪽 d1은 이미 더 새 라벨이 있음
    await alice.session((c) async {
      await c.read(storageHelperProvider).saveLabelData('p1', 'd1', '', _label('d1', 'cat', DateTime(2026, 6, 1)));
      await c.read(cloudSyncProvider.notifier).syncPending();
    });
    bob.local.seed('mine', [_label('x0', 'cat', DateTime(2026, 3, 1)), _label('x1', 'dog', DateTime(2026, 3, 1)), _label('x9', 'dog', DateTime(2026, 3, 1))]);

    await bob.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      final ctl = c.read(collabDataProvider);
      final target = bob.local.projects.firstWhere((p) => p.id == 'p1');
      final candidates = ctl.importCandidates(target, bob.local.projects);
      expect(candidates.map((p) => p.id), ['mine'], reason: '공동 작업 프로젝트 자신은 후보가 아님');
      expect(await ctl.importLabels(target: target, source: mine), 1);
      expect(bob.local.stored('p1', 'd0')?.label, 'cat');
      expect(bob.local.stored('p1', 'd1')?.label, 'cat', reason: '공동 작업 쪽이 더 새로우면 그대로');
    });
    final d0 = backend.buckets['p1']!.values.expand((b) => b.entries).firstWhere((e) => e.key == 'd0').value;
    expect(d0['by'], 'bob', reason: '가져온 라벨이 공동 작업 저장소로 올라감');
  });

  String? bucketLabel(MemorySharedBackend backend, String id) {
    final e = backend.buckets['p1']!.values.expand((b) => b.entries).firstWhere((e) => e.key == id).value;
    return (e['label_data'] as Map)['label'] as String?;
  }

  test('두 사람이 같은 항목을 다르게 고치면 먼저 올린 값이 남고 "검수 대기"로 공유되며, 소유자가 확정하면 모두에게 퍼진다', () async {
    final (backend, alice, bob) = await setUpShared();
    await alice.session((c) => c.read(cloudSyncProvider.notifier).syncAll());
    await bob.session((c) => c.read(cloudSyncProvider.notifier).syncAll());

    final later = DateTime.now().add(const Duration(minutes: 1));
    await alice.session((c) async {
      await c.read(storageHelperProvider).saveLabelData('p1', 'd0', '', _label('d0', 'cat', later));
      await c.read(cloudSyncProvider.notifier).syncPending();
      expect(c.read(labelDisputesProvider), isEmpty, reason: '먼저 올린 쪽은 불일치 없음');
    });

    await bob.session((c) async {
      await c.read(storageHelperProvider).saveLabelData('p1', 'd0', '', _label('d0', 'dog', later.add(const Duration(minutes: 1))));
      // 상대가 고치지 않은 항목은 불일치가 아님
      await c.read(storageHelperProvider).saveLabelData('p1', 'd1', '', _label('d1', 'dog', later));
      await c.read(cloudSyncProvider.notifier).syncPending();
      final open = c.read(openDisputesProvider('p1'));
      expect(open.keys, ['d0']);
      expect(open['d0']!.entries.keys.toSet(), {'alice', 'bob'});
      expect(bob.local.stored('p1', 'd0')?.label, 'cat', reason: '나중 값이 자동으로 이기지 않고 서버 값이 남음');
      expect(bob.local.stored('p1', 'd1')?.label, 'dog');

      // 검수 대기 중에 또 고쳐도 서버 값은 그대로, 내 후보만 바뀜
      await c.read(storageHelperProvider).saveLabelData('p1', 'd0', '', _label('d0', 'dog', later.add(const Duration(minutes: 2))));
      await c.read(cloudSyncProvider.notifier).syncPending();
      expect(bob.local.stored('p1', 'd0')?.label, 'cat');

      // 편집자는 확정할 수 없음
      final d = c.read(openDisputesProvider('p1'))['d0']!;
      await expectLater(c.read(disputeServiceProvider).resolve(project: project, dispute: d, pick: d.entries['bob']!, chosen: 'bob'), throwsA(anything));
    });
    expect(bucketLabel(backend, 'd0'), 'cat');
    expect(backend.disputes['p1']!['d0']!['status'], 'open');

    // 소유자: 동기화하면 불일치가 보이고, 밥의 값으로 확정
    await alice.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      final d = c.read(openDisputesProvider('p1'))['d0']!;
      expect(LabelDispute.preview(d.entries['bob']!), 'dog');
      await c.read(disputeServiceProvider).resolve(project: project, dispute: d, pick: d.entries['bob']!, chosen: 'bob', note: '귀 모양');
      await c.read(cloudSyncProvider.notifier).syncAll();
      expect(c.read(openDisputesProvider('p1')), isEmpty);
      expect(alice.local.stored('p1', 'd0')?.label, 'dog');
      final p = alice.local.projects.firstWhere((p) => p.id == 'p1');
      expect(p.review['d0']?.status, ReviewStatus.approved);
    });
    expect(bucketLabel(backend, 'd0'), 'dog');
    expect(backend.disputes['p1']!['d0']!['status'], 'resolved');
    expect(backend.disputes['p1']!['d0']!['note'], '귀 모양');

    // 밥: 확정된 값을 받고, 확정 기록(누가·메모)을 봄
    await bob.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      expect(bob.local.stored('p1', 'd0')?.label, 'dog');
      final d = c.read(projectDisputesProvider('p1'))['d0']!;
      expect(d.resolved, isTrue);
      expect(d.resolvedBy, 'alice');
      expect(d.chosen, 'bob');
      expect(c.read(openDisputesProvider('p1')), isEmpty);
    });
  });

  test('의견 불일치 기록을 읽거나 쓸 권한이 없어도 라벨 동기화는 계속된다', () async {
    final (backend, alice, bob) = await setUpShared();
    await alice.session((c) => c.read(cloudSyncProvider.notifier).syncAll());
    await bob.session((c) => c.read(cloudSyncProvider.notifier).syncAll());
    backend.denyDisputes = true;
    final later = DateTime.now().add(const Duration(minutes: 1));
    await alice.session((c) async {
      await c.read(storageHelperProvider).saveLabelData('p1', 'd0', '', _label('d0', 'cat', later));
      await c.read(cloudSyncProvider.notifier).syncAll();
      expect(c.read(cloudSyncProvider).error, isNull);
    });
    await bob.session((c) async {
      await c.read(storageHelperProvider).saveLabelData('p1', 'd0', '', _label('d0', 'dog', later.add(const Duration(minutes: 1))));
      await c.read(storageHelperProvider).saveLabelData('p1', 'd1', '', _label('d1', 'dog', later));
      await c.read(cloudSyncProvider.notifier).syncAll();
      expect(c.read(cloudSyncProvider).error, isNull, reason: '불일치 기록 실패는 동기화 실패가 아님');
      expect(bob.local.stored('p1', 'd0')?.label, 'cat', reason: '먼저 올린 값이 남는 규칙은 그대로');
    });
    expect(bucketLabel(backend, 'd1'), 'dog');
  });

  test('검수자도 확정할 수 있고, 공동 작업을 끝내면 불일치 기록도 지운다', () async {
    final (backend, alice, bob) = await setUpShared();
    await alice.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      await c.read(collabControllerProvider).setRole('p1', 'bob', SharedRole.reviewer);
    });
    await bob.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      final remote = c.read(sharedRemoteProvider)!;
      final now = DateTime.now();
      final d = LabelDispute(
        itemId: 'd2',
        entries: {
          'alice': {
            'data_id': 'd2',
            'mode': 'singleClassification',
            'labeled_at': now.toIso8601String(),
            'label_data': {'label': 'cat'},
          },
        },
        createdAt: now,
        updatedAt: now,
      );
      await remote.putDispute('p1', d);
      await c.read(disputeServiceProvider).resolve(project: project, dispute: d, pick: d.entries['alice']!, chosen: 'alice');
      expect(c.read(projectDisputesProvider('p1'))['d2']!.resolvedBy, 'bob');
    });
    expect(backend.disputes['p1']!['d2']!['status'], 'resolved');
    await alice.session((c) => c.read(collabControllerProvider).endSharing('p1'));
    expect(backend.disputes['p1'], isNull);
  });

  test('블라인드 이중 라벨링: 다른 사람 라벨은 내가 라벨링할 때까지 안 보이고, 같으면 일치·다르면 검수 대기로 기록된다', () async {
    final (backend, alice, bob) = await setUpShared(shared: project.copyWith(doubleCheck: 100));
    await alice.session((c) => c.read(cloudSyncProvider.notifier).syncAll());
    await bob.session((c) => c.read(cloudSyncProvider.notifier).syncAll());

    final later = DateTime.now().add(const Duration(minutes: 1));
    await alice.session((c) async {
      await c.read(storageHelperProvider).saveLabelData('p1', 'd0', '', _label('d0', 'cat', later));
      await c.read(storageHelperProvider).saveLabelData('p1', 'd1', '', _label('d1', 'cat', later));
      await c.read(cloudSyncProvider.notifier).syncPending();
    });

    await bob.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      expect(bob.local.stored('p1', 'd0'), isNull, reason: '내가 라벨링하기 전에는 앨리스 라벨을 받지 않음');
      expect(bob.local.stored('p1', 'd1'), isNull);

      await c.read(storageHelperProvider).saveLabelData('p1', 'd0', '', _label('d0', 'cat', later.add(const Duration(minutes: 1))));
      await c.read(storageHelperProvider).saveLabelData('p1', 'd1', '', _label('d1', 'dog', later.add(const Duration(minutes: 1))));
      await c.read(cloudSyncProvider.notifier).syncPending();

      final all = c.read(projectDisputesProvider('p1'));
      expect(all['d0']!.kind, DisputeKind.check);
      expect(all['d0']!.agreedCheck, isTrue, reason: '같으면 일치로 끝남');
      expect(all['d1']!.kind, DisputeKind.check);
      expect(all['d1']!.open, isTrue, reason: '다르면 검수 대기');
      expect(bob.local.stored('p1', 'd1')?.label, 'cat', reason: '서버에 먼저 올라간 값이 남음');
      expect(c.read(openDisputesProvider('p1')).keys, ['d1']);

      final p = bob.local.projects.firstWhere((p) => p.id == 'p1');
      expect(p.doubleCheck, 100, reason: '설정이 멤버에게 퍼짐');
    });
    expect(backend.disputes['p1']!['d0']!['chosen'], LabelDispute.agree);

    // 품질 카드용 지표: 두 표본, 일치도 50%
    await alice.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      final p = alice.local.projects.firstWhere((p) => p.id == 'p1');
      final report = computeQuality(project: p, labelBy: const {}, disputes: c.read(projectDisputesProvider('p1')));
      expect(report.checkCount, 2);
      expect(report.checkAgreement, 0.5);
      expect(report.kappa, 0);
    });
  });
}

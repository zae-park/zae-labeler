// test/features/cloud/collab/submission_flow_test.dart
//
// 제출 흐름: 편집자가 라벨을 골라 검수에 냄 → 검수자가 동기화하면 낸 그대로의 항목이 대기열에 보임
// → 편집자가 낸 뒤 고치면 제출이 풀림(다시 내야 함). 다른 사람이 마지막으로 고친 라벨은 내 제출 후보가 아님.
import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/infra/repositories/repository_providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_fingerprint.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/cloud/application/collab_providers.dart';
import 'package:zae_labeler/src/features/cloud/application/label_submissions.dart';
import 'package:zae_labeler/src/features/cloud/domain/label_submissions.dart';
import 'package:zae_labeler/src/features/cloud/domain/shared_project.dart';
import 'package:zae_labeler/src/features/cloud/application/cloud_sync_provider.dart';

import '../../../support/collab_device.dart';
import '../../../support/memory_shared_remote.dart';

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
      DataInfo(id: 'd2', fileName: 'd2.png', filePath: 'https://x.com/d2.png'),
    ],
  );

  group('제출 기록(순수 값)', () {
    final cat = _label('d0', 'cat', DateTime(2026));
    final dog = _label('d0', 'dog', DateTime(2026, 2));
    final none = ProjectSubmissions.empty;

    test('낸 그대로일 때만 제출됨, 고치면 풀림, 되돌리면 다시 제출됨', () async {
      final s = none.withUser('bob', {'d0': ProjectSubmissionsTest.fp(cat)});
      expect(s.submitterOf('d0', cat), 'bob');
      expect(s.submitterOf('d0', dog), isNull);
      expect(s.changedSinceSubmit('bob', 'd0', dog), isTrue);
      expect(s.submittedBy('bob', 'd0', _label('d0', 'cat', DateTime(2027))), isTrue, reason: '저장 시각은 무시');
      expect(s.withUser('bob', {'d0': null}).isEmpty, isTrue);
      expect(ProjectSubmissions.fromJson(s.toJson()).submitterOf('d0', cat), 'bob');
    });
  });

  test('편집자 제출 → 검수자 대기열 → 낸 뒤 고치면 다시 내야 함', () async {
    final backend = MemorySharedBackend();
    final alice = Device('alice', 'Alice', backend, projects: [project]);
    final bob = Device('bob', 'Bob', backend);

    final link = await alice.session((c) async {
      await c.read(collabControllerProvider).share(project);
      return c.read(collabControllerProvider).createInviteLink('p1', 'Pets', SharedRole.editor);
    });

    // 밥: 참여 → 라벨 둘 → 제출 후보는 둘(아무도 고치지 않은 d2는 라벨이 없어 빠짐) → 하나만 냄
    await bob.session((c) async {
      final invite = (await c.read(collabControllerProvider).lookupInvite(parseInviteCode(link)!))!;
      await c.read(collabControllerProvider).join(invite);
      expect(c.read(needsSubmitProvider('p1')), isTrue);
      final store = c.read(storageHelperProvider);
      await store.saveLabelData('p1', 'd0', 'd0.png', _label('d0', 'cat', DateTime(2026, 1, 1)));
      await store.saveLabelData('p1', 'd1', 'd1.png', _label('d1', 'dog', DateTime(2026, 1, 1)));
      final labels = await c.read(labelRepositoryProvider).loadLabelMap('p1');
      final svc = c.read(submissionServiceProvider);
      expect([for (final x in svc.candidates('p1', labels, hasWarning: (_) => false)) x.id]..sort(), ['d0', 'd1']);
      expect(await svc.submit('p1', {'d0': labels['d0']!}), 1);
      expect(backend.submissions['p1']!['bob']!.keys, ['d0']);
      expect(backend.buckets['p1']!.values.expand((b) => b.keys), contains('d0'), reason: '내기 전에 라벨을 먼저 올림');
      expect([for (final x in svc.candidates('p1', labels, hasWarning: (_) => false)) x.id], ['d1']);
    });

    // 앨리스(소유자): 동기화하면 밥이 낸 d0이 낸 그대로 보임. 혼자 쓰는 사람처럼 제출할 필요는 없지만 쓸 수는 있음.
    await alice.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      final subs = c.read(projectSubmissionsProvider('p1'));
      final labels = await c.read(labelRepositoryProvider).loadLabelMap('p1');
      expect(subs.validOf(labels), {'d0': 'bob'});
      // 밥이 마지막으로 고친 라벨은 앨리스의 제출 후보가 아님
      expect(c.read(submissionServiceProvider).candidates('p1', labels, hasWarning: (_) => false), isEmpty);
    });

    // 밥: 낸 뒤 d0을 고침 → 제출이 풀리고 다시 후보가 됨(다시 냄 표시)
    await bob.session((c) async {
      await c.read(storageHelperProvider).saveLabelData('p1', 'd0', 'd0.png', _label('d0', 'dog', DateTime(2026, 1, 3)));
      await c.read(cloudSyncProvider.notifier).syncPending();
      final labels = await c.read(labelRepositoryProvider).loadLabelMap('p1');
      final cands = c.read(submissionServiceProvider).candidates('p1', labels, hasWarning: (_) => false);
      expect(cands.firstWhere((x) => x.id == 'd0').resubmit, isTrue);
    });

    await alice.session((c) async {
      await c.read(cloudSyncProvider.notifier).syncAll();
      final labels = await c.read(labelRepositoryProvider).loadLabelMap('p1');
      expect(c.read(projectSubmissionsProvider('p1')).validOf(labels), isEmpty, reason: '고친 라벨은 대기열에서 빠짐');
    });
  });

  test('보기 권한은 제출할 수 없음, 혼자 쓰는 프로젝트는 제출 단계가 없음', () async {
    final backend = MemorySharedBackend();
    final solo = Device('alice', 'Alice', backend, projects: [project]);
    await solo.session((c) async => expect(c.read(needsSubmitProvider('p1')), isFalse));
    await expectLater(MemorySharedRemote(backend, uid: 'x', userName: 'X').putMySubmissions('p1', {'d0': 'f'}), throwsA(anything));
  });
}

/// 테스트에서 지문을 만드는 도우미
class ProjectSubmissionsTest {
  static String fp(LabelModel m) => labelFingerprint(m);
}

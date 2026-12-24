// lib/src/features/cloud/collab/dispute_service.dart
//
// 의견 불일치 기록·갱신·확정. 동기화(cloud_sync_provider)와 화면(라벨링·검수)이 이것만 부릅니다.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';

import '../../../infra/infra_providers.dart';

import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../project/providers/project_providers.dart';
import '../sync/cloud_sync_engine.dart';
import '../sync/cloud_sync_provider.dart';
import '../sync/label_conflict.dart';
import 'collab_providers.dart';
import 'label_dispute.dart';
import 'label_disputes.dart';
import 'shared_remote.dart';

class DisputeService {
  DisputeService(this.ref);
  final Ref ref;

  /// 확정한 기록을 남겨 두는 기간(지나면 소유자·검수자가 동기화할 때 지움)
  static const keepResolved = Duration(days: 30);

  LabelDisputes get _cache => ref.read(labelDisputesProvider.notifier);

  /// 원격 목록으로 이 기기 사본을 바꾸고 돌려줍니다. 읽을 수 없으면(오프라인·규칙 미배포) 사본 그대로.
  /// 이 기기에만 있는 "검수 대기"(올리기 실패)는 다시 올려 봅니다.
  Future<Map<String, LabelDispute>> refresh(SharedProjectsRemote remote, String projectId) async {
    final Map<String, LabelDispute> list;
    try {
      list = await remote.getDisputes(projectId);
    } catch (e) {
      debugPrint('⚠️ [Dispute] 목록을 읽지 못함: $e');
      return _cache.of(projectId);
    }
    for (final d in _cache.of(projectId).values) {
      if (d.open && !list.containsKey(d.itemId)) {
        list[d.itemId] = d;
        try {
          await remote.putDispute(projectId, d, merge: true);
        } catch (_) {}
      }
    }
    if (remote.metas[projectId]?.roleOf(remote.uid)?.canResolve ?? false) {
      final cutoff = DateTime.now().subtract(keepResolved);
      for (final d in list.values.where((d) => d.resolved && d.updatedAt.isBefore(cutoff)).toList()) {
        try {
          await remote.deleteDispute(projectId, d.itemId);
          list.remove(d.itemId);
        } catch (_) {}
      }
    }
    await _cache.setProject(projectId, list);
    return list;
  }

  /// 동기화가 찾은 충돌을 "검수 대기"로 기록합니다(서버 값은 그대로, 내 값은 후보로).
  Future<void> record(SharedProjectsRemote remote, String projectId, List<LabelConflict> conflicts) async {
    final me = remote.uid;
    final now = DateTime.now();
    final out = <LabelDispute>[];
    for (final c in conflicts) {
      final entries = {if (c.by.isNotEmpty && c.by != me) c.by: c.theirs, me: c.mine};
      final cur = _cache.find(projectId, c.dataId);
      final LabelDispute d;
      if (c.check) {
        // 이중 라벨링: 같으면 일치로 끝내고, 다르면 검수 대기
        final same = CloudSyncEngine.canon(c.mine['label_data']) == CloudSyncEngine.canon(c.theirs['label_data']);
        d = LabelDispute(
          itemId: c.dataId,
          kind: DisputeKind.check,
          entries: entries,
          createdAt: now,
          updatedAt: now,
          resolved: same,
          resolvedBy: same ? me : null,
          chosen: same ? LabelDispute.agree : null,
        );
      } else {
        d = (cur != null && cur.open)
            ? cur.copyWith(entries: {...cur.entries, ...entries}, updatedAt: now)
            : LabelDispute(itemId: c.dataId, entries: entries, createdAt: now, updatedAt: now);
      }
      out.add(d);
      try {
        // 확정됐던 항목이 다시 어긋나면 지난 후보를 비우고 새로 엽니다.
        await remote.putDispute(projectId, d, merge: !c.check && (cur == null || cur.open));
      } catch (e) {
        debugPrint('⚠️ [Dispute] 기록을 올리지 못함(다음 동기화 때 다시): $e');
      }
    }
    await _cache.putAll(projectId, out);
  }

  /// 소유자·검수자: [pick] 값으로 확정합니다. 새 시각으로 저장돼 모든 멤버에게 퍼지고, 검수 "승인"으로 표시됩니다.
  /// [chosen]은 고른 후보의 uid(직접 고쳤으면 [LabelDispute.custom]). [save]가 있으면 그걸로 저장합니다(열린 라벨링 화면).
  Future<void> resolve({
    required Project project,
    required LabelDispute dispute,
    required Map<String, dynamic> pick,
    required String chosen,
    String note = '',
    Future<void> Function(LabelModel model)? save,
  }) async {
    final remote = ref.read(sharedRemoteProvider) ?? (throw StateError('sign-in required'));
    final now = DateTime.now();
    final done = dispute.copyWith(resolved: true, resolvedBy: remote.uid, chosen: chosen, note: note.trim(), updatedAt: now);
    await remote.putDispute(project.id, done);
    await _cache.putAll(project.id, [done]);

    // 확정 값이 동기화에서 이기도록 모든 후보보다 늦은 시각으로 저장합니다(기기 시계가 어긋나도).
    var at = now;
    for (final e in [...dispute.entries.values, pick]) {
      final t = DateTime.tryParse('${e['labeled_at']}');
      if (t != null && !at.isAfter(t)) at = t.add(const Duration(milliseconds: 1));
    }
    final model = CloudSyncEngine.modelOf({...pick, 'data_id': dispute.itemId, 'labeled_at': at.toIso8601String()}, project.mode);
    if (save != null) {
      await save(model);
    } else {
      await ref.read(storageHelperProvider).saveLabelData(project.id, dispute.itemId, model.dataPath ?? '', model);
      ref.read(storageRevisionProvider.notifier).bump();
    }
    await ref.read(projectListProvider.future);
    await ref.read(projectListProvider.notifier).setReviewMark(project.id, dispute.itemId, const ReviewMark.approved());
    final sync = trySyncNotifier(ref);
    // 동기화를 쓸 수 없는 환경(테스트 등)이면 다음 동기화 때 올라갑니다.
    if (sync != null) await sync.syncProject(project.id);
  }

  /// [pick]과 같은 내용의 후보 uid, 없으면 [LabelDispute.custom]
  static String chosenFor(LabelDispute d, Map<String, dynamic> pick) {
    final c = CloudSyncEngine.canon(pick['label_data']);
    for (final e in d.ordered) {
      if (CloudSyncEngine.canon(e.value['label_data']) == c) return e.key;
    }
    return LabelDispute.custom;
  }
}

final disputeServiceProvider = Provider<DisputeService>(DisputeService.new);

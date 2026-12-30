// lib/src/features/review/application/review_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';

import '../../label/label.dart';

import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../project/project.dart';
import '../../cloud/cloud.dart';
import '../domain/collab_review.dart';
import '../domain/project_stats.dart';
import '../domain/quality_stats.dart';

/// 목록에 있는 최신 프로젝트(검수 표시가 바뀌면 바로 반영).
final projectByIdProvider = Provider.autoDispose.family<Project?, String>((ref, id) {
  return ref.watch(projectListProvider).value?.where((p) => p.id == id).firstOrNull;
});

/// 프로젝트의 모든 라벨. 라벨링 화면에서 돌아오면 invalidate 해서 다시 읽습니다.
final reviewLabelsProvider = FutureProvider.autoDispose.family<List<LabelModel>, String>((ref, id) {
  ref.watch(storageRevisionProvider);
  return ref.watch(labelUseCasesProvider).labelRepo.loadAllLabels(id);
}, retry: (_, __) => null);

/// 검수·통계 화면 값.
final projectStatsProvider = Provider.autoDispose.family<AsyncValue<ProjectStats>, String>((ref, id) {
  final project = ref.watch(projectByIdProvider(id));
  final labels = ref.watch(reviewLabelsProvider(id));
  if (project == null) return const AsyncLoading();
  return labels.whenData((l) => computeProjectStats(project, l));
});

/// 라벨링 화면에서 보는 현재 항목의 검수 표시.
final reviewMarkProvider = Provider.autoDispose.family<ReviewMark?, (String, String)>((ref, key) {
  return ref.watch(projectByIdProvider(key.$1))?.review[key.$2];
});

/// 공동 작업 프로젝트의 검수 요약(불일치·품질·멤버 이름)을 지금 값으로 읽습니다. 공동 작업이 아니면 null.
/// [progress]: 항목 id → 완료 여부(항목 배정 진행을 셀 때).
CollabReview? readCollabReview(Ref ref, Project project, {Map<String, bool> progress = const {}}) {
  final meta = ref.read(sharedMetaProvider(project.id));
  if (meta == null) return null;
  final disputes = ref.read(projectDisputesProvider(project.id));
  final report = computeQuality(
    project: project,
    labelBy: ref.read(sharedRemoteProvider)?.labelAuthorsOf(project.id) ?? const {},
    disputes: disputes,
    progress: project.assignees.isEmpty ? const {} : progress,
  );
  return CollabReview(
    openDisputes: {
      for (final d in disputes.values)
        if (d.open) d.itemId,
    },
    resolvedDisputes: {
      for (final d in disputes.values)
        if (!d.open) d.itemId,
    },
    quality: report.isEmpty ? null : report,
    names: meta.names,
    me: ref.read(currentUidProvider),
    submissions: ref.read(projectSubmissionsProvider(project.id)),
  );
}

/// 프로젝트 카드의 제출 현황(공동 작업이고 낸 것이 있을 때만). 라벨이나 제출 기록, 검수 표시가 바뀌면 다시 셉니다.
final projectSubmissionStatusProvider = FutureProvider.autoDispose.family<SubmissionStatus, String>((ref, id) async {
  final subs = ref.watch(projectSubmissionsProvider(id));
  if (subs.isEmpty || ref.watch(sharedMetaProvider(id)) == null) return SubmissionStatus.empty;
  ref.watch(storageRevisionProvider);
  final review = ref.watch(projectByIdProvider(id).select((p) => p?.review));
  if (review == null) return SubmissionStatus.empty;
  final labels = await ref.watch(labelUseCasesProvider).labelRepo.loadLabelMap(id);
  return SubmissionStatus.of(subs, labels, (i) => review[i]);
}, retry: (_, __) => null);

// lib/src/features/review/providers/review_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';

import '../../label/providers/label_di.dart';

import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../project/providers/project_providers.dart';
import '../logic/project_stats.dart';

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

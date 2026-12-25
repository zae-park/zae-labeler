// lib/src/features/project/application/project_providers.dart
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';

import '../../../infra/infra_providers.dart';
import 'project_di.dart';
import '../../../infra/repositories/repository_providers.dart';

import '../../../core/models/project/project_model.dart';
import '../../activity/activity.dart';
import '../../../core/logic/labeling_summary.dart';

// ─────────────────────────────────────────────────────────────────────────────
// 프로젝트 목록
// ─────────────────────────────────────────────────────────────────────────────

/// 저장소의 프로젝트 목록. 스토리지가 바뀌면([storageRevisionProvider]) 자동으로 다시 읽습니다.
class ProjectListNotifier extends AsyncNotifier<List<Project>> {
  @override
  Future<List<Project>> build() {
    ref.watch(storageRevisionProvider);
    return ref.watch(projectUseCasesProvider).fetchAll();
  }

  List<Project> get _current => state.value ?? const [];

  /// 저장소에서 다시 읽습니다.
  Future<void> reload() async {
    ref.invalidateSelf();
    await future;
  }

  /// 메모리 목록만 갱신합니다(이미 저장된 프로젝트를 반영할 때).
  void syncLocal(Project project) {
    final list = [..._current];
    final i = list.indexWhere((p) => p.id == project.id);
    i < 0 ? list.add(project) : list[i] = project;
    state = AsyncData(List.unmodifiable(list));
  }

  /// 추가 또는 갱신 후 목록 전체를 저장합니다.
  Future<void> upsert(Project project) async {
    await _save(project);
    ref.invalidate(projectSummaryProvider(project.id));
  }

  /// 프로젝트 파일 가져오기: 담긴 라벨도 함께 넣습니다. 반환값은 넣은 라벨 수.
  Future<int> importProject(Project project) async {
    final (clean, count) = await ref.read(projectUseCasesProvider).absorbImportedLabels(project);
    await upsert(clean);
    return count;
  }

  /// 검수 표시만 바뀐 경우: 진행률(라벨만으로 계산)은 그대로라 라벨을 다시 읽지 않습니다.
  Future<void> _saveReview(Project project) => _save(project);

  Future<void> _save(Project project) async {
    syncLocal(project);
    await ref.read(projectUseCasesProvider).saveAll(_current);
  }

  /// 검수 표시를 바꿉니다([mark]가 null이면 지움). 프로젝트 정보로 저장·동기화됩니다.
  Future<void> setReviewMark(String projectId, String itemId, ReviewMark? mark) async {
    final p = _current.where((p) => p.id == projectId).firstOrNull;
    if (p == null || p.review[itemId] == mark) return;
    _recordReview(p, {itemId: mark});
    await _saveReview(p.copyWith(review: p.review.set(itemId, mark, by: _reviewer)));
  }

  /// 검수한 사람(로그인했으면 uid, 아니면 null)
  String? get _reviewer {
    final a = ref.read(activityActorProvider);
    return a == ActivityActor.local ? null : a.id;
  }

  /// 검수 표시 변경을 작업 이력에 남깁니다. 한 항목이면 항목 이름과 함께, 여러 항목이면 종류별로 묶어 한 건씩.
  void _recordReview(Project p, Map<String, ReviewMark?> marks) {
    ActivityType typeOf(ReviewMark? m) => switch (m?.status) {
      null => ActivityType.reviewCleared,
      ReviewStatus.approved => ActivityType.reviewApproved,
      ReviewStatus.needsFix => ActivityType.reviewNeedsFix,
      ReviewStatus.aiSuggested => ActivityType.reviewAiSuggested,
    };
    final changed = {
      for (final e in marks.entries)
        if (p.review[e.key] != e.value) e.key: e.value,
    };
    if (changed.isEmpty) return;
    if (changed.length == 1) {
      final e = changed.entries.single;
      final name = p.dataInfos.where((d) => d.id == e.key).firstOrNull?.fileName;
      ref.recordActivity(p.id, typeOf(e.value), itemId: e.key, itemName: name, detail: e.value?.note);
      return;
    }
    final byType = <ActivityType, int>{};
    for (final m in changed.values) {
      byType.update(typeOf(m), (n) => n + 1, ifAbsent: () => 1);
    }
    for (final e in byType.entries) {
      ref.recordActivity(p.id, e.key, count: e.value);
    }
  }

  /// 여러 항목의 검수 표시를 한 번에 바꿉니다(저장 1번).
  Future<void> setReviewMarks(String projectId, Map<String, ReviewMark?> marks) async {
    final p = _current.where((p) => p.id == projectId).firstOrNull;
    if (p == null || marks.isEmpty) return;
    _recordReview(p, marks);
    var review = p.review;
    for (final e in marks.entries) {
      review = review.set(e.key, e.value, by: _reviewer);
    }
    await _saveReview(p.copyWith(review: review));
  }

  /// 프로젝트와 라벨, 기기에 보관된 데이터 파일을 모두 삭제합니다.
  Future<void> remove(String projectId) async {
    final dataIds = [for (final p in _current.where((p) => p.id == projectId)) ...p.dataInfos.map((d) => d.id)];
    await ref.read(projectUseCasesProvider).deleteProjectFully(projectId);
    await ref.read(activityLogProvider).deleteProject(projectId);
    await _deleteLocalFiles(dataIds);
    state = AsyncData(List.unmodifiable(_current.where((p) => p.id != projectId)));
    ref.invalidate(projectSummaryProvider(projectId));
  }

  Future<void> _deleteLocalFiles(List<String> dataIds) async {
    try {
      await ref.read(localFileStoreProvider).deleteAll(dataIds);
    } catch (e) {
      debugPrint('⚠️ 로컬 데이터 파일 정리 실패: $e');
    }
  }

  /// 설정 파일을 내보내고 경로/URL을 돌려줍니다.
  Future<String> exportConfig(Project project) => ref.read(projectUseCasesProvider).exportConfig(project);
}

final projectListProvider = AsyncNotifierProvider<ProjectListNotifier, List<Project>>(ProjectListNotifier.new);

/// 프로젝트별 라벨링 진행률 요약. 실패하면 빈 요약을 돌려줍니다.
/// - 목록에 이미 있는 [Project]를 사용하므로 프로젝트마다 목록 전체를 다시 읽지 않습니다(라벨만 조회).
/// - 전체 새로고침은 `ref.invalidate(projectSummaryProvider)`.
final projectSummaryProvider = FutureProvider.family<LabelingSummary, String>((ref, projectId) async {
  ref.watch(storageRevisionProvider);
  final labels = ref.watch(labelRepositoryProvider);
  try {
    final projects = await ref.read(projectListProvider.future);
    final project = projects.where((p) => p.id == projectId).firstOrNull ?? await ref.read(projectRepositoryProvider).findById(projectId);
    if (project == null) return LabelingSummary.empty();
    return LabelingSummary.of(project, await labels.loadAllLabels(projectId));
  } catch (e) {
    debugPrint('❌ Failed to fetch summary for project $projectId: $e');
    return LabelingSummary.empty();
  }
}, retry: (_, __) => null);

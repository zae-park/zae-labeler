// lib/src/features/project/application/project_providers.dart
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';

import '../../../infra/infra_providers.dart';
import 'project_di.dart';
import '../../../infra/repositories/repository_providers.dart';

import '../../../core/models/project/project_model.dart';
import '../../../core/models/label/label_fingerprint.dart';
import '../../../core/models/label/label_model.dart';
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

  /// 검수 표시만 바뀐 경우: 라벨은 다시 읽지 않습니다(확인 수는 [projectProgressProvider]가 다시 셈).
  Future<void> _saveReview(Project project) => _save(project);

  Future<void> _save(Project project) async {
    syncLocal(project);
    await ref.read(projectUseCasesProvider).saveAll(_current);
  }

  /// 검수 표시를 바꿉니다([mark]가 null이면 지움). 프로젝트 정보로 저장·동기화됩니다.
  /// 확인([ReviewStatus.approved])에 지문이 없으면 지금 저장된 라벨로 채웁니다(확인 뒤 바뀌었는지 알 수 있게).
  Future<void> setReviewMark(String projectId, String itemId, ReviewMark? mark) async {
    final p = _current.where((p) => p.id == projectId).firstOrNull;
    if (p == null) return;
    final filled = (await _withFingerprints(projectId, {itemId: mark}))[itemId];
    final now = _current.where((x) => x.id == projectId).firstOrNull ?? p;
    if (now.review[itemId] == filled) return;
    _recordReview(now, {itemId: filled});
    await _saveReview(now.copyWith(review: now.review.set(itemId, filled, by: _reviewer)));
  }

  /// 지문이 빈 확인, 수정 필요 표시에 지금 라벨의 지문을 채웁니다. 라벨은 기기에서 읽습니다(클라우드 읽기 없음).
  Future<Map<String, ReviewMark?>> _withFingerprints(String projectId, Map<String, ReviewMark?> marks) async {
    final need = [
      for (final e in marks.entries)
        if ((e.value?.status == ReviewStatus.approved && e.value!.fingerprint.isEmpty) ||
            (e.value?.status == ReviewStatus.needsFix && e.value!.flaggedFp.isEmpty))
          e.key,
    ];
    if (need.isEmpty) return marks;
    final repo = ref.read(labelRepositoryProvider);
    final labels = <String, LabelModel>{};
    try {
      final p = _current.where((p) => p.id == projectId).firstOrNull;
      if (p == null || need.length > 20) {
        // 여러 항목이면 한 번에 읽습니다.
        labels.addAll(await repo.loadLabelMap(projectId));
      } else {
        // 몇 개면 그 라벨만 읽습니다(큰 프로젝트에서 전체를 읽지 않게).
        final paths = {for (final d in p.dataInfos) d.id: d.filePath ?? ''};
        for (final id in need) {
          labels[id] = await repo.loadLabel(projectId: projectId, dataId: id, dataPath: paths[id] ?? '', mode: p.mode);
        }
      }
    } catch (e) {
      debugPrint('⚠️ 확인 지문용 라벨 읽기 실패: $e');
      return marks;
    }
    ReviewMark fill(ReviewMark m, LabelModel? label) =>
        m.status == ReviewStatus.approved ? ReviewMark.approved(labelFingerprint(label)) : ReviewMark.needsFix(m.note, labelFingerprint(label));
    return {for (final e in marks.entries) e.key: need.contains(e.key) ? fill(e.value!, labels[e.key]) : e.value};
  }

  /// 지문 없이 남은 예전 확인에 지금 라벨의 지문을 채웁니다(한 번만, 바뀐 게 있을 때만 저장).
  /// 지금 라벨을 확인된 내용으로 봅니다. 확인을 바꿀 수 있는 사람이 검수 화면을 열 때 부릅니다.
  Future<int> fillApprovalFingerprints(String projectId) async {
    final p = _current.where((p) => p.id == projectId).firstOrNull;
    if (p == null) return 0;
    final legacy = p.review.approvedWithoutFingerprint.toList();
    if (legacy.isEmpty) return 0;
    final filled = await _withFingerprints(projectId, {for (final id in legacy) id: const ReviewMark.approved()});
    final now = _current.where((x) => x.id == projectId).firstOrNull ?? p;
    var review = now.review;
    var n = 0;
    for (final e in filled.entries) {
      final cur = review[e.key];
      if (cur == null || cur.status != ReviewStatus.approved || cur.fingerprint.isNotEmpty || e.value!.fingerprint.isEmpty) continue;
      // 누가 확인했는지는 그대로 둡니다.
      review = review.set(e.key, e.value, by: review.reviewers[e.key]);
      n++;
    }
    if (n > 0) await _saveReview(now.copyWith(review: review));
    return n;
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
      ref.recordActivity(p.id, typeOf(e.value), itemId: e.key, itemName: name, detail: e.value?.displayNote);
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
  Future<void> setReviewMarks(String projectId, Map<String, ReviewMark?> requested) async {
    if (_current.where((p) => p.id == projectId).firstOrNull == null || requested.isEmpty) return;
    final marks = await _withFingerprints(projectId, requested);
    final p = _current.where((p) => p.id == projectId).firstOrNull;
    if (p == null) return;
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

/// 화면에 보여 줄 진행 요약: 라벨 요약([projectSummaryProvider])에 지금 검수 표시를 반영합니다.
/// 검수 표시만 바뀌면 라벨을 다시 읽지 않고 확인 수만 다시 셉니다.
final projectProgressProvider = Provider.autoDispose.family<AsyncValue<LabelingSummary>, String>((ref, projectId) {
  final summary = ref.watch(projectSummaryProvider(projectId));
  final review = ref.watch(projectListProvider.select((v) => v.value?.where((p) => p.id == projectId).firstOrNull?.review));
  return summary.whenData((s) => review == null ? s : s.withReview(review));
});

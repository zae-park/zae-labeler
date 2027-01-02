// lib/src/features/label/application/labeling_providers.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../infra/infra_providers.dart';
import 'label_di.dart';

import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';

import '../../activity/activity.dart';
import '../../project/project.dart';
import '../../settings/settings.dart';
import '../../cloud/cloud.dart';
import 'labeling_view_model_factory.dart';
import 'view_models/labeling_view_model.dart';

/// 프로젝트별 라벨링 VM.
///
/// - 생성: 모드 레지스트리([createLabelingViewModel])가 결정
/// - 초기화: provider 안에서 `initialize()`까지 끝낸 뒤 노출 (로딩/에러는 AsyncValue로 표현)
/// - 해제: 페이지가 사라져 구독이 없어지면 autoDispose → `vm.dispose()` (단일 소유자)
/// - 실패 시 자동 재시도하지 않고 에러를 그대로 보여줍니다(사용자가 다시 시도).
final labelingViewModelProvider = FutureProvider.autoDispose.family<LabelingViewModel, Project>((ref, project) async {
  final deps = LabelingDeps(
    project: project,
    storageHelper: ref.watch(storageHelperProvider),
    labelUseCases: ref.watch(labelUseCasesProvider),
    files: ref.watch(localFileStoreProvider),
  );
  final vm = createLabelingViewModel(project.mode, deps)
    ..autoAdvance = ref.read(autoAdvanceProvider)
    ..advanceDelay = ref.read(labelAdvanceDelayProvider);
  // 작업 이력·진행 추이 기록
  final activity = ref.read(activityLogProvider);
  ReviewMark? markOf(String itemId) => ref.read(projectListProvider).value?.where((p) => p.id == project.id).firstOrNull?.review[itemId];
  vm.isAiDraft = (itemId) => markOf(itemId)?.status == ReviewStatus.aiSuggested;
  vm.reviewOf = () => ref.read(projectListProvider).value?.where((p) => p.id == project.id).firstOrNull?.review ?? ProjectReview.empty;
  vm.onLabelChanged = (c) {
    activity.record(
      project.id,
      ActivityEvent.create(
        actor: ref.read(activityActorProvider),
        type: c.after == LabelStatus.incomplete ? ActivityType.cleared : ActivityType.labeled,
        itemId: c.itemId,
        itemName: c.itemName,
      ),
    );
    // 사람이 AI 초벌을 고치면 "고침"을 남깁니다(확정은 따로 눌러야 함).
    final mark = markOf(c.itemId);
    if (mark != null && mark.status == ReviewStatus.aiSuggested && !mark.edited) {
      unawaited(ref.read(projectListProvider.notifier).setReviewMark(project.id, c.itemId, mark.asEdited()));
    }
  };
  vm.onProgress = (complete, warning, total) => activity.recordProgress(project.id, complete: complete, warning: warning, total: total);
  // 화면을 나가면(provider 해제) 이 프로젝트의 바뀐 라벨을 클라우드에 올립니다(동기화가 켜져 있을 때만).
  final sync = trySyncNotifier(ref);
  ref.onDispose(() {
    vm.dispose();
    activity.flush();
    // dispose 도중에는 다른 provider를 건드릴 수 없으므로 다음 틱에 요청합니다.
    if (sync != null) scheduleMicrotask(() => sync.syncProject(project.id));
  });
  // 설정을 바꿔도 VM을 다시 만들지 않고 값만 반영합니다.
  ref.listen<bool>(autoAdvanceProvider, (_, enabled) => vm.autoAdvance = enabled);
  await vm.initialize();
  return vm;
}, retry: (_, __) => null);

/// 라벨을 고른 뒤 자동으로 넘기기 전 잠깐 기다리는 시간(고른 것이 눈에 보이게).
final labelAdvanceDelayProvider = Provider<Duration>((ref) => const Duration(milliseconds: 180));

// lib/src/core/logic/item_stage.dart
//
// 항목 하나의 단계(상태 흐름): 빈칸 → AI 초벌 → 라벨 있음 → 제출됨(공동 작업) → 수정 필요 / 승인됨.
// 라벨링 화면, 필름 띠, 항목 목록, 검수 화면, 프로젝트 카드가 모두 이 규칙 하나로 상태를 정합니다.
// 경고(라벨 규칙 문제)와 "승인 뒤 바뀜"은 단계가 아니라 덧붙는 표시입니다.

import '../models/project/project_review.dart';

enum ItemStage { empty, aiDraft, labeled, submitted, needsFix, approved }

/// [labeled]: 라벨이 있는지(미완료가 아님). [mark]: 검수 표시.
/// [changedSinceApproval]: 승인했지만 그 뒤 라벨이 바뀜(승인으로 치지 않음). [submitted]: 지금 내용으로 검수에 냄(공동 작업).
ItemStage itemStageOf({required bool labeled, ReviewMark? mark, bool changedSinceApproval = false, bool submitted = false}) {
  switch (mark?.status) {
    case ReviewStatus.needsFix:
      return ItemStage.needsFix;
    case ReviewStatus.approved when !changedSinceApproval:
      return ItemStage.approved;
    case ReviewStatus.aiSuggested when labeled && !mark!.edited:
      return ItemStage.aiDraft;
    default:
      if (!labeled) return ItemStage.empty;
      return submitted ? ItemStage.submitted : ItemStage.labeled;
  }
}

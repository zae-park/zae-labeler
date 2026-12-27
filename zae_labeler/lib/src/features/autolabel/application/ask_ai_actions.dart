// lib/src/features/autolabel/application/ask_ai_actions.dart
//
// AI 4단계: "AI에게 묻기"가 제안하고, 사용자가 카드의 버튼을 눌러야 실행되는 동작.
// AI는 아무것도 직접 바꾸지 못합니다. propose_action 도구는 제안 카드만 만듭니다.
import 'package:flutter/foundation.dart';

import '../../../core/models/project/project_model.dart';
import '../../review/review.dart';

enum AiActionKind {
  /// 검수 확인(승인) 표시
  approve,

  /// 수정 필요(메모와 함께)
  needsFix,

  /// 검수 표시 지우기
  clearMark,

  /// 라벨링 화면에서 한 항목 열기
  openItem,

  /// AI 자동 라벨링 창 열기(창에서 범위·비용을 다시 확인)
  autoLabel,

  /// 앱에 없는 기능: AI가 정리한 글로 의견 창 열기(사용자가 고쳐서 보냄)
  requestFeature,
}

enum AiActionState { pending, done, dismissed, failed }

@immutable
class AiAction {
  final int id;
  final AiActionKind kind;

  /// 대상 항목 id와 보여 줄 이름(같은 순서)
  final List<String> itemIds;
  final List<String> itemNames;

  /// 수정 필요 메모
  final String note;

  /// AI가 쓴 한 줄 이유
  final String reason;

  /// 받았지만 뺀 항목 수(없는 id, 승인할 라벨이 없는 항목)
  final int skipped;
  final AiActionState state;

  const AiAction({
    required this.id,
    required this.kind,
    this.itemIds = const [],
    this.itemNames = const [],
    this.note = '',
    this.reason = '',
    this.skipped = 0,
    this.state = AiActionState.pending,
  });

  AiAction withState(AiActionState s) =>
      AiAction(id: id, kind: kind, itemIds: itemIds, itemNames: itemNames, note: note, reason: reason, skipped: skipped, state: s);

  /// 실행할 때 쓰는 검수 표시(검수 동작이 아니면 빈 맵)
  Map<String, ReviewMark?> get marks => switch (kind) {
    AiActionKind.approve => {for (final id in itemIds) id: const ReviewMark.approved()},
    AiActionKind.needsFix => {for (final id in itemIds) id: ReviewMark(ReviewStatus.needsFix, note)},
    AiActionKind.clearMark => {for (final id in itemIds) id: null},
    _ => const {},
  };

  bool get isReview => kind == AiActionKind.approve || kind == AiActionKind.needsFix || kind == AiActionKind.clearMark;
}

/// 한 동작에 담을 수 있는 최대 항목 수
const aiActionMaxItems = 200;

/// 한 답에 붙일 수 있는 최대 제안 수
const aiActionMaxPerReply = 3;

class AiActionError implements Exception {
  final String message;
  const AiActionError(this.message);
  @override
  String toString() => message;
}

/// Claude가 준 입력을 검사해 제안을 만듭니다. 틀린 입력은 [AiActionError](Claude에게 되돌려 줌).
/// [stats]는 승인할 수 있는 항목(라벨이 있고 아직 확인 전)을 가리는 데 씁니다.
AiAction parseAiAction(int id, Map<String, dynamic> input, Project project, ProjectStats stats, {bool canAutoLabel = true}) {
  final kindName = '${input['kind'] ?? ''}';
  final kind = switch (kindName) {
    'approve' => AiActionKind.approve,
    'needs_fix' => AiActionKind.needsFix,
    'clear_mark' => AiActionKind.clearMark,
    'open_item' => AiActionKind.openItem,
    'auto_label' => AiActionKind.autoLabel,
    'request_feature' => AiActionKind.requestFeature,
    _ => throw AiActionError('Unknown kind "$kindName". Use approve, needs_fix, clear_mark, open_item, auto_label or request_feature.'),
  };
  final reason = _clip('${input['reason'] ?? ''}'.trim(), 200);
  if (kind == AiActionKind.requestFeature) {
    final text = '${input['note'] ?? ''}'.trim();
    if (text.isEmpty) throw const AiActionError('request_feature needs note: the request written for the developer, in the user\'s language.');
    return AiAction(id: id, kind: kind, note: _clip(text, 1000), reason: reason);
  }
  if (kind == AiActionKind.autoLabel) {
    if (!canAutoLabel) throw const AiActionError('AI auto-labeling does not support this labeling mode.');
    if (stats.incomplete <= 0) throw const AiActionError('There are no unlabeled items to auto-label.');
    return AiAction(id: id, kind: kind, reason: reason);
  }

  final raw = input['item_ids'];
  if (raw is! List || raw.isEmpty) throw const AiActionError('item_ids is required: use ids from list_items.');
  final byId = {for (final i in stats.items) i.id: i};
  final ids = <String>[];
  var skipped = 0;
  for (final v in raw) {
    final item = byId['$v'];
    if (item == null || ids.contains(item.id)) {
      skipped++;
    } else if (kind == AiActionKind.approve && !ProjectStats.awaitsApproval(item)) {
      skipped++; // 라벨이 없거나 이미 표시된 항목은 승인하지 않음
    } else {
      ids.add(item.id);
    }
  }
  if (ids.isEmpty) {
    throw AiActionError(
      kind == AiActionKind.approve
          ? 'None of these items can be approved (unknown ids, no label yet, or already marked).'
          : 'None of these item ids exist in this project. Use ids from list_items.',
    );
  }
  if (kind == AiActionKind.openItem && ids.length > 1) {
    skipped += ids.length - 1;
    ids.removeRange(1, ids.length);
  }
  if (ids.length > aiActionMaxItems) throw const AiActionError('Too many items: propose at most $aiActionMaxItems at a time.');
  final note = _clip('${input['note'] ?? ''}'.trim(), 300);
  if (kind == AiActionKind.needsFix && note.isEmpty) throw const AiActionError('needs_fix needs a short note telling the labeler what to fix.');
  return AiAction(id: id, kind: kind, itemIds: ids, itemNames: [for (final i in ids) byId[i]!.name], note: note, reason: reason, skipped: skipped);
}

String _clip(String s, int n) => s.length <= n ? s : s.substring(0, n);

// lib/src/core/models/project/project_review.dart
//
// 검수 표시. 항목(dataId, 교차 분류는 pairId)마다 "확인", "수정 필요(메모)", "AI 제안(에이전트 이름)"을 남깁니다.
// AI 제안: 연결한 에이전트가 저장한 라벨. 사람이 확인하거나 고치기 전까지의 상태입니다.
// 프로젝트 정보에 함께 저장되어 클라우드 동기화도 프로젝트 정보와 같이 됩니다.
// 프로젝트 문서 크기를 아끼려고 상태별로 묶어 짧게 저장합니다:
//   { "approved": [id, ...], "needs_fix": { id: "메모", ... }, "ai_suggested": { id: "에이전트", ... }, "ai_edited": [id, ...] }
// ai_edited: 사람이 고친 AI 초벌(확인 전이든 후든).
// needs_fix_fp: { id: 지문 } 수정 필요로 돌려보낼 때의 라벨 지문. 지금 라벨과 다르면 "고침(다시 검수 대기)"으로 봅니다.
// ai_score: { id: 0~100 } 기기 안 모델이 낸 초벌의 확신(분류는 가장 높은 점수, 상자는 남긴 상자 중 가장 낮은 점수). 검수에서 확신 낮은 순으로 봅니다.
// ai_history: { id: "에이전트" } AI 초벌이었다가 사람이 확인·수정 필요로 바꾼 항목. AI 초벌 정확도(그대로 확인 / 고친 뒤 확인)에 씁니다.
// 로그인한 사람이 확인·수정 필요를 남기면 누가 했는지도 `"reviewed_by": { id: uid }`로 남깁니다(없으면 키를 쓰지 않음).
// approved_fp: { id: 지문 } 확인할 때의 라벨 내용 지문. 지금 라벨의 지문과 다르면 "확인 뒤에 바뀜"(확인이 아님)으로 봅니다.
//   라벨을 고쳐도 이 문서를 다시 쓰지 않아도 되고, 되돌리면 확인도 그대로 돌아옵니다. 지문이 없는 예전 확인은 그대로 인정합니다.

import '../label/label_fingerprint.dart';
import '../label/label_model.dart';

enum ReviewStatus { approved, needsFix, aiSuggested }

class ReviewMark {
  final ReviewStatus status;

  /// 수정 필요 메모, AI 제안이면 저장한 에이전트 이름, 확인이면 확인할 때의 라벨 지문(없으면 빈 문자열)
  final String note;

  /// AI 제안을 사람이 고쳤는지(확인 전). AI 제안에서만 씁니다.
  final bool edited;

  /// AI 초벌의 확신(0~100). 점수를 내지 않는 AI(Claude 등)나 다른 표시는 null.
  final int? score;

  /// 수정 필요로 표시할 때의 라벨 지문(그 뒤에 고쳤는지 보려고). 수정 필요가 아니거나 예전 표시면 빈 문자열.
  final String flaggedFp;

  const ReviewMark(this.status, [this.note = '', this.edited = false, this.score]) : flaggedFp = '';

  /// 수정 필요 표시. [flaggedFp]를 비워 두면 저장할 때 지금 라벨로 채웁니다.
  const ReviewMark.needsFix([this.note = '', this.flaggedFp = '']) : status = ReviewStatus.needsFix, edited = false, score = null;

  /// [fingerprint]: 확인할 때의 라벨 지문([labelFingerprint]). 비워 두면 저장할 때 채웁니다.
  const ReviewMark.approved([String fingerprint = '']) : this(ReviewStatus.approved, fingerprint);

  /// 확인 표시의 라벨 지문(확인이 아니거나 예전 확인이면 빈 문자열)
  String get fingerprint => status == ReviewStatus.approved ? note : '';

  /// 사람에게 보여 줄 메모(확인 표시의 지문은 메모가 아님)
  String get displayNote => status == ReviewStatus.approved ? '' : note;

  /// 사람이 고친 AI 제안
  ReviewMark asEdited() => ReviewMark(status, note, true, score);

  /// 메모만 바꾼 같은 표시(수정 필요의 지문은 그대로)
  ReviewMark withNote(String note) => status == ReviewStatus.needsFix ? ReviewMark.needsFix(note, flaggedFp) : ReviewMark(status, note, edited, score);

  @override
  bool operator ==(Object other) =>
      other is ReviewMark && other.status == status && other.note == note && other.edited == edited && other.score == score && other.flaggedFp == flaggedFp;

  @override
  int get hashCode => Object.hash(status, note, edited, score, flaggedFp);
}

/// 한 항목의 AI 초벌 기록: 누가 초벌했는지, 사람이 고쳤는지, 아직 확인 전인지.
class AiDraft {
  final String by;
  final bool edited;
  final bool pending;
  const AiDraft(this.by, {this.edited = false, this.pending = false});

  @override
  bool operator ==(Object other) => other is AiDraft && other.by == by && other.edited == edited && other.pending == pending;

  @override
  int get hashCode => Object.hash(by, edited, pending);
}

class ProjectReview {
  final Map<String, ReviewMark> marks;

  /// 항목 → 검수한 사람(uid). 로그인한 사람이 확인·수정 필요를 남긴 항목만.
  final Map<String, String> reviewers;

  /// AI 초벌이었다가 사람이 검수한 항목의 초벌 기록(확인 전 초벌은 [marks]에 있음)
  final Map<String, AiDraft> aiHistory;

  const ProjectReview([this.marks = const {}, this.reviewers = const {}, this.aiHistory = const {}]);

  static const empty = ProjectReview();

  bool get isEmpty => marks.isEmpty && aiHistory.isEmpty;

  ReviewMark? operator [](String id) => marks[id];

  /// 지금 [label]로 이 항목이 확인된 상태인지. 확인한 뒤 라벨이 바뀌었으면 false.
  bool isApproved(String id, LabelModel? label) {
    final m = marks[id];
    if (m == null || m.status != ReviewStatus.approved) return false;
    return m.fingerprint.isEmpty || m.fingerprint == labelFingerprint(label);
  }

  /// 확인했지만 그 뒤에 라벨이 바뀐 항목인지(다시 검수가 필요)
  bool isChangedSinceApproval(String id, LabelModel? label) {
    final m = marks[id];
    return m != null && m.status == ReviewStatus.approved && m.fingerprint.isNotEmpty && m.fingerprint != labelFingerprint(label);
  }

  /// 수정 필요로 돌려보낸 뒤 라벨을 고쳤는지(다시 검수 대기). 표시할 때의 지문이 없으면(예전 표시) 모름 = false.
  bool isFixedSinceFlag(String id, LabelModel? label) {
    final m = marks[id];
    return m != null && m.status == ReviewStatus.needsFix && m.flaggedFp.isNotEmpty && m.flaggedFp != labelFingerprint(label);
  }

  /// 지금 라벨 기준의 검수 표시: 확인 뒤 바뀐 항목은 표시 없음(null)으로 봅니다.
  ReviewMark? effectiveMark(String id, LabelModel? label) => isChangedSinceApproval(id, label) ? null : marks[id];

  /// 지문이 없는 예전 확인 항목
  Iterable<String> get approvedWithoutFingerprint => [
    for (final e in marks.entries)
      if (e.value.status == ReviewStatus.approved && e.value.note.isEmpty) e.key,
  ];

  /// 이 항목의 AI 초벌 기록(확인 전이면 pending). AI가 손대지 않았으면 null.
  AiDraft? aiDraftOf(String id) {
    final m = marks[id];
    if (m != null && m.status == ReviewStatus.aiSuggested) return AiDraft(m.note, edited: m.edited, pending: true);
    return aiHistory[id];
  }

  /// [mark]가 null이면 표시를 지웁니다. [by]는 검수한 사람(uid, AI 제안·로그인 전이면 null).
  /// AI 제안을 다른 표시로 바꾸면 초벌 기록([aiHistory])을 남기고, 새 AI 제안이 오면 기록을 지웁니다.
  ProjectReview set(String id, ReviewMark? mark, {String? by}) {
    final next = Map<String, ReviewMark>.of(marks);
    final who = Map<String, String>.of(reviewers);
    final history = Map<String, AiDraft>.of(aiHistory);
    final prev = marks[id];
    if (mark?.status == ReviewStatus.aiSuggested) {
      history.remove(id);
    } else if (prev != null && prev.status == ReviewStatus.aiSuggested) {
      history[id] = AiDraft(prev.note, edited: prev.edited);
    }
    mark == null ? next.remove(id) : next[id] = mark;
    mark == null || by == null || mark.status == ReviewStatus.aiSuggested ? who.remove(id) : who[id] = by;
    return ProjectReview(Map.unmodifiable(next), Map.unmodifiable(who), Map.unmodifiable(history));
  }

  /// 확인을 마친 AI 초벌(검수 표시가 "확인")만: 그대로 확인 / 고친 뒤 확인
  ({int asIs, int edited}) get aiConfirmed {
    var asIs = 0, edited = 0;
    for (final e in aiHistory.entries) {
      if (marks[e.key]?.status != ReviewStatus.approved) continue;
      e.value.edited ? edited++ : asIs++;
    }
    return (asIs: asIs, edited: edited);
  }

  int count(ReviewStatus s) => marks.values.where((m) => m.status == s).length;

  /// [other]와 검수 기록(표시·검수한 사람·AI 초벌 기록)이 다른 항목들.
  Set<String> changedIds(ProjectReview other) => {
    for (final id in {...marks.keys, ...other.marks.keys, ...reviewers.keys, ...other.reviewers.keys, ...aiHistory.keys, ...other.aiHistory.keys})
      if (marks[id] != other.marks[id] || reviewers[id] != other.reviewers[id] || aiHistory[id] != other.aiHistory[id]) id,
  };

  /// [ids] 항목만 [mine]의 기록으로 바꿉니다(없으면 지움). 동기화에서 원격 검수 위에 이 기기에서 바꾼 항목만 얹을 때 씁니다.
  ProjectReview overlay(ProjectReview mine, Iterable<String> ids) {
    final next = Map<String, ReviewMark>.of(marks);
    final who = Map<String, String>.of(reviewers);
    final history = Map<String, AiDraft>.of(aiHistory);
    void put<V>(Map<String, V> to, Map<String, V> from, String id) {
      final v = from[id];
      v == null ? to.remove(id) : to[id] = v;
    }

    for (final id in ids) {
      put(next, mine.marks, id);
      put(who, mine.reviewers, id);
      put(history, mine.aiHistory, id);
    }
    return next.isEmpty && history.isEmpty ? empty : ProjectReview(Map.unmodifiable(next), Map.unmodifiable(who), Map.unmodifiable(history));
  }

  /// 승인, 수정 필요, 검수한 사람은 [remote]의 것을 쓰고, AI 초벌 표시와 초벌 기록만 이 기록에서 가져옵니다.
  /// 검수 권한이 없는 작업자가 공동 작업 프로젝트를 올릴 때 씁니다(보안 규칙이 그 키를 바꾸지 못하게 함).
  /// [remote]에 승인이나 수정 필요가 있는 항목에는 AI 초벌 표시를 얹지 않습니다.
  ProjectReview keepReviewerMarks(ProjectReview remote) {
    final next = <String, ReviewMark>{
      for (final e in remote.marks.entries)
        if (e.value.status != ReviewStatus.aiSuggested) e.key: e.value,
    };
    for (final e in marks.entries) {
      if (e.value.status == ReviewStatus.aiSuggested && !next.containsKey(e.key)) next[e.key] = e.value;
    }
    final who = <String, String>{
      for (final e in remote.reviewers.entries)
        if (next[e.key] case final m? when m.status != ReviewStatus.aiSuggested) e.key: e.value,
    };
    final history = <String, AiDraft>{
      for (final e in aiHistory.entries)
        if (next[e.key]?.status != ReviewStatus.aiSuggested) e.key: e.value,
    };
    return next.isEmpty && history.isEmpty ? empty : ProjectReview(Map.unmodifiable(next), Map.unmodifiable(who), Map.unmodifiable(history));
  }

  Map<String, dynamic> toJson() {
    final approved = <String>[];
    final fingerprints = <String, String>{};
    final needsFix = <String, String>{};
    final flagged = <String, String>{};
    final ai = <String, String>{};
    final edited = <String>[];
    final scores = <String, int>{};
    for (final e in marks.entries) {
      switch (e.value.status) {
        case ReviewStatus.approved:
          approved.add(e.key);
          if (e.value.note.isNotEmpty) fingerprints[e.key] = e.value.note;
        case ReviewStatus.needsFix:
          needsFix[e.key] = e.value.note;
          if (e.value.flaggedFp.isNotEmpty) flagged[e.key] = e.value.flaggedFp;
        case ReviewStatus.aiSuggested:
          ai[e.key] = e.value.note;
          if (e.value.edited) edited.add(e.key);
          if (e.value.score case final s?) scores[e.key] = s;
      }
    }
    for (final e in aiHistory.entries) {
      if (e.value.edited) edited.add(e.key);
    }
    approved.sort();
    edited.sort();
    return {
      if (approved.isNotEmpty) 'approved': approved,
      if (fingerprints.isNotEmpty) 'approved_fp': {for (final k in fingerprints.keys.toList()..sort()) k: fingerprints[k]},
      if (needsFix.isNotEmpty) 'needs_fix': {for (final k in needsFix.keys.toList()..sort()) k: needsFix[k]},
      if (flagged.isNotEmpty) 'needs_fix_fp': {for (final k in flagged.keys.toList()..sort()) k: flagged[k]},
      if (ai.isNotEmpty) 'ai_suggested': {for (final k in ai.keys.toList()..sort()) k: ai[k]},
      if (edited.isNotEmpty) 'ai_edited': edited,
      if (scores.isNotEmpty) 'ai_score': {for (final k in scores.keys.toList()..sort()) k: scores[k]},
      if (aiHistory.isNotEmpty) 'ai_history': {for (final k in aiHistory.keys.toList()..sort()) k: aiHistory[k]!.by},
      if (reviewers.isNotEmpty) 'reviewed_by': {for (final k in reviewers.keys.toList()..sort()) k: reviewers[k]},
    };
  }

  factory ProjectReview.fromJson(Object? json) {
    if (json is! Map) return empty;
    final marks = <String, ReviewMark>{};
    final approved = json['approved'];
    final fp = json['approved_fp'];
    if (approved is List) {
      for (final id in approved) {
        final f = fp is Map ? fp['$id'] : null;
        marks['$id'] = ReviewMark.approved(f is String ? f : '');
      }
    }
    final fix = json['needs_fix'];
    final fixFp = json['needs_fix_fp'];
    if (fix is Map) {
      for (final e in fix.entries) {
        final f = fixFp is Map ? fixFp['${e.key}'] : null;
        marks['${e.key}'] = ReviewMark.needsFix(e.value is String ? e.value as String : '', f is String ? f : '');
      }
    }
    final ai = json['ai_suggested'];
    final editedRaw = json['ai_edited'];
    final edited = {
      if (editedRaw is List)
        for (final id in editedRaw) '$id',
    };
    final scoreRaw = json['ai_score'];
    if (ai is Map) {
      for (final e in ai.entries) {
        final sc = scoreRaw is Map ? scoreRaw['${e.key}'] : null;
        marks['${e.key}'] = ReviewMark(
          ReviewStatus.aiSuggested,
          e.value is String ? e.value as String : '',
          edited.contains('${e.key}'),
          sc is num ? sc.round().clamp(0, 100) : null,
        );
      }
    }
    final hist = json['ai_history'];
    final aiHistory = <String, AiDraft>{
      if (hist is Map)
        for (final e in hist.entries)
          if (marks['${e.key}']?.status != ReviewStatus.aiSuggested)
            '${e.key}': AiDraft(e.value is String ? e.value as String : '', edited: edited.contains('${e.key}')),
    };
    final by = json['reviewed_by'];
    final reviewers = <String, String>{
      if (by is Map)
        for (final e in by.entries)
          if (e.value is String && marks.containsKey('${e.key}')) '${e.key}': e.value as String,
    };
    return marks.isEmpty && aiHistory.isEmpty ? empty : ProjectReview(Map.unmodifiable(marks), Map.unmodifiable(reviewers), Map.unmodifiable(aiHistory));
  }
}

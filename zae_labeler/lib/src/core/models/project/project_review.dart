// lib/src/core/models/project/project_review.dart
//
// 검수 표시. 항목(dataId, 교차 분류는 pairId)마다 "확인", "수정 필요(메모)", "AI 제안(에이전트 이름)"을 남깁니다.
// AI 제안: 연결한 에이전트가 저장한 라벨. 사람이 확인하거나 고치기 전까지의 상태입니다.
// 프로젝트 정보에 함께 저장되어 클라우드 동기화도 프로젝트 정보와 같이 됩니다.
// 프로젝트 문서 크기를 아끼려고 상태별로 묶어 짧게 저장합니다:
//   { "approved": [id, ...], "needs_fix": { id: "메모", ... }, "ai_suggested": { id: "에이전트", ... }, "ai_edited": [id, ...] }
// ai_edited: AI 초벌을 사람이 고쳤지만 아직 확인하지 않은 항목.
// 로그인한 사람이 확인·수정 필요를 남기면 누가 했는지도 `"reviewed_by": { id: uid }`로 남깁니다(없으면 키를 쓰지 않음).

enum ReviewStatus { approved, needsFix, aiSuggested }

class ReviewMark {
  final ReviewStatus status;

  /// 수정 필요 메모, AI 제안이면 저장한 에이전트 이름(확인 표시에는 없음)
  final String note;

  /// AI 제안을 사람이 고쳤는지(확인 전). AI 제안에서만 씁니다.
  final bool edited;

  const ReviewMark(this.status, [this.note = '', this.edited = false]);

  const ReviewMark.approved() : this(ReviewStatus.approved);

  /// 사람이 고친 AI 제안
  ReviewMark asEdited() => ReviewMark(status, note, true);

  @override
  bool operator ==(Object other) => other is ReviewMark && other.status == status && other.note == note && other.edited == edited;

  @override
  int get hashCode => Object.hash(status, note, edited);
}

class ProjectReview {
  final Map<String, ReviewMark> marks;

  /// 항목 → 검수한 사람(uid). 로그인한 사람이 확인·수정 필요를 남긴 항목만.
  final Map<String, String> reviewers;

  const ProjectReview([this.marks = const {}, this.reviewers = const {}]);

  static const empty = ProjectReview();

  bool get isEmpty => marks.isEmpty;

  ReviewMark? operator [](String id) => marks[id];

  /// [mark]가 null이면 표시를 지웁니다. [by]는 검수한 사람(uid, AI 제안·로그인 전이면 null).
  ProjectReview set(String id, ReviewMark? mark, {String? by}) {
    final next = Map<String, ReviewMark>.of(marks);
    final who = Map<String, String>.of(reviewers);
    mark == null ? next.remove(id) : next[id] = mark;
    mark == null || by == null || mark.status == ReviewStatus.aiSuggested ? who.remove(id) : who[id] = by;
    return ProjectReview(Map.unmodifiable(next), Map.unmodifiable(who));
  }

  int count(ReviewStatus s) => marks.values.where((m) => m.status == s).length;

  Map<String, dynamic> toJson() {
    final approved = <String>[];
    final needsFix = <String, String>{};
    final ai = <String, String>{};
    final edited = <String>[];
    for (final e in marks.entries) {
      switch (e.value.status) {
        case ReviewStatus.approved:
          approved.add(e.key);
        case ReviewStatus.needsFix:
          needsFix[e.key] = e.value.note;
        case ReviewStatus.aiSuggested:
          ai[e.key] = e.value.note;
          if (e.value.edited) edited.add(e.key);
      }
    }
    approved.sort();
    edited.sort();
    return {
      if (approved.isNotEmpty) 'approved': approved,
      if (needsFix.isNotEmpty) 'needs_fix': {for (final k in needsFix.keys.toList()..sort()) k: needsFix[k]},
      if (ai.isNotEmpty) 'ai_suggested': {for (final k in ai.keys.toList()..sort()) k: ai[k]},
      if (edited.isNotEmpty) 'ai_edited': edited,
      if (reviewers.isNotEmpty) 'reviewed_by': {for (final k in reviewers.keys.toList()..sort()) k: reviewers[k]},
    };
  }

  factory ProjectReview.fromJson(Object? json) {
    if (json is! Map) return empty;
    final marks = <String, ReviewMark>{};
    final approved = json['approved'];
    if (approved is List) {
      for (final id in approved) {
        marks['$id'] = const ReviewMark.approved();
      }
    }
    final fix = json['needs_fix'];
    if (fix is Map) {
      for (final e in fix.entries) {
        marks['${e.key}'] = ReviewMark(ReviewStatus.needsFix, e.value is String ? e.value as String : '');
      }
    }
    final ai = json['ai_suggested'];
    final editedRaw = json['ai_edited'];
    final edited = {
      if (editedRaw is List)
        for (final id in editedRaw) '$id',
    };
    if (ai is Map) {
      for (final e in ai.entries) {
        marks['${e.key}'] = ReviewMark(ReviewStatus.aiSuggested, e.value is String ? e.value as String : '', edited.contains('${e.key}'));
      }
    }
    final by = json['reviewed_by'];
    final reviewers = <String, String>{
      if (by is Map)
        for (final e in by.entries)
          if (e.value is String && marks.containsKey('${e.key}')) '${e.key}': e.value as String,
    };
    return marks.isEmpty ? empty : ProjectReview(Map.unmodifiable(marks), Map.unmodifiable(reviewers));
  }
}

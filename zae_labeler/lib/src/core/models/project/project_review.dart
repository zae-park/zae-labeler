// lib/src/core/models/project/project_review.dart
//
// 검수 표시. 항목(dataId, 교차 분류는 pairId)마다 "확인" 또는 "수정 필요(메모)"를 남깁니다.
// 프로젝트 정보에 함께 저장되어 클라우드 동기화도 프로젝트 정보와 같이 됩니다.
// 프로젝트 문서 크기를 아끼려고 상태별로 묶어 짧게 저장합니다:
//   { "approved": [id, ...], "needs_fix": { id: "메모", ... } }

enum ReviewStatus { approved, needsFix }

class ReviewMark {
  final ReviewStatus status;

  /// 수정 필요 메모(확인 표시에는 없음)
  final String note;

  const ReviewMark(this.status, [this.note = '']);

  const ReviewMark.approved() : this(ReviewStatus.approved);

  @override
  bool operator ==(Object other) => other is ReviewMark && other.status == status && other.note == note;

  @override
  int get hashCode => Object.hash(status, note);
}

class ProjectReview {
  final Map<String, ReviewMark> marks;

  const ProjectReview([this.marks = const {}]);

  static const empty = ProjectReview();

  bool get isEmpty => marks.isEmpty;

  ReviewMark? operator [](String id) => marks[id];

  /// [mark]가 null이면 표시를 지웁니다.
  ProjectReview set(String id, ReviewMark? mark) {
    final next = Map<String, ReviewMark>.of(marks);
    mark == null ? next.remove(id) : next[id] = mark;
    return ProjectReview(Map.unmodifiable(next));
  }

  int count(ReviewStatus s) => marks.values.where((m) => m.status == s).length;

  Map<String, dynamic> toJson() {
    final approved = <String>[];
    final needsFix = <String, String>{};
    for (final e in marks.entries) {
      switch (e.value.status) {
        case ReviewStatus.approved:
          approved.add(e.key);
        case ReviewStatus.needsFix:
          needsFix[e.key] = e.value.note;
      }
    }
    approved.sort();
    return {
      if (approved.isNotEmpty) 'approved': approved,
      if (needsFix.isNotEmpty) 'needs_fix': {for (final k in needsFix.keys.toList()..sort()) k: needsFix[k]},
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
    return marks.isEmpty ? empty : ProjectReview(Map.unmodifiable(marks));
  }
}

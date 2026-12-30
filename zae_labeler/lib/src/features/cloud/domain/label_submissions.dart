// lib/src/features/cloud/domain/label_submissions.dart
//
// 공동 작업 제출 기록: 작업자(uid)별로 "검수에 낸 항목 → 낼 때의 라벨 지문". 저장소를 모르는 순수 값입니다.
// 지금 라벨의 지문이 낸 지문과 같을 때만 "제출됨"입니다. 낸 뒤 고치면 다시 내야 합니다.
import '../../../core/models/label/label_fingerprint.dart';
import '../../../core/models/label/label_model.dart';

class ProjectSubmissions {
  /// uid → 항목 id → 낼 때의 라벨 지문
  final Map<String, Map<String, String>> byUser;
  const ProjectSubmissions(this.byUser);

  static const empty = ProjectSubmissions({});

  bool get isEmpty => byUser.values.every((m) => m.isEmpty);

  /// 이 라벨 그대로 낸 사람(여럿이면 아무나 하나). 없으면 null.
  String? submitterOf(String itemId, LabelModel? label) {
    String? fp;
    for (final e in byUser.entries) {
      final s = e.value[itemId];
      if (s == null) continue;
      fp ??= labelFingerprint(label);
      if (s == fp) return e.key;
    }
    return null;
  }

  /// [uid]가 이 라벨 그대로 냈는지
  bool submittedBy(String uid, String itemId, LabelModel? label) {
    final s = byUser[uid]?[itemId];
    return s != null && s == labelFingerprint(label);
  }

  /// [uid]가 냈지만 그 뒤 라벨이 바뀐 항목인지
  bool changedSinceSubmit(String uid, String itemId, LabelModel? label) {
    final s = byUser[uid]?[itemId];
    return s != null && s != labelFingerprint(label);
  }

  /// 지금 라벨 그대로 제출된 항목 id → 낸 사람
  Map<String, String> validOf(Map<String, LabelModel?> labels) => {
    for (final e in labels.entries)
      if (submitterOf(e.key, e.value) case final who?) e.key: who,
  };

  /// 누군가 낸 항목 id 전체
  Set<String> get itemIds => {for (final m in byUser.values) ...m.keys};

  ProjectSubmissions withUser(String uid, Map<String, String?> changes) {
    final mine = {...?byUser[uid]};
    changes.forEach((id, fp) => fp == null ? mine.remove(id) : mine[id] = fp);
    return ProjectSubmissions({...byUser, uid: mine}..removeWhere((_, v) => v.isEmpty));
  }

  Map<String, dynamic> toJson() => byUser;

  factory ProjectSubmissions.fromJson(Object? j) {
    if (j is! Map) return empty;
    return ProjectSubmissions({
      for (final u in j.entries)
        if (u.value is Map)
          '${u.key}': {
            for (final e in (u.value as Map).entries)
              if (e.value is String) '${e.key}': e.value as String,
          },
    });
  }
}

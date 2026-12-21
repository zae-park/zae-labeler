// lib/src/features/review/logic/quality_stats.dart
//
// 공동 작업 품질 지표(순수 함수). 저장된 값만으로 셉니다.
// - 라벨: 항목마다 마지막으로 고친 사람([labelBy], 공동 작업 동기화가 남김)
// - 검수: 확인·수정 필요 표시와, 표시를 남긴 사람(ProjectReview.reviewers)
// - 충돌: 같은 항목을 두 사람이 서로 다르게 라벨링한 기록(이 기기에 남은 것). 두 라벨의 일치도를 함께 봅니다.
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../sync/label_conflict.dart';
import 'label_agreement.dart';

class MemberQuality {
  final String uid;

  /// 마지막으로 고친 라벨 수
  final int labels;

  /// 그 라벨 중 검수에서 확인·수정 필요가 된 수
  final int approved, needsFix;

  /// 이 사람이 남긴 검수 표시 수(확인·수정 필요)
  final int reviewsGiven;

  /// 이 사람이 낀 충돌 수와 그 충돌들의 평균 일치도(0~1)
  final int conflicts;
  final double? meanAgreement;

  const MemberQuality({
    required this.uid,
    this.labels = 0,
    this.approved = 0,
    this.needsFix = 0,
    this.reviewsGiven = 0,
    this.conflicts = 0,
    this.meanAgreement,
  });

  /// 검수받은 라벨 중 확인 비율. 검수받은 라벨이 없으면 null.
  double? get approvalRate => approved + needsFix == 0 ? null : approved / (approved + needsFix);
}

class QualityReport {
  /// 라벨 수 많은 순
  final List<MemberQuality> members;

  /// 모든 충돌의 평균 일치도. 충돌이 없으면 null.
  final double? conflictAgreement;
  final int conflictCount;

  const QualityReport({required this.members, required this.conflictAgreement, required this.conflictCount});

  bool get isEmpty => members.isEmpty;
}

/// [labelBy]: 항목 id → 마지막으로 고친 사람. [conflicts]: 항목 id → 충돌. [me]: 이 기기 사용자(충돌의 "내 쪽").
QualityReport computeQuality({required Project project, required Map<String, String> labelBy, Map<String, LabelConflict> conflicts = const {}, String? me}) {
  final labels = <String, int>{}, approved = <String, int>{}, needsFix = <String, int>{}, reviews = <String, int>{};
  final conflictN = <String, int>{};
  final agreementSum = <String, double>{};
  void inc(Map<String, int> m, String k) => m.update(k, (v) => v + 1, ifAbsent: () => 1);

  for (final e in labelBy.entries) {
    inc(labels, e.value);
    switch (project.review[e.key]?.status) {
      case ReviewStatus.approved:
        inc(approved, e.value);
      case ReviewStatus.needsFix:
        inc(needsFix, e.value);
      case ReviewStatus.aiSuggested || null:
        break;
    }
  }
  for (final e in project.review.reviewers.entries) {
    final s = project.review[e.key]?.status;
    if (s == ReviewStatus.approved || s == ReviewStatus.needsFix) inc(reviews, e.value);
  }

  var total = 0.0;
  var counted = 0;
  for (final c in conflicts.values) {
    final a = _model(project.mode, c.mine), b = _model(project.mode, c.theirs);
    if (a == null || b == null) continue;
    final score = labelAgreement(a, b);
    total += score;
    counted++;
    for (final who in {?me, if (c.by.isNotEmpty) c.by}) {
      inc(conflictN, who);
      agreementSum.update(who, (v) => v + score, ifAbsent: () => score);
    }
  }

  final uids = {...labels.keys, ...reviews.keys, ...conflictN.keys};
  final members = [
    for (final u in uids)
      MemberQuality(
        uid: u,
        labels: labels[u] ?? 0,
        approved: approved[u] ?? 0,
        needsFix: needsFix[u] ?? 0,
        reviewsGiven: reviews[u] ?? 0,
        conflicts: conflictN[u] ?? 0,
        meanAgreement: conflictN[u] == null ? null : agreementSum[u]! / conflictN[u]!,
      ),
  ]..sort((a, b) => b.labels != a.labels ? b.labels.compareTo(a.labels) : a.uid.compareTo(b.uid));
  return QualityReport(members: members, conflictAgreement: counted == 0 ? null : total / counted, conflictCount: counted);
}

/// 동기화 엔트리(data_id, labeled_at, label_data …) → 라벨. 읽을 수 없으면 null.
LabelModel? _model(LabelingMode mode, Map<String, dynamic> entry) {
  try {
    return LabelModelConverter.fromJson(mode, entry);
  } catch (_) {
    return null;
  }
}

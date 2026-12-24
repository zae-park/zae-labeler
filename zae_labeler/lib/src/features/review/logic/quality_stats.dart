// lib/src/features/review/logic/quality_stats.dart
//
// 공동 작업 품질 지표(순수 함수). 저장된 값만으로 셉니다.
// - 라벨: 항목마다 마지막으로 고친 사람([labelBy], 공동 작업 동기화가 남김)
// - 검수: 확인·수정 필요 표시와, 표시를 남긴 사람(ProjectReview.reviewers)
// - 의견 불일치: 같은 항목을 멤버끼리 서로 다르게 라벨링한 기록(공유됨). 후보끼리의 일치도를 함께 봅니다.
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../cloud/collab/label_dispute.dart';
import 'label_agreement.dart';

class MemberQuality {
  final String uid;

  /// 마지막으로 고친 라벨 수
  final int labels;

  /// 그 라벨 중 검수에서 확인·수정 필요가 된 수
  final int approved, needsFix;

  /// 이 사람이 남긴 검수 표시 수(확인·수정 필요)
  final int reviewsGiven;

  /// 이 사람이 낀 의견 불일치 수와 그 불일치들의 평균 일치도(0~1)
  final int conflicts;
  final double? meanAgreement;

  /// 항목 배정에서 맡은 항목 수와 그중 완료된 수(배정하지 않으면 0)
  final int assigned, assignedDone;

  const MemberQuality({
    required this.uid,
    this.labels = 0,
    this.approved = 0,
    this.needsFix = 0,
    this.reviewsGiven = 0,
    this.conflicts = 0,
    this.meanAgreement,
    this.assigned = 0,
    this.assignedDone = 0,
  });

  /// 맡은 항목 중 완료 비율. 맡은 항목이 없으면 null.
  double? get assignedRate => assigned == 0 ? null : assignedDone / assigned;

  /// 검수받은 라벨 중 확인 비율. 검수받은 라벨이 없으면 null.
  double? get approvalRate => approved + needsFix == 0 ? null : approved / (approved + needsFix);
}

class QualityReport {
  /// 라벨 수 많은 순
  final List<MemberQuality> members;

  /// 모든 의견 불일치의 평균 일치도. 없으면 null.
  final double? conflictAgreement;
  final int conflictCount;

  /// 이중 라벨링(블라인드) 표본 수, 두 라벨의 평균 일치도, 분류면 Cohen's kappa(우연 일치를 뺀 일치도)
  final int checkCount;
  final double? checkAgreement;
  final double? kappa;

  const QualityReport({
    required this.members,
    required this.conflictAgreement,
    required this.conflictCount,
    this.checkCount = 0,
    this.checkAgreement,
    this.kappa,
  });

  bool get isEmpty => members.isEmpty;
}

/// [labelBy]: 항목 id → 마지막으로 고친 사람. [disputes]: 항목 id → 의견 불일치(검수 대기·확정 모두).
/// [progress]: 항목 id → 완료 여부(항목 배정 진행을 셀 때). 비어 있으면 배정 진행은 세지 않습니다.
QualityReport computeQuality({
  required Project project,
  required Map<String, String> labelBy,
  Map<String, LabelDispute> disputes = const {},
  Map<String, bool> progress = const {},
}) {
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
  // 이중 라벨링: 서로 보지 않고 단 두 라벨이라 진짜 일치도(IAA)를 셀 수 있음
  var checkSum = 0.0;
  var checks = 0;
  final kappaPairs = <(String, String)>[];
  for (final d in disputes.values.where((d) => d.kind == DisputeKind.check)) {
    final pair = d.ordered.take(2).toList();
    if (pair.length < 2) continue;
    final a = _model(project.mode, pair[0].value), b = _model(project.mode, pair[1].value);
    if (a == null || b == null) continue;
    checkSum += labelAgreement(a, b);
    checks++;
    if (project.mode == LabelingMode.singleClassification) {
      kappaPairs.add((LabelDispute.preview(pair[0].value) ?? '', LabelDispute.preview(pair[1].value) ?? ''));
    }
  }

  for (final d in disputes.values.where((d) => d.kind == DisputeKind.conflict || !d.agreedCheck)) {
    final models = <String, LabelModel>{
      for (final e in d.entries.entries)
        if (_model(project.mode, e.value) case final m?) e.key: m,
    };
    final uids = models.keys.toList();
    if (uids.length < 2) continue;
    // 후보끼리 짝지어 일치도를 내고, 멤버마다 자기가 낀 짝의 평균을 더합니다.
    final mine = <String, List<double>>{};
    var sum = 0.0, pairs = 0;
    for (var i = 0; i < uids.length; i++) {
      for (var j = i + 1; j < uids.length; j++) {
        final s = labelAgreement(models[uids[i]]!, models[uids[j]]!);
        sum += s;
        pairs++;
        (mine[uids[i]] ??= []).add(s);
        (mine[uids[j]] ??= []).add(s);
      }
    }
    total += sum / pairs;
    counted++;
    mine.forEach((who, list) {
      final score = list.reduce((a, b) => a + b) / list.length;
      inc(conflictN, who);
      agreementSum.update(who, (v) => v + score, ifAbsent: () => score);
    });
  }

  final assigned = <String, int>{}, assignedDone = <String, int>{};
  if (project.assignees.isNotEmpty) {
    for (final e in progress.entries) {
      for (final who in project.assigneesOf(e.key)) {
        inc(assigned, who);
        if (e.value) inc(assignedDone, who);
      }
    }
  }

  final uids = {...labels.keys, ...reviews.keys, ...conflictN.keys, ...assigned.keys};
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
        assigned: assigned[u] ?? 0,
        assignedDone: assignedDone[u] ?? 0,
      ),
  ]..sort((a, b) => b.labels != a.labels ? b.labels.compareTo(a.labels) : a.uid.compareTo(b.uid));
  return QualityReport(
    members: members,
    conflictAgreement: counted == 0 ? null : total / counted,
    conflictCount: counted,
    checkCount: checks,
    checkAgreement: checks == 0 ? null : checkSum / checks,
    kappa: kappaPairs.length < 2 ? null : cohenKappa(kappaPairs),
  );
}

/// 동기화 엔트리(data_id, labeled_at, label_data …) → 라벨. 읽을 수 없으면 null.
LabelModel? _model(LabelingMode mode, Map<String, dynamic> entry) {
  try {
    return LabelModelConverter.fromJson(mode, entry);
  } catch (_) {
    return null;
  }
}

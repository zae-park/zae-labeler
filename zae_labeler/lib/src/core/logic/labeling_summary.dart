// lib/src/core/logic/labeling_summary.dart
//
// 프로젝트 라벨링 진행 요약(완료·경고·미완료). 저장소를 모르는 순수 계산입니다.
import '../models/label/label_model.dart' show LabelModel, LabelingMode, LabelStatus;
import '../models/label/label_fingerprint.dart';
import '../models/project/project_model.dart';
import 'cross_pairing.dart';
import 'label_validator.dart';

class LabelingSummary {
  final int total; // 전체 진행 단위 수(교차 분류는 데이터 쌍)
  final int complete; // 완료
  final int warning; // 경고(불완전·의심 등). 완료와 따로 셉니다
  final int incomplete; // 미완료 (= total - complete)
  final double progress; // 진행률(0.0~1.0) = complete / total

  /// 검수에서 확인됐고 그 뒤 라벨이 바뀌지 않은 항목 수(진짜 "끝난" 항목)
  final int approved;

  /// 확인했지만 그 뒤에 라벨이 바뀐 항목 수(다시 검수 필요)
  final int changedSinceApproval;

  /// 읽을 때 확인돼 있던 항목의 지금 라벨 지문. 검수 표시만 바뀌면 라벨을 다시 읽지 않고 [withReview]로 다시 셉니다.
  final Map<String, String> currentFingerprints;

  const LabelingSummary({
    required this.total,
    required this.complete,
    required this.warning,
    required this.incomplete,
    required this.progress,
    this.approved = 0,
    this.changedSinceApproval = 0,
    this.currentFingerprints = const {},
  });

  LabelingSummary.empty()
    : total = 0,
      complete = 0,
      warning = 0,
      incomplete = 0,
      progress = 0.0,
      approved = 0,
      changedSinceApproval = 0,
      currentFingerprints = const {};

  /// 검수 표시만 바뀌었을 때: 라벨은 그대로 두고 확인 수만 다시 셉니다.
  /// 읽은 뒤 새로 확인한 항목은 지문을 모르지만, 라벨이 바뀌면 요약을 다시 읽으므로 확인된 것으로 봅니다.
  LabelingSummary withReview(ProjectReview review) {
    var ok = 0, changed = 0;
    for (final e in review.marks.entries) {
      if (e.value.status != ReviewStatus.approved) continue;
      final fp = e.value.fingerprint;
      final cur = currentFingerprints[e.key];
      if (fp.isEmpty || cur == null || cur == fp) {
        ok++;
      } else {
        changed++;
      }
    }
    if (ok == approved && changed == changedSinceApproval) return this;
    return LabelingSummary(
      total: total,
      complete: complete,
      warning: warning,
      incomplete: incomplete,
      progress: progress,
      approved: ok.clamp(0, total),
      changedSinceApproval: changed,
      currentFingerprints: currentFingerprints,
    );
  }

  /// 프로젝트와 저장된 라벨로 요약을 계산합니다.
  /// 진행 단위: 교차 분류는 데이터 쌍(nC2, dataId = pairId), 나머지는 데이터 1건.
  factory LabelingSummary.of(Project project, Iterable<LabelModel> labels) {
    final labelMap = {for (final m in labels) m.dataId: m};
    final unitIds = project.mode == LabelingMode.crossClassification
        ? [
            for (final p in generateCrossPairs([for (final d in project.dataInfos) d.id])) p.pairId,
          ]
        : [for (final d in project.dataInfos) d.id];
    final total = unitIds.length;
    var complete = 0, warning = 0, approved = 0, changed = 0;
    final review = project.review;
    final fingerprints = <String, String>{};
    for (final id in unitIds) {
      final label = labelMap[id];
      final status = LabelValidator.getStatus(project, label);
      if (status == LabelStatus.complete) complete++;
      if (status == LabelStatus.warning) warning++;
      final mark = review[id];
      if (mark == null || mark.status != ReviewStatus.approved) continue;
      // 지문은 확인된 항목만 계산합니다(큰 프로젝트에서 모든 라벨을 해시하지 않게).
      final cur = labelFingerprint(label);
      fingerprints[id] = cur;
      mark.fingerprint.isEmpty || mark.fingerprint == cur ? approved++ : changed++;
    }
    final incomplete = (total - complete).clamp(0, total);
    return LabelingSummary(
      total: total,
      complete: complete,
      warning: warning,
      incomplete: incomplete,
      progress: total == 0 ? 0.0 : complete / total,
      approved: approved,
      changedSinceApproval: changed,
      currentFingerprints: Map.unmodifiable(fingerprints),
    );
  }

  @override
  String toString() =>
      'LabelingSummary(total=$total, complete=$complete, warning=$warning, incomplete=$incomplete, progress=${(progress * 100).toStringAsFixed(1)}%)';
}

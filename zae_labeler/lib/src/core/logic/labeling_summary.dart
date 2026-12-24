// lib/src/core/logic/labeling_summary.dart
//
// 프로젝트 라벨링 진행 요약(완료·경고·미완료). 저장소를 모르는 순수 계산입니다.
import '../models/label/label_model.dart' show LabelModel, LabelingMode, LabelStatus;
import '../models/project/project_model.dart';
import 'cross_pairing.dart';
import 'label_validator.dart';

class LabelingSummary {
  final int total; // 전체 진행 단위 수(교차 분류는 데이터 쌍)
  final int complete; // 완료
  final int warning; // 경고(불완전·의심 등). 완료와 따로 셉니다
  final int incomplete; // 미완료 (= total - complete)
  final double progress; // 진행률(0.0~1.0) = complete / total

  const LabelingSummary({required this.total, required this.complete, required this.warning, required this.incomplete, required this.progress});

  LabelingSummary.empty() : total = 0, complete = 0, warning = 0, incomplete = 0, progress = 0.0;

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
    var complete = 0, warning = 0;
    for (final id in unitIds) {
      final status = LabelValidator.getStatus(project, labelMap[id]);
      if (status == LabelStatus.complete) complete++;
      if (status == LabelStatus.warning) warning++;
    }
    final incomplete = (total - complete).clamp(0, total);
    return LabelingSummary(total: total, complete: complete, warning: warning, incomplete: incomplete, progress: total == 0 ? 0.0 : complete / total);
  }

  @override
  String toString() =>
      'LabelingSummary(total=$total, complete=$complete, warning=$warning, incomplete=$incomplete, progress=${(progress * 100).toStringAsFixed(1)}%)';
}

// lib/src/core/logic/label_validator.dart
import '../models/label/label_model.dart';
import '../models/project/project_model.dart';
import '../modes/label_mode_spec.dart';

/// ✅ 라벨 유효성 검사기. 종류별 규칙은 [LabelModeSpec]에 있습니다.
class LabelValidator {
  /// ✅ 채워진 라벨이 프로젝트 설정(클래스 등)에 맞는지
  static bool isValid(LabelModel lm, Project project) => lm.spec.isValid(lm, project);

  /// ✅ 라벨 상태 (완료, 주의, 미완료) 반환
  static LabelStatus getStatus(Project project, LabelModel? label) {
    if (label == null || !label.isLabeled) return LabelStatus.incomplete;
    return isValid(label, project) ? LabelStatus.complete : LabelStatus.warning;
  }
}

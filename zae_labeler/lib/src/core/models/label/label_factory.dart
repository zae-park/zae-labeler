// lib/src/core/models/label/label_factory.dart
import '../../modes/label_mode_spec.dart';
import 'base_label_model.dart';
import 'label_types.dart';

/// LabelModelFactory
/// - 새 라벨 인스턴스 생성(프로젝트 모드 기준). 종류별 규칙은 [LabelModeSpec]에 있습니다.
abstract class LabelModelFactory {
  static LabelModel createNew(LabelingMode mode, {required String dataId}) => mode.spec.createEmpty(dataId);

  static Type expectedType(LabelingMode mode) => mode.spec.modelType;
}

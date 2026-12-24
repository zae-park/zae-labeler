// lib/src/features/label/application/labeling_view_model_factory.dart
//
// 라벨링 종류 → 뷰모델(Strategy). 화면은 presentation/labeling_mode_registry.dart가 고릅니다.
// 새 종류를 추가하면 switch가 빠진 곳을 컴파일 오류로 알려 줍니다.
import 'package:zae_labeler/src/core/models/label/label_model.dart' show LabelingMode;
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/storage/interface_storage_helper.dart';

import 'label_use_cases.dart';
import 'view_models/bounding_box_labeling_view_model.dart';
import 'view_models/classification_labeling_view_model.dart';
import 'view_models/keypoint_labeling_view_model.dart';
import 'view_models/labeling_view_model.dart';
import 'view_models/polygon_labeling_view_model.dart';
import 'view_models/segmentation_labeling_view_model.dart';
import 'view_models/text_span_labeling_view_model.dart';
import 'view_models/time_span_labeling_view_model.dart';

/// 라벨링 VM 생성에 필요한 의존성 묶음.
class LabelingDeps {
  final Project project;
  final StorageHelperInterface storageHelper;
  final LabelUseCases labelUseCases;

  /// 데이터 파일 원본이 보관된 기기 내 저장소
  final LocalFileStore? files;

  const LabelingDeps({required this.project, required this.storageHelper, required this.labelUseCases, this.files});
}

/// 종류에 맞는 라벨링 VM을 만듭니다(초기화는 호출한 쪽에서).
LabelingViewModel createLabelingViewModel(LabelingMode mode, LabelingDeps d) => switch (mode) {
  LabelingMode.singleClassification || LabelingMode.multiClassification => ClassificationLabelingViewModel(
    project: d.project,
    storageHelper: d.storageHelper,
    labelUseCases: d.labelUseCases,
    files: d.files,
  ),
  LabelingMode.crossClassification => CrossClassificationLabelingViewModel(
    project: d.project,
    storageHelper: d.storageHelper,
    labelUseCases: d.labelUseCases,
    files: d.files,
  ),
  LabelingMode.singleClassSegmentation || LabelingMode.multiClassSegmentation => SegmentationLabelingViewModel(
    project: d.project,
    storageHelper: d.storageHelper,
    labelUseCases: d.labelUseCases,
    files: d.files,
    gridSize: 128,
  ),
  LabelingMode.boundingBox => BoundingBoxLabelingViewModel(project: d.project, storageHelper: d.storageHelper, labelUseCases: d.labelUseCases, files: d.files),
  LabelingMode.polygon => PolygonLabelingViewModel(project: d.project, storageHelper: d.storageHelper, labelUseCases: d.labelUseCases, files: d.files),
  LabelingMode.keypoint => KeypointLabelingViewModel(project: d.project, storageHelper: d.storageHelper, labelUseCases: d.labelUseCases, files: d.files),
  LabelingMode.textSpan => TextSpanLabelingViewModel(project: d.project, storageHelper: d.storageHelper, labelUseCases: d.labelUseCases, files: d.files),
  LabelingMode.timeSeriesSpan => TimeSpanLabelingViewModel(project: d.project, storageHelper: d.storageHelper, labelUseCases: d.labelUseCases, files: d.files),
};

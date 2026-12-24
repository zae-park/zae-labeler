// lib/src/features/label/presentation/labeling_mode_registry.dart
//
// 라벨링 종류 → 화면(Strategy). 뷰모델은 application/labeling_view_model_factory.dart가 만듭니다.
// 새 종류를 추가하면 switch가 빠진 곳을 컴파일 오류로 알려 줍니다.
import 'package:flutter/widgets.dart';

import 'package:zae_labeler/src/core/models/label/label_model.dart' show LabelingMode;

import 'pages/sub_pages/bounding_box_labeling_page.dart';
import 'pages/sub_pages/classification_labeling_page.dart';
import 'pages/sub_pages/cross_classification_labeling_page.dart';
import 'pages/sub_pages/keypoint_labeling_page.dart';
import 'pages/sub_pages/polygon_labeling_page.dart';
import 'pages/sub_pages/segmentation_labeling_page.dart';
import 'pages/sub_pages/text_span_labeling_page.dart';
import 'pages/sub_pages/time_span_labeling_page.dart';
import '../application/view_models/bounding_box_labeling_view_model.dart';
import '../application/view_models/classification_labeling_view_model.dart';
import '../application/view_models/keypoint_labeling_view_model.dart';
import '../application/view_models/labeling_view_model.dart';
import '../application/view_models/polygon_labeling_view_model.dart';
import '../application/view_models/segmentation_labeling_view_model.dart';
import '../application/view_models/text_span_labeling_view_model.dart';
import '../application/view_models/time_span_labeling_view_model.dart';

/// [vm]은 [createLabelingViewModel]이 같은 [mode]로 만든 인스턴스여야 합니다.
Widget buildLabelingPage(LabelingMode mode, LabelingViewModel vm) => switch (mode) {
  LabelingMode.singleClassification || LabelingMode.multiClassification => ClassificationLabelingPage(viewModel: vm as ClassificationLabelingViewModel),
  LabelingMode.crossClassification => CrossClassificationLabelingPage(viewModel: vm as CrossClassificationLabelingViewModel),
  LabelingMode.singleClassSegmentation || LabelingMode.multiClassSegmentation => SegmentationLabelingPage(viewModel: vm as SegmentationLabelingViewModel),
  LabelingMode.boundingBox => BoundingBoxLabelingPage(viewModel: vm as BoundingBoxLabelingViewModel),
  LabelingMode.polygon => PolygonLabelingPage(viewModel: vm as PolygonLabelingViewModel),
  LabelingMode.keypoint => KeypointLabelingPage(viewModel: vm as KeypointLabelingViewModel),
  LabelingMode.textSpan => TextSpanLabelingPage(viewModel: vm as TextSpanLabelingViewModel),
  LabelingMode.timeSeriesSpan => TimeSpanLabelingPage(viewModel: vm as TimeSpanLabelingViewModel),
};

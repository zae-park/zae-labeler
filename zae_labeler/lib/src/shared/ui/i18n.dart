// 📁 lib/src/shared/ui/i18n.dart
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../core/models/label/label_types.dart';

extension L10nExt on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}

/// 라벨링 모드의 화면 표시 이름.
extension LabelingModeL10n on LabelingMode {
  String label(AppLocalizations l) => switch (this) {
    LabelingMode.singleClassification => l.mode_singleClassification,
    LabelingMode.multiClassification => l.mode_multiClassification,
    LabelingMode.crossClassification => l.mode_crossClassification,
    LabelingMode.singleClassSegmentation => l.mode_singleClassSegmentation,
    LabelingMode.multiClassSegmentation => l.mode_multiClassSegmentation,
    LabelingMode.boundingBox => l.mode_boundingBox,
    LabelingMode.polygon => l.mode_polygon,
    LabelingMode.keypoint => l.mode_keypoint,
    LabelingMode.textSpan => l.mode_textSpan,
    LabelingMode.timeSeriesSpan => l.mode_timeSeriesSpan,
  };

  String description(AppLocalizations l) => switch (this) {
    LabelingMode.singleClassification => l.mode_desc_singleClassification,
    LabelingMode.multiClassification => l.mode_desc_multiClassification,
    LabelingMode.crossClassification => l.mode_desc_crossClassification,
    LabelingMode.singleClassSegmentation => l.mode_desc_singleClassSegmentation,
    LabelingMode.multiClassSegmentation => l.mode_desc_multiClassSegmentation,
    LabelingMode.boundingBox => l.mode_desc_boundingBox,
    LabelingMode.polygon => l.mode_desc_polygon,
    LabelingMode.keypoint => l.mode_desc_keypoint,
    LabelingMode.textSpan => l.mode_desc_textSpan,
    LabelingMode.timeSeriesSpan => l.mode_desc_timeSeriesSpan,
  };
}

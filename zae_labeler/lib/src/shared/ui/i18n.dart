// 📁 lib/src/shared/ui/i18n.dart
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../core/models/label/label_types.dart';

/// "방금 / n분 전 / n시간 전 / n일 전 / 날짜(YYYY-MM-DD)"
String relativeTime(AppLocalizations l, DateTime at, {DateTime? now}) {
  final d = (now ?? DateTime.now()).difference(at);
  if (d.inMinutes < 1) return l.activity_justNow;
  if (d.inHours < 1) return l.activity_minutesAgo(d.inMinutes);
  if (d.inDays < 1) return l.activity_hoursAgo(d.inHours);
  if (d.inDays < 7) return l.activity_daysAgo(d.inDays);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${at.year.toString().padLeft(4, '0')}-${two(at.month)}-${two(at.day)}';
}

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

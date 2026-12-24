// lib/src/features/project/presentation/widgets/mode_icon.dart
//
// 라벨링 모드마다 쓰는 아이콘(프로젝트 카드·모드 고르기에서 함께 씀).
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../../core/models/data/file_type.dart';
import '../../../../core/models/label/label_taxonomy.dart';
import '../../../../core/models/label/label_types.dart';

extension LabelingModeIcon on LabelingMode {
  IconData get icon => switch (this) {
    LabelingMode.singleClassification => Icons.label_outline_rounded,
    LabelingMode.multiClassification => Icons.new_label_outlined,
    LabelingMode.crossClassification => Icons.compare_arrows_rounded,
    LabelingMode.singleClassSegmentation => Icons.brush_outlined,
    LabelingMode.multiClassSegmentation => Icons.palette_outlined,
    LabelingMode.boundingBox => Icons.crop_free_rounded,
    LabelingMode.polygon => Icons.pentagon_outlined,
    LabelingMode.keypoint => Icons.scatter_plot_outlined,
    LabelingMode.textSpan => Icons.text_fields_rounded,
    LabelingMode.timeSeriesSpan => Icons.timeline_rounded,
  };
}

/// 모드 아이콘을 옅은 색 둥근 사각형에 담아 보여 줍니다.
class ModeIconBox extends StatelessWidget {
  final LabelingMode mode;
  final double size;
  const ModeIconBox({super.key, required this.mode, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(size * 0.3)),
      child: Icon(mode.icon, size: size * 0.5, color: scheme.onPrimaryContainer),
    );
  }
}

/// 데이터 형식 아이콘
IconData fileTypeIcon(FileType t) => switch (t) {
  FileType.image => Icons.image_outlined,
  FileType.series => Icons.show_chart_rounded,
  FileType.object => Icons.data_object_rounded,
  FileType.text => Icons.notes_rounded,
  FileType.unsupported => Icons.insert_drive_file_outlined,
};

/// 데이터 형식 이름
String fileTypeName(AppLocalizations l, FileType t) => switch (t) {
  FileType.image => l.fileType_image,
  FileType.series => l.fileType_series,
  FileType.object => l.fileType_object,
  FileType.text => l.fileType_text,
  FileType.unsupported => l.fileType_other,
};

String kindLabel(AppLocalizations l, LabelKind k) => switch (k) {
  LabelKind.item => l.taxo_kind_item,
  LabelKind.pair => l.taxo_kind_pair,
  LabelKind.mask => l.taxo_kind_mask,
  LabelKind.box => l.taxo_kind_box,
  LabelKind.polygon => l.taxo_kind_polygon,
  LabelKind.point => l.taxo_kind_point,
  LabelKind.textSpan => l.taxo_kind_textSpan,
  LabelKind.timeSpan => l.taxo_kind_timeSpan,
};

String kindDesc(AppLocalizations l, LabelKind k) => switch (k) {
  LabelKind.item => l.taxo_kind_item_desc,
  LabelKind.pair => l.taxo_kind_pair_desc,
  LabelKind.mask => l.taxo_kind_mask_desc,
  LabelKind.box => l.taxo_kind_box_desc,
  LabelKind.polygon => l.taxo_kind_polygon_desc,
  LabelKind.point => l.taxo_kind_point_desc,
  LabelKind.textSpan => l.taxo_kind_textSpan_desc,
  LabelKind.timeSpan => l.taxo_kind_timeSpan_desc,
};

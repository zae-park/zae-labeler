// lib/src/features/project/presentation/widgets/mode_icon.dart
//
// 라벨링 모드마다 쓰는 아이콘(프로젝트 카드·모드 고르기에서 함께 씀).
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../../core/models/data/file_type.dart';
import '../../../../core/models/label/label_taxonomy.dart';
import '../../../../core/models/label/label_types.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

extension LabelingModeIcon on LabelingMode {
  IconData get icon => switch (this) {
    LabelingMode.singleClassification => LucideIcons.tag,
    LabelingMode.multiClassification => LucideIcons.tag,
    LabelingMode.crossClassification => LucideIcons.arrowRightLeft,
    LabelingMode.singleClassSegmentation => LucideIcons.brush,
    LabelingMode.multiClassSegmentation => LucideIcons.palette,
    LabelingMode.boundingBox => LucideIcons.scan,
    LabelingMode.polygon => LucideIcons.pentagon,
    LabelingMode.keypoint => LucideIcons.chartScatter,
    LabelingMode.textSpan => LucideIcons.type,
    LabelingMode.timeSeriesSpan => LucideIcons.chartSpline,
  };
}

/// 모드마다 쓰는 강조색(카드 띠·아이콘 상자). 목록에서 종류를 한눈에 구분하려고 씁니다.
extension LabelingModeAccent on LabelingMode {
  Color get accent => switch (this) {
    LabelingMode.singleClassification || LabelingMode.multiClassification || LabelingMode.crossClassification => const Color(0xFF6366F1),
    LabelingMode.singleClassSegmentation || LabelingMode.multiClassSegmentation => const Color(0xFFDB2777),
    LabelingMode.boundingBox => const Color(0xFF0284C7),
    LabelingMode.polygon => const Color(0xFF0D9488),
    LabelingMode.keypoint => const Color(0xFFD97706),
    LabelingMode.textSpan => const Color(0xFF9333EA),
    LabelingMode.timeSeriesSpan => const Color(0xFF059669),
  };

  /// 어두운 테마에서는 조금 밝게
  Color accentFor(Brightness b) => b == Brightness.dark ? Color.lerp(accent, Colors.white, 0.35)! : accent;
}

/// 모드 아이콘을 옅은 색 둥근 사각형에 담아 보여 줍니다.
class ModeIconBox extends StatelessWidget {
  final LabelingMode mode;
  final double size;
  const ModeIconBox({super.key, required this.mode, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final color = mode.accentFor(b);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: b == Brightness.dark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(mode.icon, size: size * 0.5, color: color),
    );
  }
}

/// 데이터 형식 아이콘
IconData fileTypeIcon(FileType t) => switch (t) {
  FileType.image => LucideIcons.image,
  FileType.series => LucideIcons.chartLine,
  FileType.object => LucideIcons.braces,
  FileType.text => LucideIcons.text,
  FileType.unsupported => LucideIcons.file,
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

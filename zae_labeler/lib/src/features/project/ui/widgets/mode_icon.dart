// lib/src/features/project/ui/widgets/mode_icon.dart
//
// 라벨링 모드마다 쓰는 아이콘(프로젝트 카드·모드 고르기에서 함께 씀).
import 'package:material_ui/material_ui.dart';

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

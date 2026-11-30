// lib/src/features/label/ui/widgets/labeling_progress.dart
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/common/i18n.dart';

import '../../view_models/labeling_view_model.dart';

/// "데이터 i / n - 이름" 위치 표시.
class LabelingProgress extends StatelessWidget {
  final LabelingViewModel labelingVM;

  const LabelingProgress({super.key, required this.labelingVM});

  @override
  Widget build(BuildContext context) {
    final vm = labelingVM;
    final position = vm.totalCount == 0 ? '0 / 0' : '${vm.currentIndex + 1} / ${vm.totalCount}';
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(context.l10n.labeling_position(position, vm.currentItemName), style: Theme.of(context).textTheme.titleSmall),
    );
  }
}

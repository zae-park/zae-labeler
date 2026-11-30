// lib/src/features/label/ui/pages/sub_pages/segmentation_labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/common/i18n.dart';

import '../../../view_models/segmentation_labeling_view_model.dart';
import '../../widgets/segmentation_grid.dart';
import 'base_labeling_page.dart';

class SegmentationLabelingPage extends BaseLabelingPage<SegmentationLabelingViewModel> {
  const SegmentationLabelingPage({super.key, required super.viewModel});

  @override
  Widget buildViewer(BuildContext context, SegmentationLabelingViewModel vm) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(child: super.buildViewer(context, vm)),
        Positioned.fill(child: SegmentationGrid(viewModel: vm)),
      ],
    );
  }

  @override
  Widget buildModeSpecificUI(BuildContext context, SegmentationLabelingViewModel vm) {
    final classes = vm.project.classes;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (int i = 0; i < classes.length; i++)
            ChoiceChip(
              avatar: CircleAvatar(backgroundColor: segmentationColorFor(i)),
              label: Text('${i + 1}. ${classes[i]}'),
              selected: !vm.isErasing && vm.selectedClass == classes[i],
              onSelected: (_) => vm.setSelectedClass(classes[i]),
            ),
          FilterChip(
            avatar: const Icon(Icons.auto_fix_normal, size: 18),
            label: Text(context.l10n.segmentation_eraser),
            selected: vm.isErasing,
            onSelected: vm.setErasing,
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.clear),
            label: Text(context.l10n.segmentation_clear),
            onPressed: vm.clearLabels,
            style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
          ),
        ],
      ),
    );
  }

  /// 숫자 키로 클래스 빠르게 선택
  @override
  void handleNumericKeyInput(SegmentationLabelingViewModel vm, int index) {
    if (index >= 0 && index < vm.project.classes.length) {
      vm.setSelectedClass(vm.project.classes[index]);
    }
  }
}

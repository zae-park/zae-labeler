// lib/src/features/label/ui/pages/sub_pages/cross_classification_labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/common/i18n.dart';

import '../../../view_models/classification_labeling_view_model.dart';
import '../../widgets/classification_label_selector.dart';
import '../../widgets/viewers/viewer_builder.dart';
import 'base_labeling_page.dart';

class CrossClassificationLabelingPage extends BaseLabelingPage<CrossClassificationLabelingViewModel> {
  const CrossClassificationLabelingPage({super.key, required super.viewModel});

  @override
  bool get supportsAutoAdvance => true;

  /// 두 화면을 나란히 비교하므로 확대는 끕니다.
  @override
  bool get zoomable => false;

  @override
  Widget buildViewer(BuildContext context, CrossClassificationLabelingViewModel vm) {
    if (vm.currentPair == null) {
      return Center(child: Text(context.l10n.labeling_crossNeedsTwo));
    }
    if (vm.isRenderPending) return const Center(child: CircularProgressIndicator());
    final p = vm.currentPair!;
    return Row(
      children: [
        Expanded(child: _side(context, context.l10n.labeling_source, vm.dataManager.infoFor(p.sourceId).fileName, ViewerBuilder(data: vm.currentSourceData))),
        const VerticalDivider(width: 1),
        Expanded(child: _side(context, context.l10n.labeling_target, vm.dataManager.infoFor(p.targetId).fileName, ViewerBuilder(data: vm.currentTargetData))),
      ],
    );
  }

  Widget _side(BuildContext context, String role, String fileName, Widget viewer) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: theme.colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(6)),
                child: Text(role, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSecondaryContainer)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(fileName, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
              ),
            ],
          ),
        ),
        Expanded(child: viewer),
      ],
    );
  }

  @override
  Widget buildModeSpecificUI(BuildContext context, CrossClassificationLabelingViewModel vm, {required bool wide}) {
    return ClassificationLabelSelector(classes: vm.project.classes, isSelected: vm.isLabelSelected, onToggle: vm.toggleLabel, vertical: wide);
  }

  @override
  void handleNumericKeyInput(CrossClassificationLabelingViewModel vm, int index) {
    if (index >= 0 && index < vm.project.classes.length) {
      vm.setRelation(vm.project.classes[index]);
    }
  }
}

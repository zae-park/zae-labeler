// lib/src/features/label/presentation/pages/sub_pages/cross_classification_labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';

import '../../../application/view_models/classification_labeling_view_model.dart';
import '../../widgets/classification_label_selector.dart';
import '../../widgets/viewers/viewer_builder.dart';
import '../../widgets/zoom_pan_canvas.dart';
import 'base_labeling_page.dart';

class CrossClassificationLabelingPage extends BaseLabelingPage<CrossClassificationLabelingViewModel> {
  const CrossClassificationLabelingPage({super.key, required super.viewModel});

  @override
  bool get supportsAutoAdvance => true;

  /// 두 화면을 나란히 비교하므로 공통 확대 틀 대신 화면마다 따로 확대합니다.
  @override
  bool get zoomable => false;

  /// 화면별로 좌우 밀기로 넘기므로 넘김 전환은 씁니다.
  @override
  bool get animatesNavigation => true;

  @override
  Widget buildViewer(BuildContext context, CrossClassificationLabelingViewModel vm) {
    if (vm.currentPair == null) {
      return Center(child: Text(context.l10n.labeling_crossNeedsTwo));
    }
    if (vm.isRenderPending) return const Center(child: CircularProgressIndicator());
    final p = vm.currentPair!;
    Widget viewer(UnifiedData data, String side) {
      final v = ViewerBuilder(data: data);
      if (data.fileType != FileType.image) return v;
      // 이미지: 휠·두 손가락 확대, 확대 중 끌기 이동, 터치로 좌우 밀기 = 이전/다음 쌍
      return ZoomPanCanvas(
        key: ValueKey('cross-zoom-$side-${vm.currentIndex}'),
        maxScale: 8,
        dragToPan: true,
        onSwipe: (d) => d > 0 ? vm.moveNext() : vm.movePrevious(),
        child: SizedBox.expand(child: v),
      );
    }

    final source = _side(context, context.l10n.labeling_source, vm.dataManager.infoFor(p.sourceId).fileName, viewer(vm.currentSourceData, 'source'));
    final target = _side(context, context.l10n.labeling_target, vm.dataManager.infoFor(p.targetId).fileName, viewer(vm.currentTargetData, 'target'));
    return LayoutBuilder(
      // 휴대폰처럼 좁으면 위아래로, 넓으면 나란히
      builder: (context, c) => c.maxWidth < kLabelingCompactLayout && c.maxHeight > c.maxWidth * 0.8
          ? Column(
              children: [
                Expanded(child: source),
                const Divider(height: 1),
                Expanded(child: target),
              ],
            )
          : Row(
              children: [
                Expanded(child: source),
                const VerticalDivider(width: 1),
                Expanded(child: target),
              ],
            ),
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

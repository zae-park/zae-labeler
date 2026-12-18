// lib/src/features/label/ui/pages/sub_pages/bounding_box_labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:zae_labeler/common/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../view_models/bounding_box_labeling_view_model.dart';
import '../../widgets/bounding_box_canvas.dart';
import '../../widgets/segmentation_grid.dart' show segmentationColorFor;
import '../../widgets/shortcut_help_dialog.dart';
import '../../widgets/viewers/image_aligned_overlay.dart';
import 'base_labeling_page.dart';
import '../../widgets/zoom_pan_canvas.dart';

class BoundingBoxLabelingPage extends BaseLabelingPage<BoundingBoxLabelingViewModel> {
  const BoundingBoxLabelingPage({super.key, required super.viewModel});

  /// 끌기가 그리기이므로 확대/이동은 끕니다.
  @override
  bool get zoomable => false;

  @override
  Widget buildViewer(BuildContext context, BoundingBoxLabelingViewModel vm) {
    if (vm.isRenderPending) return const Center(child: CircularProgressIndicator());
    final image = imageProviderFor(vm.currentRenderable(), vm.currentData);
    if (image == null) return super.buildViewer(context, vm);
    // 휠·두 손가락으로 확대/이동(한 손가락·왼쪽 드래그는 그리기)
    return ZoomPanCanvas(
      key: ValueKey('bbox-zoom-${vm.currentIndex}'),
      child: ImageAlignedOverlay(
        key: ValueKey('bbox-${vm.currentIndex}'),
        image: image,
        overlay: BoundingBoxCanvas(viewModel: vm),
      ),
    );
  }

  @override
  Widget buildModeSpecificUI(BuildContext context, BoundingBoxLabelingViewModel vm, {required bool wide}) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final classes = vm.project.classes;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    final classChips = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < classes.length; i++)
          ChoiceChip(
            avatar: CircleAvatar(backgroundColor: segmentationColorFor(i)),
            label: Text(i < 9 ? '${i + 1}. ${classes[i]}' : classes[i]),
            selected: vm.selectedClass == classes[i],
            onSelected: (_) => vm.setSelectedClass(classes[i]),
          ),
      ],
    );

    final boxes = vm.boxes;
    final list = boxes.isEmpty
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(l.bbox_noBoxes, style: muted),
          )
        : Column(
            children: [
              for (var i = 0; i < boxes.length; i++)
                ListTile(
                  key: ValueKey('box-$i'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  selected: vm.selectedBox == i,
                  leading: CircleAvatar(
                    radius: 8,
                    backgroundColor: vm.classIndexOf(boxes[i].classLabel) < 0 ? Colors.grey : segmentationColorFor(vm.classIndexOf(boxes[i].classLabel)),
                  ),
                  title: Text(boxes[i].classLabel),
                  subtitle: Text('${(boxes[i].w * 100).round()}% × ${(boxes[i].h * 100).round()}%'),
                  onTap: () => vm.selectBox(i),
                  trailing: IconButton(
                    tooltip: l.projectTile_delete,
                    icon: Icon(Icons.close, color: theme.colorScheme.error),
                    onPressed: () => vm.deleteBox(i),
                  ),
                ),
            ],
          );

    final tools = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        IconButton(tooltip: l.segmentation_undo, icon: const Icon(Icons.undo), onPressed: vm.canUndo ? vm.undo : null),
        IconButton(tooltip: l.segmentation_redo, icon: const Icon(Icons.redo), onPressed: vm.canRedo ? vm.redo : null),
        OutlinedButton.icon(
          icon: const Icon(Icons.delete_sweep_outlined),
          label: Text(l.bbox_clear),
          onPressed: boxes.isEmpty ? null : () => _confirmClear(context, vm),
          style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: wide ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        classChips,
        const SizedBox(height: 8),
        Text(l.bbox_hint, style: muted, textAlign: wide ? TextAlign.start : TextAlign.center),
        if (wide) ...[const SizedBox(height: 16), Text('${l.bbox_boxes} (${boxes.length})', style: theme.textTheme.titleSmall), list],
        const SizedBox(height: 8),
        tools,
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context, BoundingBoxLabelingViewModel vm) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(l.bbox_clearConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.common_cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.bbox_clear),
          ),
        ],
      ),
    );
    if (ok == true) await vm.clearBoxes();
  }

  @override
  void handleNumericKeyInput(BoundingBoxLabelingViewModel vm, int index) {
    if (index >= 0 && index < vm.project.classes.length) vm.setSelectedClass(vm.project.classes[index]);
  }

  /// Delete/Backspace: 선택한 상자 지우기, Esc: 선택 해제, Ctrl(⌘)+Z / Ctrl+Shift+Z / Ctrl+Y: 실행 취소·다시 실행
  @override
  bool handleExtraKey(BuildContext context, KeyDownEvent event, BoundingBoxLabelingViewModel vm) {
    final key = event.logicalKey;
    final kb = HardwareKeyboard.instance;
    final mod = kb.isControlPressed || kb.isMetaPressed;
    if (mod && key == LogicalKeyboardKey.keyZ) {
      kb.isShiftPressed ? vm.redo() : vm.undo();
      return true;
    }
    if (mod && key == LogicalKeyboardKey.keyY) {
      vm.redo();
      return true;
    }
    if (vm.selectedBox != null && (key == LogicalKeyboardKey.delete || key == LogicalKeyboardKey.backspace)) {
      vm.deleteSelected();
      return true;
    }
    if (key == LogicalKeyboardKey.escape && vm.selectedBox != null) {
      vm.selectBox(null);
      return true;
    }
    return false;
  }

  @override
  List<ShortcutEntry> extraShortcuts(AppLocalizations loc) => [
    (['Del'], loc.shortcut_deleteBox),
    (['Esc'], loc.shortcut_deselect),
    (['Ctrl+Z', 'Ctrl+Y'], loc.shortcut_undoRedo),
  ];
}

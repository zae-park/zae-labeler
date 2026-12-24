// lib/src/features/label/presentation/pages/sub_pages/bounding_box_labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../application/view_models/bounding_box_labeling_view_model.dart';
import '../../widgets/mark_tag_strip.dart';
import '../../widgets/panel_kit.dart';
import '../../widgets/bounding_box_canvas.dart';
import '../../widgets/quick_menu.dart';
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
    void menu(Offset g) => _showQuickMenu(context, vm, g);
    return ZoomPanCanvas(
      key: ValueKey('bbox-zoom-${vm.currentIndex}'),
      onMiddleClick: menu,
      child: ImageAlignedOverlay(
        key: ValueKey('bbox-${vm.currentIndex}'),
        image: image,
        overlay: BoundingBoxCanvas(viewModel: vm, onQuickMenu: menu),
      ),
    );
  }

  /// 오른쪽 클릭·휠 클릭·길게 누르기: 클래스(선택한 상자면 그 상자의 클래스) · 선택 해제 · 지우기 · 실행 취소
  void _showQuickMenu(BuildContext context, BoundingBoxLabelingViewModel vm, Offset globalPosition) {
    final l = context.l10n;
    final classes = vm.project.classes;
    final sel = vm.selectedBox;
    final current = sel != null ? vm.boxes[sel].classLabel : vm.selectedClass;
    showLabelQuickMenu(
      context,
      globalPosition,
      title: sel != null ? '${l.bbox_boxes} ${sel + 1} · ${vm.boxes[sel].classLabel}' : null,
      chips: [
        for (var i = 0; i < classes.length; i++)
          (label: classes[i], color: segmentationColorFor(i), selected: current == classes[i], done: false, onTap: () => vm.setSelectedClass(classes[i])),
      ],
      actions: [
        if (sel != null) quickAction('deselect', Icons.deselect_rounded, l.shortcut_deselect, () => vm.selectBox(null)),
        if (sel != null) quickAction('delete', Icons.delete_outline, l.shortcut_deleteBox, vm.deleteSelected, destructive: true),
        quickAction('undo', Icons.undo_rounded, l.segmentation_undo, vm.canUndo ? vm.undo : null),
        quickAction('redo', Icons.redo_rounded, l.segmentation_redo, vm.canRedo ? vm.redo : null),
      ],
    );
  }

  @override
  Widget buildModeSpecificUI(BuildContext context, BoundingBoxLabelingViewModel vm, {required bool wide}) {
    final l = context.l10n;
    final classes = vm.project.classes;
    final boxes = vm.boxes;
    final picker = ClassPickList(
      classes: classes,
      wide: wide,
      isSelected: (i) => vm.selectedClass == classes[i],
      onSelect: (i) => vm.setSelectedClass(classes[i]),
    );
    final toolbar = PanelToolbar(
      tools: [
        if (!wide)
          ObjectListButton(
            label: l.bbox_boxes,
            count: boxes.length,
            onPressed: () => showObjectListSheet(context, listenable: vm, title: l.bbox_boxes, build: (c) => _boxList(c, vm)),
          ),
        IconButton(tooltip: l.segmentation_undo, icon: const Icon(Icons.undo_rounded), onPressed: vm.canUndo ? vm.undo : null),
        IconButton(tooltip: l.segmentation_redo, icon: const Icon(Icons.redo_rounded), onPressed: vm.canRedo ? vm.redo : null),
      ],
      trailing: DangerTextButton(icon: Icons.delete_sweep_outlined, label: l.bbox_clear, onPressed: boxes.isEmpty ? null : () => _confirmClear(context, vm)),
    );
    final hint = PanelHint([l.bbox_hint, canvasInputHint(context)], center: !wide);

    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          picker,
          MarkTagStrip(vm: vm, wide: wide),
          const SizedBox(height: 8),
          toolbar,
          const SizedBox(height: 6),
          hint,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        picker,
        MarkTagStrip(vm: vm, wide: wide),
        const SizedBox(height: 10),
        toolbar,
        PanelSectionTitle(l.bbox_boxes, count: boxes.length),
        _boxList(context, vm),
        const SizedBox(height: 16),
        hint,
      ],
    );
  }

  Widget _boxList(BuildContext context, BoundingBoxLabelingViewModel vm) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final boxes = vm.boxes;
    if (boxes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(l.bbox_noBoxes, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      );
    }
    return PanelCard(
      child: Column(
        children: [
          for (var i = 0; i < boxes.length; i++)
            ObjectRow(
              key: ValueKey('box-$i'),
              color: vm.classIndexOf(boxes[i].classLabel) < 0 ? Colors.grey : segmentationColorFor(vm.classIndexOf(boxes[i].classLabel)),
              title: '${i + 1}. ${boxes[i].classLabel}',
              subtitle: '${(boxes[i].w * 100).round()}% × ${(boxes[i].h * 100).round()}%',
              selected: vm.selectedBox == i,
              onTap: () => vm.selectBox(i),
              onDelete: () => vm.deleteBox(i),
              deleteTooltip: l.projectTile_delete,
            ),
        ],
      ),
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

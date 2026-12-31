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

import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';

class BoundingBoxLabelingPage extends BaseLabelingPage<BoundingBoxLabelingViewModel> {
  /// 그리기 좌표가 원본 크기 기준이라 그림을 줄이지 않습니다.
  @override
  ImageProvider? viewerProviderFor(Object source) => rawImageProvider(source);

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
        overlay: BoundingBoxCanvas(viewModel: vm, onQuickMenu: menu, onClassTag: (i, g) => _showClassMenu(context, vm, i, g)),
      ),
    );
  }

  /// 오른쪽 클릭·휠 클릭·길게 누르기: 클래스(선택한 상자면 그 상자의 클래스) · 확대 · 복제 · 선택 해제 · 지우기 · 실행 취소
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
        if (sel != null) quickAction('zoom-box', Icons.center_focus_strong_rounded, l.bbox_zoomToBox, () => vm.requestFocus(sel)),
        if (sel != null) quickAction('duplicate', Icons.copy_all_rounded, l.bbox_duplicate, vm.duplicateSelected),
        if (sel != null) quickAction('deselect', Icons.deselect_rounded, l.shortcut_deselect, () => vm.selectBox(null)),
        if (sel != null) quickAction('delete', Icons.delete_outline, l.shortcut_deleteBox, vm.deleteSelected, destructive: true),
        quickAction('undo', Icons.undo_rounded, l.segmentation_undo, vm.canUndo ? vm.undo : null),
        quickAction('redo', Icons.redo_rounded, l.segmentation_redo, vm.canRedo ? vm.redo : null),
      ],
    );
  }

  /// 방금 그린 상자의 꼬리표를 눌렀을 때: 그 상자의 클래스만 고르는 작은 메뉴.
  void _showClassMenu(BuildContext context, BoundingBoxLabelingViewModel vm, int index, Offset globalPosition) {
    if (index >= vm.boxes.length) return;
    final classes = vm.project.classes;
    final current = vm.boxes[index].classLabel;
    showLabelQuickMenu(
      context,
      globalPosition,
      chips: [
        for (var i = 0; i < classes.length; i++)
          (label: classes[i], color: segmentationColorFor(i), selected: current == classes[i], done: false, onTap: () => vm.setBoxClass(index, classes[i])),
      ],
      actions: [quickAction('delete', Icons.delete_outline, context.l10n.shortcut_deleteBox, () => vm.deleteBox(index), destructive: true)],
    );
  }

  /// 다음(또는 이전) 상자를 골라 확대. 끝을 지나면 맞춤으로 돌아가며 알립니다.
  void _stepBox(BuildContext context, BoundingBoxLabelingViewModel vm, {bool backwards = false}) {
    if (vm.selectNextBox(backwards: backwards)) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.bbox_reviewDone), duration: const Duration(seconds: 2)));
  }

  @override
  Widget buildModeSpecificUI(BuildContext context, BoundingBoxLabelingViewModel vm, {required bool wide}) {
    final l = context.l10n;
    final classes = vm.project.classes;
    final boxes = vm.boxes;
    final sel = vm.selectedBox;
    // 칩 줄은 늘 무엇을 바꾸는지 밝힙니다: 선택이 없으면 "다음에 그릴 상자", 있으면 "선택한 상자".
    final current = sel != null ? boxes[sel].classLabel : vm.selectedClass;
    final picker = ClassPickList(
      key: ValueKey(sel == null ? 'class-pick-new' : 'class-pick-box'),
      classes: classes,
      wide: wide,
      caption: sel == null ? l.bbox_classForNew : '${l.bbox_classForSelected} ${sel + 1}',
      isSelected: (i) => current == classes[i],
      onSelect: (i) => vm.setSelectedClass(classes[i]),
    );
    final next = IconButton(
      key: const Key('bbox-next'),
      tooltip: l.bbox_nextBox,
      icon: const Icon(Icons.skip_next_rounded),
      onPressed: boxes.isEmpty ? null : () => _stepBox(context, vm),
    );
    final list = ObjectListButton(
      label: l.bbox_boxes,
      count: boxes.length,
      onPressed: () => showObjectListSheet(context, listenable: vm, title: l.bbox_boxes, build: (c) => _boxList(c, vm)),
    );
    // 도구 막대도 상황에 맞게: 선택했으면 그 상자 도구, 아니면 실행 취소·전체 지우기.
    final toolbar = sel != null
        ? PanelToolbar(
            key: const Key('bbox-toolbar-selected'),
            tools: [
              if (!wide) list,
              next,
              IconButton(
                key: const Key('bbox-duplicate'),
                tooltip: l.bbox_duplicate,
                icon: const Icon(Icons.copy_all_rounded),
                onPressed: vm.duplicateSelected,
              ),
              IconButton(
                key: const Key('bbox-delete'),
                tooltip: l.shortcut_deleteBox,
                icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
                onPressed: vm.deleteSelected,
              ),
            ],
            trailing: IconButton(
              key: const Key('bbox-deselect'),
              tooltip: l.shortcut_deselect,
              icon: const Icon(Icons.close_rounded),
              onPressed: () => vm.selectBox(null),
            ),
          )
        : PanelToolbar(
            tools: [
              if (!wide) list,
              IconButton(tooltip: l.segmentation_undo, icon: const Icon(Icons.undo_rounded), onPressed: vm.canUndo ? vm.undo : null),
              IconButton(tooltip: l.segmentation_redo, icon: const Icon(Icons.redo_rounded), onPressed: vm.canRedo ? vm.redo : null),
              next,
            ],
            trailing: IconButton(
              key: const Key('bbox-clear'),
              tooltip: l.bbox_clear,
              icon: Icon(Icons.delete_sweep_outlined, color: boxes.isEmpty ? null : Theme.of(context).colorScheme.error),
              onPressed: boxes.isEmpty ? null : () => _confirmClear(context, vm),
            ),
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
              onTap: () {
                vm.selectBox(i);
                vm.requestFocus(i);
              },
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
      builder: (c) => AppDialog(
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
    // Tab / Shift+Tab: 상자를 하나씩 확대해 보기
    if (key == LogicalKeyboardKey.tab && !mod) {
      _stepBox(context, vm, backwards: kb.isShiftPressed);
      return true;
    }
    // Alt(⌥)+방향키: 선택한 상자를 조금씩(Shift를 더하면 크게) 옮기기
    if (kb.isAltPressed && vm.selectedBox != null) {
      final step = kb.isShiftPressed ? 0.01 : 0.001;
      final (dx, dy) = switch (key) {
        LogicalKeyboardKey.arrowLeft => (-step, 0.0),
        LogicalKeyboardKey.arrowRight => (step, 0.0),
        LogicalKeyboardKey.arrowUp => (0.0, -step),
        LogicalKeyboardKey.arrowDown => (0.0, step),
        _ => (0.0, 0.0),
      };
      if (dx != 0 || dy != 0) {
        vm.nudgeSelected(dx, dy);
        return true;
      }
    }
    return false;
  }

  @override
  List<ShortcutEntry> extraShortcuts(AppLocalizations loc) => [
    (['Tab', 'Shift+Tab'], loc.shortcut_cycleBoxes),
    (['Alt+←↑→↓'], loc.shortcut_nudgeBox),
    (['Del'], loc.shortcut_deleteBox),
    (['Esc'], loc.shortcut_deselect),
    (['Ctrl+Z', 'Ctrl+Y'], loc.shortcut_undoRedo),
  ];
}

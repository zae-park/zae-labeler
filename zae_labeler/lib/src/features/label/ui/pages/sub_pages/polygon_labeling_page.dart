// lib/src/features/label/ui/pages/sub_pages/polygon_labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:zae_labeler/common/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../view_models/polygon_labeling_view_model.dart';
import '../../widgets/mark_tag_strip.dart';
import '../../widgets/polygon_canvas.dart';
import '../../widgets/quick_menu.dart';
import '../../widgets/segmentation_grid.dart' show segmentationColorFor;
import '../../widgets/shortcut_help_dialog.dart';
import '../../widgets/viewers/image_aligned_overlay.dart';
import 'base_labeling_page.dart';
import '../../widgets/zoom_pan_canvas.dart';

class PolygonLabelingPage extends BaseLabelingPage<PolygonLabelingViewModel> {
  const PolygonLabelingPage({super.key, required super.viewModel});

  /// 누르기·끌기가 그리기/편집이므로 확대/이동은 끕니다.
  @override
  bool get zoomable => false;

  @override
  Widget buildViewer(BuildContext context, PolygonLabelingViewModel vm) {
    if (vm.isRenderPending) return const Center(child: CircularProgressIndicator());
    final image = imageProviderFor(vm.currentRenderable(), vm.currentData);
    if (image == null) return super.buildViewer(context, vm);
    // 휠·두 손가락으로 확대/이동(한 손가락·왼쪽 드래그는 그리기)
    void menu(Offset g) => _showQuickMenu(context, vm, g);
    return ZoomPanCanvas(
      key: ValueKey('polygon-zoom-${vm.currentIndex}'),
      onMiddleClick: menu,
      child: ImageAlignedOverlay(
        key: ValueKey('polygon-${vm.currentIndex}'),
        image: image,
        overlay: PolygonCanvas(viewModel: vm, onQuickMenu: menu),
      ),
    );
  }

  /// 오른쪽 클릭·휠 클릭·길게 누르기.
  /// 그리는 중: 도형 닫기 · 마지막 점 지우기 · 취소. 아니면 클래스(선택한 도형이면 그 도형의 클래스) · 선택 해제 · 지우기.
  void _showQuickMenu(BuildContext context, PolygonLabelingViewModel vm, Offset globalPosition) {
    final l = context.l10n;
    final classes = vm.project.classes;
    final sel = vm.isDrawing ? null : vm.selectedPolygon;
    final current = sel != null ? vm.polygons[sel].classLabel : vm.selectedClass;
    showLabelQuickMenu(
      context,
      globalPosition,
      title: vm.isDrawing
          ? l.polygon_points(vm.draft.length)
          : sel != null
          ? '${l.polygon_polygons} ${sel + 1} · ${vm.polygons[sel].classLabel}'
          : null,
      chips: [
        for (var i = 0; i < classes.length; i++)
          (label: classes[i], color: segmentationColorFor(i), selected: current == classes[i], done: false, onTap: () => vm.setSelectedClass(classes[i])),
      ],
      actions: [
        if (vm.isDrawing) ...[
          quickAction('finish', Icons.check_rounded, l.polygon_finish, vm.canFinishDraft ? vm.finishDraft : null),
          quickAction('remove-last', Icons.backspace_outlined, l.canvas_removeLastPoint, vm.removeLastDraftPoint),
          quickAction('cancel', Icons.close_rounded, l.polygon_cancel, vm.cancelDraft, destructive: true),
        ] else ...[
          if (sel != null) quickAction('deselect', Icons.deselect_rounded, l.shortcut_deselect, () => vm.selectPolygon(null)),
          if (sel != null) quickAction('delete', Icons.delete_outline, l.shortcut_deletePolygon, vm.deleteSelected, destructive: true),
          quickAction('undo', Icons.undo_rounded, l.segmentation_undo, vm.canUndo ? vm.undo : null),
          quickAction('redo', Icons.redo_rounded, l.segmentation_redo, vm.canRedo ? vm.redo : null),
        ],
      ],
    );
  }

  @override
  Widget buildModeSpecificUI(BuildContext context, PolygonLabelingViewModel vm, {required bool wide}) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final classes = vm.project.classes;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    final compact = MediaQuery.sizeOf(context).width < kLabelingCompactLayout;
    final classChips = ChipStrip(
      wrap: !compact,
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

    final drawing = vm.isDrawing
        ? Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(l.polygon_points(vm.draft.length), style: muted),
              FilledButton.tonal(key: const Key('polygon-finish'), onPressed: vm.canFinishDraft ? vm.finishDraft : null, child: Text(l.polygon_finish)),
              IconButton(
                key: const Key('polygon-remove-last'),
                tooltip: l.canvas_removeLastPoint,
                icon: const Icon(Icons.backspace_outlined),
                onPressed: vm.removeLastDraftPoint,
              ),
              TextButton(onPressed: vm.cancelDraft, child: Text(l.polygon_cancel)),
            ],
          )
        : null;

    final polygons = vm.polygons;
    final tools = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.center,
      spacing: 4,
      children: [
        if (!wide)
          ObjectListButton(
            label: l.polygon_polygons,
            count: polygons.length,
            onPressed: () => showObjectListSheet(context, listenable: vm, title: l.polygon_polygons, build: (c) => _polygonList(c, vm)),
          ),
        IconButton(tooltip: l.segmentation_undo, icon: const Icon(Icons.undo_rounded), onPressed: vm.canUndo ? vm.undo : null),
        IconButton(tooltip: l.segmentation_redo, icon: const Icon(Icons.redo_rounded), onPressed: vm.canRedo ? vm.redo : null),
        OutlinedButton.icon(
          icon: const Icon(Icons.delete_sweep_outlined),
          label: Text(l.polygon_clear),
          onPressed: polygons.isEmpty ? null : () => _confirmClear(context, vm),
          style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: wide ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        classChips,
        MarkTagStrip(vm: vm, wide: wide),
        const SizedBox(height: 8),
        Text('${l.polygon_hint}\n${canvasInputHint(context)}', style: muted, textAlign: wide ? TextAlign.start : TextAlign.center),
        if (drawing != null) ...[const SizedBox(height: 8), drawing],
        if (wide) ...[
          const SizedBox(height: 16),
          Text('${l.polygon_polygons} (${polygons.length})', style: theme.textTheme.titleSmall),
          _polygonList(context, vm),
        ],
        const SizedBox(height: 8),
        tools,
      ],
    );
  }

  Widget _polygonList(BuildContext context, PolygonLabelingViewModel vm) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final polygons = vm.polygons;
    return polygons.isEmpty
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(l.polygon_noPolygons, style: muted),
          )
        : Column(
            children: [
              for (var i = 0; i < polygons.length; i++)
                ListTile(
                  key: ValueKey('polygon-$i'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  selected: vm.selectedPolygon == i,
                  leading: CircleAvatar(
                    radius: 8,
                    backgroundColor: vm.classIndexOf(polygons[i].classLabel) < 0 ? Colors.grey : segmentationColorFor(vm.classIndexOf(polygons[i].classLabel)),
                  ),
                  title: Text(polygons[i].classLabel),
                  subtitle: Text(l.polygon_points(polygons[i].points.length)),
                  onTap: () => vm.selectPolygon(i),
                  trailing: IconButton(
                    tooltip: l.projectTile_delete,
                    icon: Icon(Icons.close_rounded, color: theme.colorScheme.error),
                    onPressed: () => vm.deletePolygon(i),
                  ),
                ),
            ],
          );
  }

  Future<void> _confirmClear(BuildContext context, PolygonLabelingViewModel vm) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(l.polygon_clearConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.common_cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.polygon_clear),
          ),
        ],
      ),
    );
    if (ok == true) await vm.clearPolygons();
  }

  @override
  void handleNumericKeyInput(PolygonLabelingViewModel vm, int index) {
    if (index >= 0 && index < vm.project.classes.length) vm.setSelectedClass(vm.project.classes[index]);
  }

  /// Enter: 다각형 닫기, Esc: 그리기 취소/선택 해제, Delete: 선택 삭제, Ctrl(⌘)+Z/Y: 실행 취소·다시 실행
  @override
  bool handleExtraKey(BuildContext context, KeyDownEvent event, PolygonLabelingViewModel vm) {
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
    if (vm.isDrawing) {
      if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
        vm.finishDraft();
        return true;
      }
      if (key == LogicalKeyboardKey.escape) {
        vm.cancelDraft();
        return true;
      }
      if (key == LogicalKeyboardKey.backspace || key == LogicalKeyboardKey.delete) {
        vm.removeLastDraftPoint();
        return true;
      }
      return false;
    }
    if (vm.selectedPolygon != null && (key == LogicalKeyboardKey.delete || key == LogicalKeyboardKey.backspace)) {
      vm.deleteSelected();
      return true;
    }
    if (key == LogicalKeyboardKey.escape && vm.selectedPolygon != null) {
      vm.selectPolygon(null);
      return true;
    }
    return false;
  }

  @override
  List<ShortcutEntry> extraShortcuts(AppLocalizations loc) => [
    (['Enter'], loc.shortcut_finishPolygon),
    (['Esc'], loc.shortcut_polygonEsc),
    (['Del'], loc.shortcut_deletePolygon),
    (['Ctrl+Z', 'Ctrl+Y'], loc.shortcut_undoRedo),
  ];
}

// lib/src/features/label/ui/pages/sub_pages/polygon_labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:zae_labeler/common/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../view_models/polygon_labeling_view_model.dart';
import '../../widgets/polygon_canvas.dart';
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
    return ZoomPanCanvas(
      key: ValueKey('polygon-zoom-${vm.currentIndex}'),
      child: ImageAlignedOverlay(
        key: ValueKey('polygon-${vm.currentIndex}'),
        image: image,
        overlay: PolygonCanvas(viewModel: vm),
      ),
    );
  }

  @override
  Widget buildModeSpecificUI(BuildContext context, PolygonLabelingViewModel vm, {required bool wide}) {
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

    final drawing = vm.isDrawing
        ? Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(l.polygon_points(vm.draft.length), style: muted),
              FilledButton.tonal(key: const Key('polygon-finish'), onPressed: vm.canFinishDraft ? vm.finishDraft : null, child: Text(l.polygon_finish)),
              TextButton(onPressed: vm.cancelDraft, child: Text(l.polygon_cancel)),
            ],
          )
        : null;

    final polygons = vm.polygons;
    final list = polygons.isEmpty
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
                    icon: Icon(Icons.close, color: theme.colorScheme.error),
                    onPressed: () => vm.deletePolygon(i),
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
        const SizedBox(height: 8),
        Text(l.polygon_hint, style: muted, textAlign: wide ? TextAlign.start : TextAlign.center),
        if (drawing != null) ...[const SizedBox(height: 8), drawing],
        if (wide) ...[const SizedBox(height: 16), Text('${l.polygon_polygons} (${polygons.length})', style: theme.textTheme.titleSmall), list],
        const SizedBox(height: 8),
        tools,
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

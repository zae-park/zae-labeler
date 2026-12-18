// lib/src/features/label/ui/pages/sub_pages/keypoint_labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:zae_labeler/common/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../view_models/keypoint_labeling_view_model.dart';
import '../../widgets/keypoint_canvas.dart';
import '../../widgets/segmentation_grid.dart' show segmentationColorFor;
import '../../widgets/shortcut_help_dialog.dart';
import '../../widgets/viewers/image_aligned_overlay.dart';
import 'base_labeling_page.dart';
import '../../widgets/zoom_pan_canvas.dart';

class KeypointLabelingPage extends BaseLabelingPage<KeypointLabelingViewModel> {
  const KeypointLabelingPage({super.key, required super.viewModel});

  /// 누르기·끌기가 점 찍기/옮기기이므로 확대/이동은 끕니다.
  @override
  bool get zoomable => false;

  @override
  Widget buildViewer(BuildContext context, KeypointLabelingViewModel vm) {
    if (vm.isRenderPending) return const Center(child: CircularProgressIndicator());
    final image = imageProviderFor(vm.currentRenderable(), vm.currentData);
    if (image == null) return super.buildViewer(context, vm);
    // 휠·두 손가락으로 확대/이동(한 손가락·왼쪽 드래그는 그리기)
    return ZoomPanCanvas(
      key: ValueKey('keypoint-zoom-${vm.currentIndex}'),
      child: ImageAlignedOverlay(
        key: ValueKey('keypoint-${vm.currentIndex}'),
        image: image,
        overlay: KeypointCanvas(viewModel: vm),
      ),
    );
  }

  @override
  Widget buildModeSpecificUI(BuildContext context, KeypointLabelingViewModel vm, {required bool wide}) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final names = vm.names;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    if (names.isEmpty) return Text(l.keypoint_noNames, style: muted);

    final current = vm.current;
    final nameChips = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < names.length; i++)
          ChoiceChip(
            avatar: CircleAvatar(
              backgroundColor: segmentationColorFor(i),
              child: current[names[i]] == null ? null : const Icon(Icons.check, size: 12, color: Colors.white),
            ),
            label: Text(i < 9 ? '${i + 1}. ${names[i]}' : names[i]),
            selected: vm.selectedName == names[i],
            onSelected: (_) => vm.selectName(names[i]),
          ),
      ],
    );

    final selected = vm.selectedPoint;
    final pointTools = selected == null || vm.activeInstance >= vm.instances.length
        ? null
        : Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              FilterChip(
                key: const Key('keypoint-hidden'),
                label: Text(l.keypoint_hidden),
                selected: !selected.visible,
                onSelected: (_) => vm.toggleHidden(vm.activeInstance, selected.name),
              ),
              IconButton(
                tooltip: l.shortcut_deletePoint,
                icon: Icon(Icons.close, color: theme.colorScheme.error),
                onPressed: vm.deleteSelectedPoint,
              ),
            ],
          );

    final instances = vm.instances;
    final list = Column(
      children: [
        for (var i = 0; i < instances.length; i++)
          ListTile(
            key: ValueKey('kp-object-$i'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            selected: vm.activeInstance == i,
            leading: const Icon(Icons.scatter_plot_outlined, size: 18),
            title: Text(l.keypoint_object(i + 1)),
            subtitle: Text(l.keypoint_placed(instances[i].points.length, names.length)),
            onTap: () => vm.selectInstance(i),
            trailing: IconButton(
              tooltip: l.keypoint_deleteObject,
              icon: Icon(Icons.close, color: theme.colorScheme.error),
              onPressed: () => vm.deleteInstance(i),
            ),
          ),
      ],
    );

    final tools = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.center,
      spacing: 4,
      children: [
        OutlinedButton.icon(
          key: const Key('keypoint-new-object'),
          icon: const Icon(Icons.add),
          label: Text(l.keypoint_addObject),
          onPressed: vm.activeInstance >= instances.length ? null : vm.startNewInstance,
        ),
        IconButton(tooltip: l.segmentation_undo, icon: const Icon(Icons.undo), onPressed: vm.canUndo ? vm.undo : null),
        IconButton(tooltip: l.segmentation_redo, icon: const Icon(Icons.redo), onPressed: vm.canRedo ? vm.redo : null),
        OutlinedButton.icon(
          icon: const Icon(Icons.delete_sweep_outlined),
          label: Text(l.keypoint_clear),
          onPressed: instances.isEmpty ? null : () => _confirmClear(context, vm),
          style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
        ),
      ],
    );

    final activeTitle = vm.activeInstance >= instances.length ? l.keypoint_addObject : l.keypoint_object(vm.activeInstance + 1);

    return Column(
      crossAxisAlignment: wide ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$activeTitle · ${l.keypoint_placed(current.points.length, names.length)}', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        nameChips,
        const SizedBox(height: 8),
        Text(l.keypoint_hint, style: muted, textAlign: wide ? TextAlign.start : TextAlign.center),
        if (pointTools != null) ...[const SizedBox(height: 8), pointTools],
        if (wide && instances.isNotEmpty) ...[const SizedBox(height: 16), list],
        const SizedBox(height: 8),
        tools,
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context, KeypointLabelingViewModel vm) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(l.keypoint_clearConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.common_cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.keypoint_clear),
          ),
        ],
      ),
    );
    if (ok == true) await vm.clearInstances();
  }

  @override
  void handleNumericKeyInput(KeypointLabelingViewModel vm, int index) {
    if (index >= 0 && index < vm.names.length) vm.selectName(vm.names[index]);
  }

  /// Delete: 선택한 점 지우기, H: 가려짐 표시, N: 새 객체, Ctrl(⌘)+Z/Y: 실행 취소·다시 실행
  @override
  bool handleExtraKey(BuildContext context, KeyDownEvent event, KeypointLabelingViewModel vm) {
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
    if (mod) return false;
    final selected = vm.selectedPoint;
    if (selected != null && (key == LogicalKeyboardKey.delete || key == LogicalKeyboardKey.backspace)) {
      vm.deleteSelectedPoint();
      return true;
    }
    if (selected != null && key == LogicalKeyboardKey.keyH) {
      vm.toggleHidden(vm.activeInstance, selected.name);
      return true;
    }
    if (key == LogicalKeyboardKey.keyN && vm.activeInstance < vm.instances.length) {
      vm.startNewInstance();
      return true;
    }
    return false;
  }

  @override
  List<ShortcutEntry> extraShortcuts(AppLocalizations loc) => [
    (['Del'], loc.shortcut_deletePoint),
    (['H'], loc.shortcut_toggleHidden),
    (['N'], loc.shortcut_newObject),
    (['Ctrl+Z', 'Ctrl+Y'], loc.shortcut_undoRedo),
  ];
}

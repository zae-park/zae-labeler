// lib/src/features/label/presentation/pages/sub_pages/keypoint_labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../application/view_models/keypoint_labeling_view_model.dart';
import '../../widgets/keypoint_canvas.dart';
import '../../widgets/quick_menu.dart';
import '../../widgets/segmentation_grid.dart' show segmentationColorFor;
import '../../widgets/shortcut_help_dialog.dart';
import '../../widgets/viewers/image_aligned_overlay.dart';
import '../../widgets/panel_kit.dart';
import 'base_labeling_page.dart';
import '../../widgets/zoom_pan_canvas.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';

class KeypointLabelingPage extends BaseLabelingPage<KeypointLabelingViewModel> {
  /// 그리기 좌표가 원본 크기 기준이라 그림을 줄이지 않습니다.
  @override
  ImageProvider? viewerProviderFor(Object source) => rawImageProvider(source);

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
    void menu(Offset g) => _showQuickMenu(context, vm, g);
    return ZoomPanCanvas(
      key: ValueKey('keypoint-zoom-${vm.currentIndex}'),
      onMiddleClick: menu,
      child: ImageAlignedOverlay(
        key: ValueKey('keypoint-${vm.currentIndex}'),
        image: image,
        overlay: KeypointCanvas(viewModel: vm, onQuickMenu: menu),
      ),
    );
  }

  /// 오른쪽 클릭·휠 클릭·길게 누르기: 점 이름 · 가려짐 · 점/객체 지우기 · 새 객체 · 실행 취소
  void _showQuickMenu(BuildContext context, KeypointLabelingViewModel vm, Offset globalPosition) {
    final l = context.l10n;
    final names = vm.names;
    final current = vm.current;
    final point = vm.selectedPoint;
    final hasObject = vm.activeInstance < vm.instances.length;
    showLabelQuickMenu(
      context,
      globalPosition,
      title: '${hasObject ? l.keypoint_object(vm.activeInstance + 1) : l.keypoint_addObject} · ${l.keypoint_placed(current.points.length, names.length)}',
      chips: [
        for (var i = 0; i < names.length; i++)
          (
            label: names[i],
            color: segmentationColorFor(i),
            selected: vm.selectedName == names[i],
            done: current[names[i]] != null,
            onTap: () => vm.selectName(names[i]),
          ),
      ],
      actions: [
        if (point != null && hasObject) ...[
          quickAction(
            'hidden',
            point.visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            l.keypoint_hidden,
            () => vm.toggleHidden(vm.activeInstance, point.name),
          ),
          quickAction('delete', Icons.delete_outline, l.shortcut_deletePoint, vm.deleteSelectedPoint, destructive: true),
        ],
        if (hasObject) quickAction('new-object', Icons.add_rounded, l.keypoint_addObject, vm.startNewInstance),
        if (hasObject)
          quickAction('delete-object', Icons.delete_sweep_outlined, l.keypoint_deleteObject, () => vm.deleteInstance(vm.activeInstance), destructive: true),
        quickAction('undo', Icons.undo_rounded, l.segmentation_undo, vm.canUndo ? vm.undo : null),
        quickAction('redo', Icons.redo_rounded, l.segmentation_redo, vm.canRedo ? vm.redo : null),
      ],
    );
  }

  @override
  String panelTitle(AppLocalizations loc) => loc.keypoint_pointsTitle;

  @override
  Widget buildModeSpecificUI(BuildContext context, KeypointLabelingViewModel vm, {required bool wide}) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final names = vm.names;
    if (names.isEmpty) return Text(l.keypoint_noNames, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant));

    final current = vm.current;
    final instances = vm.instances;
    final creating = vm.activeInstance >= instances.length;
    final activeTitle = creating ? l.keypoint_addObject : l.keypoint_object(vm.activeInstance + 1);

    // 지금 찍는 객체와 진행(찍은 점 / 전체)
    final progress = Container(
      key: const Key('keypoint-progress'),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(color: theme.colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.person_pin_circle_outlined, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(activeTitle, style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
              ),
              Text(l.keypoint_placed(current.points.length, names.length), style: theme.textTheme.labelMedium),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: names.isEmpty ? 0 : current.points.length / names.length,
              minHeight: 6,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );

    final picker = ClassPickList(
      classes: names,
      wide: wide,
      isSelected: (i) => vm.selectedName == names[i],
      onSelect: (i) => vm.selectName(names[i]),
      isDone: (i) => current[names[i]] != null,
    );

    final selected = vm.selectedPoint;
    final pointTools = selected == null || creating
        ? null
        : Row(
            children: [
              FilterChip(
                key: const Key('keypoint-hidden'),
                label: Text(l.keypoint_hidden),
                selected: !selected.visible,
                onSelected: (_) => vm.toggleHidden(vm.activeInstance, selected.name),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: DangerTextButton(icon: Icons.close_rounded, label: l.shortcut_deletePoint, onPressed: vm.deleteSelectedPoint),
                ),
              ),
            ],
          );

    final toolbar = PanelToolbar(
      tools: [
        if (!wide && instances.isNotEmpty)
          ObjectListButton(
            label: l.canvas_objects,
            count: instances.length,
            onPressed: () => showObjectListSheet(context, listenable: vm, title: l.canvas_objects, build: (c) => _objectList(c, vm)),
          ),
        IconButton(tooltip: l.segmentation_undo, icon: const Icon(Icons.undo_rounded), onPressed: vm.canUndo ? vm.undo : null),
        IconButton(tooltip: l.segmentation_redo, icon: const Icon(Icons.redo_rounded), onPressed: vm.canRedo ? vm.redo : null),
      ],
      trailing: DangerTextButton(
        icon: Icons.delete_sweep_outlined,
        label: l.keypoint_clear,
        onPressed: instances.isEmpty ? null : () => _confirmClear(context, vm),
      ),
    );
    final newObject = OutlinedButton.icon(
      key: const Key('keypoint-new-object'),
      icon: const Icon(Icons.add_rounded),
      label: Text(l.keypoint_addObject),
      onPressed: creating ? null : vm.startNewInstance,
    );
    final hint = PanelHint([l.keypoint_hint, canvasInputHint(context)], center: !wide);

    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$activeTitle · ${l.keypoint_placed(current.points.length, names.length)}', style: theme.textTheme.labelLarge, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          picker,
          if (pointTools != null) ...[const SizedBox(height: 6), pointTools],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: toolbar),
              const SizedBox(width: 8),
              newObject,
            ],
          ),
          const SizedBox(height: 6),
          hint,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        progress,
        const SizedBox(height: 12),
        picker,
        if (pointTools != null) ...[const SizedBox(height: 4), pointTools],
        const SizedBox(height: 10),
        toolbar,
        PanelSectionTitle(l.canvas_objects, count: instances.length, trailing: newObject),
        if (instances.isNotEmpty) _objectList(context, vm),
        const SizedBox(height: 16),
        hint,
      ],
    );
  }

  Widget _objectList(BuildContext context, KeypointLabelingViewModel vm) {
    final l = context.l10n;
    final names = vm.names;
    final instances = vm.instances;
    return PanelCard(
      child: Column(
        children: [
          for (var i = 0; i < instances.length; i++)
            ObjectRow(
              key: ValueKey('kp-object-$i'),
              color: Theme.of(context).colorScheme.primary,
              title: l.keypoint_object(i + 1),
              subtitle: l.keypoint_placed(instances[i].points.length, names.length),
              selected: vm.activeInstance == i,
              onTap: () => vm.selectInstance(i),
              onDelete: () => vm.deleteInstance(i),
              deleteTooltip: l.keypoint_deleteObject,
            ),
        ],
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, KeypointLabelingViewModel vm) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AppDialog(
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

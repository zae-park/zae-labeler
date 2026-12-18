// lib/src/features/label/ui/pages/sub_pages/segmentation_labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:zae_labeler/common/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../view_models/segmentation_labeling_view_model.dart';
import '../../widgets/segmentation_grid.dart';
import '../../widgets/shortcut_help_dialog.dart';
import '../../widgets/viewers/image_aligned_overlay.dart';
import 'base_labeling_page.dart';

class SegmentationLabelingPage extends BaseLabelingPage<SegmentationLabelingViewModel> {
  const SegmentationLabelingPage({super.key, required super.viewModel});

  /// 드래그가 그리기이므로 확대/이동은 끕니다.
  @override
  bool get zoomable => false;

  /// 이미지: 격자를 이미지가 그려진 영역에 정확히 겹칩니다(라벨 좌표 = 이미지 비율 좌표).
  /// 이미지가 아니면 정사각형 영역에 데이터와 격자를 함께 그립니다.
  @override
  Widget buildViewer(BuildContext context, SegmentationLabelingViewModel vm) {
    if (vm.isRenderPending) return const Center(child: CircularProgressIndicator());
    final image = imageProviderFor(vm.currentRenderable(), vm.currentData);
    if (image != null) {
      return ImageAlignedOverlay(
        key: ValueKey('seg-${vm.currentIndex}'),
        image: image,
        overlay: SegmentationGrid(viewModel: vm, image: image),
      );
    }
    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          fit: StackFit.expand,
          children: [
            super.buildViewer(context, vm),
            SegmentationGrid(viewModel: vm),
          ],
        ),
      ),
    );
  }

  @override
  Widget buildModeSpecificUI(BuildContext context, SegmentationLabelingViewModel vm, {required bool wide}) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final classes = vm.project.classes;
    final image = vm.isRenderPending ? null : imageProviderFor(vm.currentRenderable(), vm.currentData);

    final classChips = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (int i = 0; i < classes.length; i++)
          ChoiceChip(
            avatar: CircleAvatar(backgroundColor: segmentationColorFor(i)),
            label: Text(i < 9 ? '${i + 1}. ${classes[i]}' : classes[i]),
            selected: !vm.isErasing && vm.selectedClass == classes[i],
            onSelected: (_) => vm.setSelectedClass(classes[i]),
          ),
        FilterChip(avatar: const Icon(Icons.auto_fix_normal, size: 18), label: Text(l.segmentation_eraser), selected: vm.isErasing, onSelected: vm.setErasing),
      ],
    );

    final tools = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      runSpacing: 4,
      children: [
        IconButton(tooltip: l.segmentation_undo, icon: const Icon(Icons.undo), onPressed: vm.canUndo ? vm.undo : null),
        IconButton(tooltip: l.segmentation_redo, icon: const Icon(Icons.redo), onPressed: vm.canRedo ? vm.redo : null),
        OutlinedButton.icon(
          icon: const Icon(Icons.layers_clear_outlined),
          label: Text(l.segmentation_clear),
          onPressed: () => _confirmClear(context, vm),
          style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
        ),
      ],
    );

    Widget slider(String label, String value, Widget slider) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label · $value', style: theme.textTheme.labelMedium),
        slider,
      ],
    );

    final brush = slider(
      l.segmentation_brushSize,
      '${vm.brushSize}',
      Slider(
        value: vm.brushSize.toDouble(),
        min: 1,
        max: SegmentationLabelingViewModel.maxBrushSize.toDouble(),
        divisions: SegmentationLabelingViewModel.maxBrushSize - 1,
        onChanged: (v) => vm.setBrushSize(v.round()),
      ),
    );
    final resolution = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l.segmentation_resolution, style: theme.textTheme.labelMedium),
        const SizedBox(height: 6),
        SegmentedButton<int>(
          key: const Key('seg-resolution'),
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
          segments: [for (final n in SegmentationLabelingViewModel.gridSizeOptions) ButtonSegment(value: n, label: Text('$n'))],
          selected: {vm.gridSize},
          emptySelectionAllowed: true,
          onSelectionChanged: (s) {
            if (s.isNotEmpty) vm.setGridSize(s.first);
          },
        ),
      ],
    );
    final toolPicker = SegmentedButton<SegTool>(
      key: const Key('seg-tool'),
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: [
        ButtonSegment(value: SegTool.brush, icon: const Icon(Icons.brush_outlined, size: 18), label: Text(l.segmentation_toolBrush)),
        ButtonSegment(value: SegTool.fill, icon: const Icon(Icons.format_color_fill, size: 18), label: Text(l.segmentation_toolFill)),
        ButtonSegment(value: SegTool.edge, icon: const Icon(Icons.gesture, size: 18), label: Text(l.segmentation_toolEdge)),
      ],
      selected: {vm.tool},
      onSelectionChanged: (s) => vm.setTool(s.first),
    );

    final hintStyle = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final Widget toolOptions = switch (vm.tool) {
      SegTool.brush => brush,
      SegTool.fill => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l.segmentation_fillHint, style: hintStyle),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            key: const Key('seg-fill-source'),
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: [
              ButtonSegment(value: true, label: Text(l.segmentation_fillByColor), enabled: image != null),
              ButtonSegment(value: false, label: Text(l.segmentation_fillByMask)),
            ],
            selected: {image != null && vm.fillByColor},
            onSelectionChanged: (s) => vm.setFillByColor(s.first),
          ),
          if (image != null && vm.fillByColor)
            slider(
              l.segmentation_tolerance,
              '${(vm.tolerance * 100).round()}%',
              Slider(key: const Key('seg-tolerance'), value: vm.tolerance, min: 0, max: 0.6, onChanged: vm.setTolerance),
            ),
        ],
      ),
      SegTool.edge => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l.segmentation_edgeHint, style: hintStyle),
          if (vm.isTracing) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.tonalIcon(
                  key: const Key('seg-edge-close'),
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(l.segmentation_edgeClose),
                  onPressed: vm.edgeAnchors.length >= 3 ? vm.closeEdge : null,
                ),
                TextButton(onPressed: vm.cancelEdge, child: Text(l.common_cancel)),
              ],
            ),
          ],
        ],
      ),
    };

    final opacity = slider(
      l.segmentation_opacity,
      '${(vm.maskOpacity * 100).round()}%',
      Slider(value: vm.maskOpacity, min: 0.1, max: 1.0, onChanged: vm.setMaskOpacity),
    );

    if (wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          classChips,
          const SizedBox(height: 16),
          resolution,
          const SizedBox(height: 16),
          toolPicker,
          const SizedBox(height: 12),
          toolOptions,
          const SizedBox(height: 12),
          opacity,
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerLeft, child: tools),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        classChips,
        const SizedBox(height: 8),
        resolution,
        const SizedBox(height: 8),
        toolPicker,
        Row(
          children: [
            Expanded(child: toolOptions),
            const SizedBox(width: 16),
            Expanded(child: opacity),
          ],
        ),
        tools,
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context, SegmentationLabelingViewModel vm) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l.segmentation_clearConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.common_cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.segmentation_clear),
          ),
        ],
      ),
    );
    if (ok == true) await vm.clearLabels();
  }

  /// 숫자 키로 클래스 빠르게 선택
  @override
  void handleNumericKeyInput(SegmentationLabelingViewModel vm, int index) {
    if (index >= 0 && index < vm.project.classes.length) {
      vm.setSelectedClass(vm.project.classes[index]);
    }
  }

  /// E: 지우개, [ / ]: 브러시 크기, Ctrl(⌘)+Z / Ctrl+Shift+Z / Ctrl+Y: 실행 취소·다시 실행
  @override
  bool handleExtraKey(BuildContext context, KeyDownEvent event, SegmentationLabelingViewModel vm) {
    final key = event.logicalKey;
    final keyboard = HardwareKeyboard.instance;
    final mod = keyboard.isControlPressed || keyboard.isMetaPressed;
    if (mod && key == LogicalKeyboardKey.keyZ) {
      keyboard.isShiftPressed ? vm.redo() : vm.undo();
      return true;
    }
    if (mod && key == LogicalKeyboardKey.keyY) {
      vm.redo();
      return true;
    }
    if (mod) return false;
    if (vm.tool == SegTool.edge && vm.isTracing) {
      if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
        vm.closeEdge();
        return true;
      }
      if (key == LogicalKeyboardKey.escape) {
        vm.cancelEdge();
        return true;
      }
      if (key == LogicalKeyboardKey.backspace) return vm.removeLastAnchor();
    }
    if (key == LogicalKeyboardKey.keyB) {
      vm.setTool(SegTool.brush);
      return true;
    }
    if (key == LogicalKeyboardKey.keyG) {
      vm.setTool(SegTool.fill);
      return true;
    }
    if (key == LogicalKeyboardKey.keyL) {
      vm.setTool(SegTool.edge);
      return true;
    }
    if (key == LogicalKeyboardKey.keyE) {
      vm.setErasing(!vm.isErasing);
      return true;
    }
    if (key == LogicalKeyboardKey.bracketLeft) {
      vm.setBrushSize(vm.brushSize - 1);
      return true;
    }
    if (key == LogicalKeyboardKey.bracketRight) {
      vm.setBrushSize(vm.brushSize + 1);
      return true;
    }
    return false;
  }

  @override
  List<ShortcutEntry> extraShortcuts(AppLocalizations loc) => [
    (['B', 'G', 'L'], loc.shortcut_segTools),
    (['Enter', 'Esc'], loc.shortcut_edgeClose),
    (['E'], loc.shortcut_eraser),
    (['[', ']'], loc.shortcut_brush),
    (['Ctrl+Z', 'Ctrl+Y'], loc.shortcut_undoRedo),
  ];
}

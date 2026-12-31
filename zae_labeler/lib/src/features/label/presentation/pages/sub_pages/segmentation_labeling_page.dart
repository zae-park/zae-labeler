// lib/src/features/label/presentation/pages/sub_pages/segmentation_labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../../autolabel/autolabel.dart' show smartSegmenterFor, smartSegmentModelState, smartSegmentModelName, smartSegmentOnGpu, LocalModelStatus;

import '../../../application/view_models/segmentation_labeling_view_model.dart';
import '../../widgets/seg_quick_menu.dart';
import '../../widgets/segmentation_grid.dart';
import '../../widgets/shortcut_help_dialog.dart';
import '../../widgets/viewers/image_aligned_overlay.dart';
import '../../widgets/zoom_pan_canvas.dart';
import '../../widgets/panel_kit.dart';
import 'base_labeling_page.dart';

import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class SegmentationLabelingPage extends BaseLabelingPage<SegmentationLabelingViewModel> {
  /// 그리기 좌표가 원본 크기 기준이라 그림을 줄이지 않습니다.
  @override
  ImageProvider? viewerProviderFor(Object source) => rawImageProvider(source);

  const SegmentationLabelingPage({super.key, required super.viewModel});

  /// 드래그가 그리기이므로 확대/이동은 끕니다.
  @override
  bool get zoomable => false;

  /// 이미지: 격자를 이미지가 그려진 영역에 정확히 겹칩니다(라벨 좌표 = 이미지 비율 좌표).
  /// 이미지가 아니면 정사각형 영역에 데이터와 격자를 함께 그립니다.
  /// 휠·두 손가락으로 확대/이동하고, 오른쪽 클릭·휠 클릭·길게 누르기로 빠른 도구 메뉴를 엽니다.
  @override
  Widget buildViewer(BuildContext context, SegmentationLabelingViewModel vm) {
    if (vm.isRenderPending) return const Center(child: CircularProgressIndicator());
    final image = imageProviderFor(vm.currentRenderable(), vm.currentData);
    void menu(Offset at) => showSegQuickMenu(context, vm, at);
    // AI 선택: 이 기기에서 SAM을 쓸 수 있으면(웹) 도구를 켭니다.
    final grid = Consumer(
      builder: (context, ref, _) {
        vm.setSmartSegmenter(smartSegmenterFor(ref, image, '${vm.project.id}/${vm.currentIndex}'));
        return SegmentationGrid(viewModel: vm, image: image, onQuickMenu: menu);
      },
    );
    final content = image != null
        ? ImageAlignedOverlay(key: ValueKey('seg-${vm.currentIndex}'), image: image, overlay: grid)
        : Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(fit: StackFit.expand, children: [super.buildViewer(context, vm), grid]),
            ),
          );
    return ZoomPanCanvas(
      key: ValueKey('seg-zoom-${vm.currentIndex}'),
      onMiddleClick: menu,
      onShiftScroll: (d) => vm.tool == SegTool.fill ? vm.setTolerance((vm.tolerance + d * 0.02).clamp(0.0, 0.6)) : vm.setBrushSize(vm.brushSize + d),
      child: content,
    );
  }

  @override
  Widget buildModeSpecificUI(BuildContext context, SegmentationLabelingViewModel vm, {required bool wide}) => _panel(context, vm, wide: wide);

  /// [sheet]: 휴대폰 설정 시트(도구 옵션 + 고급 설정 + 초기화만).
  Widget _panel(BuildContext context, SegmentationLabelingViewModel vm, {required bool wide, bool sheet = false}) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final classes = vm.project.classes;
    final image = vm.isRenderPending ? null : imageProviderFor(vm.currentRenderable(), vm.currentData);

    final classChips = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClassPickList(
          classes: classes,
          wide: true,
          isSelected: (i) => !vm.isErasing && vm.selectedClass == classes[i],
          onSelect: (i) => vm.setSelectedClass(classes[i]),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: FilterChip(
            avatar: const Icon(LucideIcons.wandSparkles, size: 18),
            label: Text(l.segmentation_eraser),
            selected: vm.isErasing,
            onSelected: vm.setErasing,
          ),
        ),
      ],
    );

    final tools = PanelToolbar(
      tools: [
        IconButton(tooltip: l.segmentation_undo, icon: const Icon(LucideIcons.undo2), onPressed: vm.canUndo ? vm.undo : null),
        IconButton(tooltip: l.segmentation_redo, icon: const Icon(LucideIcons.redo2), onPressed: vm.canRedo ? vm.redo : null),
      ],
      trailing: DangerTextButton(icon: LucideIcons.eraser, label: l.segmentation_clear, onPressed: () => _confirmClear(context, vm)),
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
    Widget oneLine(String t) => Text(t, maxLines: 1, softWrap: false, overflow: TextOverflow.fade);
    final toolPicker = SegmentedButton<SegTool>(
      key: const Key('seg-tool'),
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact, padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 6))),
      segments: [
        ButtonSegment(value: SegTool.brush, tooltip: l.segmentation_toolBrush, label: oneLine(l.segmentation_toolBrush)),
        ButtonSegment(value: SegTool.fill, tooltip: l.segmentation_toolFill, label: oneLine(l.segmentation_toolFill)),
        ButtonSegment(value: SegTool.edge, tooltip: l.segmentation_toolEdge, label: oneLine(l.segmentation_toolEdge)),
        if (vm.smartAvailable) ButtonSegment(value: SegTool.smart, tooltip: l.segmentation_toolSmart, label: oneLine(l.segmentation_toolSmart)),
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
      SegTool.smart => _SmartOptions(vm: vm, hintStyle: hintStyle),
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
                  icon: const Icon(LucideIcons.check, size: 18),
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

    // 휴대폰·태블릿이거나 좁은 화면이면 터치 조작 안내
    final touch = defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS || !wide;
    final inputHint = PanelHint([touch ? l.segmentation_inputHintTouch : l.segmentation_inputHintDesktop], center: !wide);
    final advanced = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [resolution, const SizedBox(height: 12), opacity],
    );

    if (sheet) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [toolOptions, const SizedBox(height: 16), advanced, const SizedBox(height: 12), tools],
      );
    }
    if (wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          classChips,
          PanelSectionTitle(l.segmentation_toolsTitle),
          toolPicker,
          const SizedBox(height: 12),
          toolOptions,
          const SizedBox(height: 12),
          tools,
          const SizedBox(height: 14),
          inputHint,
          const SizedBox(height: 4),
          Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              key: const Key('seg-advanced'),
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              title: Text(l.segmentation_advanced, style: theme.textTheme.labelLarge),
              children: [advanced],
            ),
          ),
        ],
      );
    }

    // 좁은 화면: 클래스 한 줄(가로 스크롤) + 도구·실행 취소·설정 한 줄. 나머지는 설정 시트로.
    final classRow = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < classes.length; i++) ...[
            ChoiceChip(
              visualDensity: VisualDensity.compact,
              showCheckmark: false,
              avatar: ColorDot(color: segmentationColorFor(i)),
              label: Text(classes[i]),
              selected: !vm.isErasing && vm.selectedClass == classes[i],
              onSelected: (_) => vm.setSelectedClass(classes[i]),
            ),
            const SizedBox(width: 6),
          ],
          FilterChip(
            visualDensity: VisualDensity.compact,
            avatar: const Icon(LucideIcons.wandSparkles, size: 18),
            label: Text(l.segmentation_eraser),
            selected: vm.isErasing,
            onSelected: vm.setErasing,
          ),
        ],
      ),
    );
    final compactTools = SegmentedButton<SegTool>(
      key: const Key('seg-tool'),
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: [
        ButtonSegment(value: SegTool.brush, icon: const Icon(LucideIcons.brush, size: 20), tooltip: l.segmentation_toolBrush),
        ButtonSegment(value: SegTool.fill, icon: const Icon(LucideIcons.paintBucket, size: 20), tooltip: l.segmentation_toolFill),
        ButtonSegment(value: SegTool.edge, icon: const Icon(LucideIcons.spline, size: 20), tooltip: l.segmentation_toolEdge),
        if (vm.smartAvailable) ButtonSegment(value: SegTool.smart, icon: const Icon(LucideIcons.sparkles, size: 20), tooltip: l.segmentation_toolSmart),
      ],
      selected: {vm.tool},
      onSelectionChanged: (sel) => vm.setTool(sel.first),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        classRow,
        const SizedBox(height: 8),
        Row(
          children: [
            compactTools,
            const Spacer(),
            IconButton(tooltip: l.segmentation_undo, icon: const Icon(LucideIcons.undo2), onPressed: vm.canUndo ? vm.undo : null),
            IconButton(tooltip: l.segmentation_redo, icon: const Icon(LucideIcons.redo2), onPressed: vm.canRedo ? vm.redo : null),
            IconButton.filledTonal(
              key: const Key('seg-settings'),
              tooltip: l.segmentation_settings,
              icon: const Icon(LucideIcons.slidersHorizontal),
              onPressed: () => _showSettingsSheet(context, vm),
            ),
          ],
        ),
        if (vm.tool == SegTool.edge && vm.isTracing)
          Wrap(
            spacing: 8,
            children: [
              FilledButton.tonalIcon(
                key: const Key('seg-edge-close'),
                icon: const Icon(LucideIcons.check, size: 18),
                label: Text(l.segmentation_edgeClose),
                onPressed: vm.edgeAnchors.length >= 3 ? vm.closeEdge : null,
              ),
              TextButton(onPressed: vm.cancelEdge, child: Text(l.common_cancel)),
            ],
          ),
        const SizedBox(height: 4),
        inputHint,
      ],
    );
  }

  /// 휴대폰 설정 시트: 도구 옵션(브러시 크기·채우기 기준) + 마스크 해상도·불투명도 + 라벨 초기화.
  void _showSettingsSheet(BuildContext context, SegmentationLabelingViewModel vm) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => ListenableBuilder(
        listenable: vm,
        builder: (sheetContext, _) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: _SettingsBody(page: this, vm: vm),
          ),
        ),
      ),
    );
  }

  Widget _settingsBody(BuildContext context, SegmentationLabelingViewModel vm) => _panel(context, vm, wide: true, sheet: true);

  Future<void> _confirmClear(BuildContext context, SegmentationLabelingViewModel vm) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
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
    if (vm.tool == SegTool.smart && vm.smartActive) {
      if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
        vm.finishSmart();
        return true;
      }
      if (key == LogicalKeyboardKey.escape) {
        vm.cancelSmart();
        return true;
      }
      if (key == LogicalKeyboardKey.backspace) {
        vm.smartUndoPoint();
        return true;
      }
    }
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
    if (key == LogicalKeyboardKey.keyA && vm.smartAvailable) {
      vm.setTool(SegTool.smart);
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
    ([loc.key_wheel], loc.shortcut_zoom),
    (['Shift+${loc.key_wheel}'], loc.shortcut_brushWheel),
    ([loc.key_rightClick, loc.key_middleClick], loc.shortcut_quickMenu),
    (['B', 'G', 'L'], loc.shortcut_segTools),
    (['A'], loc.segmentation_toolSmart),
    (['Shift+${loc.key_click}'], loc.shortcut_smartSubtract),
    (['Enter', 'Esc'], loc.shortcut_edgeClose),
    (['E'], loc.shortcut_eraser),
    (['[', ']'], loc.shortcut_brush),
    (['Ctrl+Z', 'Ctrl+Y'], loc.shortcut_undoRedo),
  ];
}

class _SettingsBody extends StatelessWidget {
  final SegmentationLabelingPage page;
  final SegmentationLabelingViewModel vm;

  const _SettingsBody({required this.page, required this.vm});

  @override
  Widget build(BuildContext context) => page._settingsBody(context, vm);
}

/// AI 선택 도구 안내: 쓰는 모델, 처음이면 받는 진행, 찾는 중·실패.
class _SmartOptions extends ConsumerWidget {
  final SegmentationLabelingViewModel vm;
  final TextStyle? hintStyle;
  const _SmartOptions({required this.vm, required this.hintStyle});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final st = smartSegmentModelState(ref);
    final downloading = st.status == LocalModelStatus.downloading;
    final gpu = smartSegmentOnGpu(ref);
    final model = smartSegmentModelName(ref);
    return Column(
      key: const Key('seg-smart-options'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // 점을 찍기 시작하면 안내문 대신 완료·취소가 그 자리에 보이게(작은 화면에서 버튼이 밀려나지 않게)
        if (!vm.smartActive) ...[Text(l.segmentation_smartHint, style: hintStyle), const SizedBox(height: 8)],
        SegmentedButton<bool>(
          key: const Key('seg-smart-mode'),
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
          segments: [
            ButtonSegment(value: false, icon: const Icon(LucideIcons.circlePlus, size: 18), label: Text(l.segmentation_smartAdd)),
            ButtonSegment(
              value: true,
              icon: const Icon(LucideIcons.circleMinus, size: 18),
              label: Text(l.segmentation_smartSubtract),
              tooltip: 'Shift+${l.key_click}',
            ),
          ],
          selected: {vm.smartExclude},
          onSelectionChanged: (v) => vm.setSmartExclude(v.first),
        ),
        if (vm.smartActive) ...[
          const SizedBox(height: 8),
          // 단축키는 안내문 대신 버튼 툴팁으로(Enter 완료 · Esc 취소 · Backspace 마지막 점 빼기)
          Row(
            children: [
              Expanded(
                child: Tooltip(
                  message: 'Enter',
                  child: FilledButton.tonalIcon(
                    key: const Key('seg-smart-done'),
                    onPressed: vm.smartBusy ? null : vm.finishSmart,
                    icon: const Icon(LucideIcons.check, size: 18),
                    label: Text(l.segmentation_smartDone),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Tooltip(
                  message: 'Esc',
                  child: OutlinedButton.icon(
                    key: const Key('seg-smart-cancel'),
                    onPressed: vm.smartBusy ? null : vm.cancelSmart,
                    icon: const Icon(LucideIcons.x, size: 18),
                    label: Text(l.segmentation_smartCancel),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(l.segmentation_smartPoints(vm.smartPoints.length), style: hintStyle),
        ],
        const SizedBox(height: 8),
        Text(gpu ? l.segmentation_smartModelGpu(model) : l.segmentation_smartModel(model), style: hintStyle),
        if (downloading) ...[
          const SizedBox(height: 8),
          Text(l.local_downloading(((st.progress ?? 0) * 100).round()), style: hintStyle),
          const SizedBox(height: 4),
          LinearProgressIndicator(value: st.progress),
        ] else if (vm.smartBusy) ...[
          const SizedBox(height: 8),
          Text(l.segmentation_smartBusy, style: hintStyle),
          const SizedBox(height: 4),
          const LinearProgressIndicator(),
        ],
        if (vm.smartError case final e?) ...[
          const SizedBox(height: 8),
          Text(l.segmentation_smartFailed(e), style: hintStyle?.copyWith(color: Theme.of(context).colorScheme.error)),
        ],
      ],
    );
  }
}

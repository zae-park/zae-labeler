// lib/src/features/label/ui/widgets/seg_quick_menu.dart
//
// 세그멘테이션 빠른 도구 메뉴: 누른 자리 근처에 뜨는 작은 카드.
// 데스크톱은 오른쪽 클릭·휠(가운데 버튼) 클릭, 모바일은 길게 누르기로 엽니다.
// 도구·클래스·지우개는 고르면 바로 닫히고, 브러시 크기·실행 취소는 열어 둔 채 조절합니다.
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/common/i18n.dart';

import '../../view_models/segmentation_labeling_view_model.dart';
import 'segmentation_grid.dart' show segmentationColorFor;

Future<void> showSegQuickMenu(BuildContext context, SegmentationLabelingViewModel vm, Offset globalPosition) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black12,
    transitionDuration: const Duration(milliseconds: 120),
    pageBuilder: (dialogContext, _, _) => CustomSingleChildLayout(
      delegate: _NearPointLayout(globalPosition, MediaQuery.paddingOf(dialogContext)),
      child: _SegQuickMenu(vm: vm),
    ),
    transitionBuilder: (_, anim, _, child) => FadeTransition(
      opacity: anim,
      child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(anim), child: child),
    ),
  );
}

/// 누른 점 오른쪽 아래에 두되, 화면 밖으로 나가면 반대쪽으로 붙입니다.
class _NearPointLayout extends SingleChildLayoutDelegate {
  final Offset point;
  final EdgeInsets padding;

  _NearPointLayout(this.point, this.padding);

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(Size((constraints.maxWidth - 16).clamp(0, 320), constraints.maxHeight - padding.vertical - 16));

  @override
  Offset getPositionForChild(Size size, Size child) {
    var x = point.dx + 8, y = point.dy + 8;
    if (x + child.width > size.width - 8) x = point.dx - child.width - 8;
    if (y + child.height > size.height - padding.bottom - 8) y = point.dy - child.height - 8;
    return Offset(x.clamp(8, size.width - child.width - 8), y.clamp(padding.top + 8, size.height - child.height - 8));
  }

  @override
  bool shouldRelayout(_NearPointLayout old) => old.point != point || old.padding != padding;
}

class _SegQuickMenu extends StatelessWidget {
  final SegmentationLabelingViewModel vm;

  const _SegQuickMenu({required this.vm});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final classes = vm.project.classes;
    void close() => Navigator.of(context).pop();

    return Material(
      key: const Key('seg-quick-menu'),
      elevation: 8,
      color: theme.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          Widget toolButton(SegTool t, IconData icon, String label) {
            final selected = vm.tool == t;
            return Expanded(
              child: InkWell(
                key: ValueKey('quick-tool-${t.name}'),
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  vm.setTool(t);
                  close();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(color: selected ? theme.colorScheme.secondaryContainer : null, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      Icon(icon, size: 22, color: selected ? theme.colorScheme.onSecondaryContainer : null),
                      const SizedBox(height: 4),
                      Text(label, style: theme.textTheme.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    toolButton(SegTool.brush, Icons.brush_outlined, l.segmentation_toolBrush),
                    toolButton(SegTool.fill, Icons.format_color_fill, l.segmentation_toolFill),
                    toolButton(SegTool.edge, Icons.gesture, l.segmentation_toolEdge),
                  ],
                ),
                const Divider(height: 20),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < classes.length; i++)
                      ChoiceChip(
                        key: ValueKey('quick-class-$i'),
                        visualDensity: VisualDensity.compact,
                        avatar: CircleAvatar(backgroundColor: segmentationColorFor(i)),
                        label: Text(classes[i]),
                        selected: !vm.isErasing && vm.selectedClass == classes[i],
                        onSelected: (_) {
                          vm.setSelectedClass(classes[i]);
                          close();
                        },
                      ),
                    FilterChip(
                      key: const Key('quick-eraser'),
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(Icons.auto_fix_normal, size: 18),
                      label: Text(l.segmentation_eraser),
                      selected: vm.isErasing,
                      onSelected: (v) {
                        vm.setErasing(v);
                        close();
                      },
                    ),
                  ],
                ),
                if (vm.tool == SegTool.brush) ...[
                  const SizedBox(height: 8),
                  Text('${l.segmentation_brushSize} · ${vm.brushSize}', style: theme.textTheme.labelMedium),
                  Slider(
                    key: const Key('quick-brush'),
                    value: vm.brushSize.toDouble(),
                    min: 1,
                    max: SegmentationLabelingViewModel.maxBrushSize.toDouble(),
                    divisions: SegmentationLabelingViewModel.maxBrushSize - 1,
                    onChanged: (v) => vm.setBrushSize(v.round()),
                  ),
                ],
                if (vm.tool == SegTool.fill && vm.gridImage != null && vm.fillByColor) ...[
                  const SizedBox(height: 8),
                  Text('${l.segmentation_tolerance} · ${(vm.tolerance * 100).round()}%', style: theme.textTheme.labelMedium),
                  Slider(value: vm.tolerance, min: 0, max: 0.6, onChanged: vm.setTolerance),
                ],
                Row(
                  children: [
                    IconButton(tooltip: l.segmentation_undo, icon: const Icon(Icons.undo), onPressed: vm.canUndo ? vm.undo : null),
                    IconButton(tooltip: l.segmentation_redo, icon: const Icon(Icons.redo), onPressed: vm.canRedo ? vm.redo : null),
                    const Spacer(),
                    TextButton(onPressed: close, child: Text(l.common_close)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

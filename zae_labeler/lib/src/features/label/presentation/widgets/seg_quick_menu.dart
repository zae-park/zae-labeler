// lib/src/features/label/presentation/widgets/seg_quick_menu.dart
//
// 세그멘테이션 빠른 도구 메뉴: 누른 자리 근처에 뜨는 작은 카드.
// 데스크톱은 오른쪽 클릭·휠(가운데 버튼) 클릭, 모바일은 길게 누르기로 엽니다.
// 도구·클래스·지우개는 고르면 바로 닫히고, 브러시 크기·실행 취소는 열어 둔 채 조절합니다.
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../application/view_models/segmentation_labeling_view_model.dart';
import 'quick_menu.dart' show showNearPoint;
import 'segmentation_grid.dart' show segmentationColorFor;

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

Future<void> showSegQuickMenu(BuildContext context, SegmentationLabelingViewModel vm, Offset globalPosition) =>
    showNearPoint<void>(context, globalPosition, _SegQuickMenu(vm: vm));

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
      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      clipBehavior: Clip.antiAlias,
      child: ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          Widget toolButton(SegTool t, IconData icon, String label) {
            final selected = vm.tool == t;
            return Expanded(
              child: InkWell(
                key: ValueKey('quick-tool-${t.name}'),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                onTap: () {
                  vm.setTool(t);
                  close();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? theme.colorScheme.secondaryContainer : null,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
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
                    toolButton(SegTool.brush, LucideIcons.brush, l.segmentation_toolBrush),
                    toolButton(SegTool.fill, LucideIcons.paintBucket, l.segmentation_toolFill),
                    toolButton(SegTool.edge, LucideIcons.spline, l.segmentation_toolEdge),
                    if (vm.smartAvailable) toolButton(SegTool.smart, LucideIcons.sparkles, l.segmentation_toolSmart),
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
                      avatar: const Icon(LucideIcons.wandSparkles, size: 18),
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
                    IconButton(tooltip: l.segmentation_undo, icon: const Icon(LucideIcons.undo2), onPressed: vm.canUndo ? vm.undo : null),
                    IconButton(tooltip: l.segmentation_redo, icon: const Icon(LucideIcons.redo2), onPressed: vm.canRedo ? vm.redo : null),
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

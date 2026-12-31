// lib/src/features/review/presentation/widgets/class_distribution.dart
//
// 검수 화면 클래스 분포(누르면 그 클래스만 거름).
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

import '../../../../core/models/project/project_model.dart';
import '../../../../core/modes/label_mode_spec.dart';
import '../../../label/label.dart' show segmentationColorFor;
import '../../domain/project_stats.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class ClassDistribution extends StatelessWidget {
  final Project project;
  final ProjectStats stats;
  final String? selected;
  final ValueChanged<String> onSelect;
  const ClassDistribution({super.key, required this.project, required this.stats, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final instances = ProjectStats.countsInstances(project.mode);
    final max = stats.classes.fold<int>(0, (m, c) => c.items > m ? c.items : m);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.review_classes, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final (i, c) in stats.classes.indexed)
          InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radiusXs),
            onTap: () => onSelect(c.name),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: selected == c.name ? theme.colorScheme.secondaryContainer : null,
                borderRadius: BorderRadius.circular(AppTheme.radiusXs),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(radius: 5, backgroundColor: c.unknown ? context.tones.unknown : segmentationColorFor(i)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(c.name, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium),
                      ),
                      if (c.unknown)
                        Tooltip(
                          message: l.review_unknownClass,
                          child: Icon(LucideIcons.triangleAlert, size: 16, color: StatusColors.of(context).warning),
                        ),
                      const SizedBox(width: 8),
                      Text(_countText(l, c, instances), style: theme.textTheme.bodySmall),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      minHeight: 5,
                      value: max == 0 ? 0 : c.items / max,
                      color: c.unknown ? context.tones.unknown : segmentationColorFor(i),
                      backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _countText(AppLocalizations l, ClassStat c, bool instances) {
    final items = l.review_itemsCount(c.items);
    if (!instances) return items;
    final n = switch (project.mode.spec.countUnit) {
      LabelCountUnit.box => l.review_boxesCount(c.instances),
      LabelCountUnit.polygon => l.review_polygonsCount(c.instances),
      LabelCountUnit.cell => l.review_cellsCount(c.instances),
      LabelCountUnit.item => items,
    };
    return '$items · $n';
  }
}

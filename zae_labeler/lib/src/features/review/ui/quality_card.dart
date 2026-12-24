// lib/src/features/review/ui/quality_card.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../core/models/project/project_model.dart';
import '../../cloud/collab/collab_providers.dart';
import '../../cloud/collab/label_disputes.dart';
import '../../../core/models/label/label_model.dart';
import '../logic/quality_stats.dart';
import '../providers/review_providers.dart';

/// 공동 작업 프로젝트의 품질 지표. 공동 작업이 아니거나 셀 값이 없으면 null.
final qualityReportProvider = Provider.autoDispose.family<QualityReport?, Project>((ref, project) {
  final meta = ref.watch(sharedMetaProvider(project.id));
  if (meta == null) return null;
  ref.watch(sharedRegistryProvider); // 동기화가 끝나면 다시 셈
  final authors = ref.watch(sharedRemoteProvider)?.labelAuthorsOf(project.id) ?? const <String, String>{};
  final items = project.assignees.isEmpty ? null : ref.watch(projectStatsProvider(project.id)).value?.items;
  final report = computeQuality(
    project: project,
    labelBy: authors,
    disputes: ref.watch(projectDisputesProvider(project.id)),
    progress: {for (final i in items ?? const []) i.id: i.status == LabelStatus.complete},
  );
  return report.isEmpty ? null : report;
});

/// 검수 화면의 "공동 작업 품질" 카드: 멤버별 라벨·확인 비율·수정 필요·검수·충돌 일치도.
class QualityCard extends ConsumerWidget {
  final Project project;
  const QualityCard({super.key, required this.project});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(qualityReportProvider(project));
    if (report == null) return const SizedBox.shrink();
    final l = context.l10n;
    final theme = Theme.of(context);
    final names = ref.watch(sharedMetaProvider(project.id))?.names ?? const <String, String>{};
    final me = ref.watch(currentUidProvider);
    String pct(double? v) => v == null ? '–' : '${(v * 100).round()}%';
    final assigning = report.members.any((m) => m.assigned > 0);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return Column(
      key: const Key('quality-card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.quality_title, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          report.conflictAgreement == null ? l.quality_noConflicts : l.quality_conflictAgreement(report.conflictCount, pct(report.conflictAgreement)),
          style: muted,
        ),
        if (report.checkCount > 0)
          Tooltip(
            message: l.quality_kappaHint,
            child: Text(
              l.quality_doubleCheck(report.checkCount, pct(report.checkAgreement), report.kappa?.toStringAsFixed(2) ?? '–'),
              key: const Key('quality-double-check'),
              style: muted,
            ),
          ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowHeight: 36,
            dataRowMinHeight: 36,
            dataRowMaxHeight: 44,
            columnSpacing: 16,
            horizontalMargin: 4,
            columns: [
              DataColumn(label: Text(l.quality_member)),
              DataColumn(label: Text(l.quality_labels), numeric: true),
              DataColumn(
                label: Tooltip(message: l.quality_approvalHint, child: Text(l.quality_approval)),
                numeric: true,
              ),
              if (assigning)
                DataColumn(
                  label: Tooltip(message: l.quality_assignedHint, child: Text(l.quality_assigned)),
                  numeric: true,
                ),
              DataColumn(label: Text(l.quality_needsFix), numeric: true),
              DataColumn(label: Text(l.quality_reviews), numeric: true),
              DataColumn(
                label: Tooltip(message: l.quality_agreementHint, child: Text(l.quality_conflicts)),
                numeric: true,
              ),
            ],
            rows: [
              for (final m in report.members)
                DataRow(
                  key: ValueKey('quality-${m.uid}'),
                  cells: [
                    DataCell(Text(m.uid == me ? l.quality_me : ((names[m.uid] ?? '').isEmpty ? l.quality_unknown : names[m.uid]!))),
                    DataCell(Text('${m.labels}')),
                    DataCell(Text(pct(m.approvalRate))),
                    if (assigning)
                      DataCell(
                        Text(m.assigned == 0 ? '–' : '${m.assignedDone}/${m.assigned} · ${pct(m.assignedRate)}', key: ValueKey('quality-assigned-${m.uid}')),
                      ),
                    DataCell(Text('${m.needsFix}')),
                    DataCell(Text('${m.reviewsGiven}')),
                    DataCell(Text(m.conflicts == 0 ? '0' : '${m.conflicts} · ${pct(m.meanAgreement)}')),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// lib/src/features/review/presentation/prediction_import_dialog.dart
//
// 예측 결과 가져오기: 파일 고르기 → 무엇이 들어오는지 보여 주기 → 저장("AI 제안" 표시).
import 'dart:convert';

import 'package:file_picker/file_picker.dart' as fp;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../label/label.dart';

import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../activity/activity.dart';
import '../../project/project.dart';
import '../domain/prediction_import.dart';
import '../application/review_providers.dart';

/// 파일을 골라 [project]에 예측을 가져옵니다. 가져온 개수(취소하면 null).
Future<int?> importPredictions(BuildContext context, WidgetRef ref, Project project) async {
  final l = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final picked = await fp.FilePicker.platform.pickFiles(
    type: fp.FileType.custom,
    allowedExtensions: const ['json', 'jsonl', 'ndjson', 'csv', 'tsv'],
    withData: true,
  );
  final file = picked?.files.singleOrNull;
  if (file == null || file.bytes == null) return null;

  final PredictionPlan plan;
  try {
    plan = parsePredictions(project, file.name, utf8.decode(file.bytes!, allowMalformed: true));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(l.predict_failed('$e'))));
    return null;
  }

  final labels = await ref.read(labelUseCasesProvider).loadAll(project.id);
  final labeledIds = {
    for (final m in labels)
      if (m.isLabeled) m.dataId,
  };
  if (!context.mounted) return null;
  final overwrite = await showDialog<bool>(
    context: context,
    builder: (_) => _PlanDialog(fileName: file.name, plan: plan, labeledIds: labeledIds),
  );
  if (overwrite == null) return null;

  final result = await applyPredictionPlan(
    project: project,
    plan: plan,
    labeledIds: labeledIds,
    overwrite: overwrite,
    labels: ref.read(labelUseCasesProvider),
    markReview: ref.read(projectListProvider.notifier).setReviewMarks,
    source: file.name,
  );
  if (result.imported > 0) ref.recordActivity(project.id, ActivityType.predictionsImported, count: result.imported, detail: file.name);
  ref.invalidate(reviewLabelsProvider(project.id));
  ref.invalidate(projectSummaryProvider(project.id));
  messenger.showSnackBar(SnackBar(content: Text(l.predict_done(result.imported))));
  return result.imported;
}

class _PlanDialog extends StatefulWidget {
  final String fileName;
  final PredictionPlan plan;
  final Set<String> labeledIds;

  const _PlanDialog({required this.fileName, required this.plan, required this.labeledIds});

  @override
  State<_PlanDialog> createState() => _PlanDialogState();
}

class _PlanDialogState extends State<_PlanDialog> {
  bool _overwrite = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final plan = widget.plan;
    final found = plan.labels.length;
    final existing = plan.labels.keys.where(widget.labeledIds.contains).length;
    final willImport = _overwrite ? found : found - existing;
    final problems = [for (final n in plan.unmatched.take(5)) '• $n — ${l.predict_notFound}', for (final (n, why) in plan.invalid.take(5)) '• $n — $why'];

    return AlertDialog(
      title: Text(l.predict_import),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.fileName, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 12),
            if (found == 0)
              Text(l.predict_nothing)
            else ...[
              Text(l.predict_found(found), style: theme.textTheme.titleSmall),
              if (existing > 0) ...[
                const SizedBox(height: 4),
                Text(l.predict_existing(existing)),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _overwrite,
                  onChanged: (v) => setState(() => _overwrite = v ?? false),
                  title: Text(l.predict_overwrite),
                ),
              ],
              const SizedBox(height: 4),
              Text(l.predict_approvedKept, style: theme.textTheme.bodySmall),
            ],
            if (plan.unmatched.isNotEmpty) ...[const SizedBox(height: 12), Text(l.predict_unmatched(plan.unmatched.length))],
            if (plan.invalid.isNotEmpty) ...[const SizedBox(height: 4), Text(l.predict_invalid(plan.invalid.length))],
            if (problems.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                problems.join('\n'),
                maxLines: 10,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.common_cancel)),
        FilledButton(
          key: const ValueKey('predict-import'),
          onPressed: willImport > 0 ? () => Navigator.pop(context, _overwrite) : null,
          child: Text(l.predict_importCount(willImport)),
        ),
      ],
    );
  }
}

/// 예측 결과 가져오기를 쓸 수 있는지(세그멘테이션은 제외).
bool canImportPredictions(Project project) => project.mode != LabelingMode.singleClassSegmentation && project.mode != LabelingMode.multiClassSegmentation;

/// 검수 화면 앱 바 버튼.
class PredictionImportButton extends ConsumerWidget {
  final Project project;
  const PredictionImportButton({super.key, required this.project});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!canImportPredictions(project)) return const SizedBox.shrink();
    return IconButton(
      icon: const Icon(Icons.move_to_inbox_outlined),
      tooltip: '${context.l10n.predict_import} — ${context.l10n.predict_formats}',
      onPressed: () => importPredictions(context, ref, project),
    );
  }
}

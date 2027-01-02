// lib/src/features/review/presentation/prediction_import_dialog.dart
//
// 예측 결과 가져오기: 파일 고르기 → 무엇이 들어오는지 보여 주기 → 저장("AI 제안" 표시).
import 'package:file_picker/file_picker.dart' as fp;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../label/label.dart';

import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../activity/activity.dart';
import '../../cloud/cloud.dart' show FeedbackTopic, showFeedbackDialog;
import '../../project/project.dart';
import '../domain/prediction_import.dart';
import '../application/review_providers.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 파일을 골라 [project]에 예측을 가져옵니다. 가져온 개수(취소하면 null).
Future<int?> importPredictions(BuildContext context, WidgetRef ref, Project project) async {
  final l = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final picked = await fp.FilePicker.platform.pickFiles(
    type: fp.FileType.custom,
    allowedExtensions: predictionFileExtensions,
    allowMultiple: true,
    withData: true,
  );
  final files = [
    for (final f in picked?.files ?? const <fp.PlatformFile>[])
      if (f.bytes case final b?) (f.name, b),
  ];
  if (files.isEmpty) return null;
  final source = files.length == 1 ? files.first.$1 : '${files.first.$1} +${files.length - 1}';

  final PredictionPlan plan;
  try {
    plan = parsePredictionFiles(project, files);
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(l.predict_failed('$e')),
        duration: const Duration(seconds: 8),
        action: context.mounted
            ? SnackBarAction(
                label: l.feedback_requestThis,
                onPressed: () {
                  if (context.mounted) showFeedbackDialog(context, topic: FeedbackTopic.importFormat, initialText: l.feedback_importFormatText);
                },
              )
            : null,
      ),
    );
    return null;
  }

  final labels = await ref.read(labelUseCasesProvider).loadAll(project.id);
  final labeledIds = {
    for (final m in labels)
      if (m.isLabeled) m.dataId,
  };
  if (!context.mounted) return null;
  final choice = await showDialog<({bool overwrite, bool asSuggestion, bool addClasses})>(
    context: context,
    builder: (_) => _PlanDialog(fileName: source, plan: plan, labeledIds: labeledIds, project: project),
  );
  if (choice == null) return null;

  final result = await applyPredictionPlan(
    project: project,
    plan: plan,
    labeledIds: labeledIds,
    overwrite: choice.overwrite,
    asSuggestion: choice.asSuggestion,
    addNewClasses: choice.addClasses,
    addClasses: (classes) async {
      final list = ref.read(projectListProvider).value ?? const <Project>[];
      final latest = list.where((p) => p.id == project.id).firstOrNull ?? project;
      await ref.read(projectListProvider.notifier).upsert(latest.copyWith(classes: [...latest.classes, ...classes.where((c) => !latest.classes.contains(c))]));
    },
    labels: ref.read(labelUseCasesProvider),
    markReview: ref.read(projectListProvider.notifier).setReviewMarks,
    source: source,
  );
  if (result.imported > 0) ref.recordActivity(project.id, ActivityType.predictionsImported, count: result.imported, detail: source);
  ref.invalidate(reviewLabelsProvider(project.id));
  ref.invalidate(projectSummaryProvider(project.id));
  messenger.showSnackBar(SnackBar(content: Text(l.predict_done(result.imported))));
  return result.imported;
}

class _PlanDialog extends StatefulWidget {
  final String fileName;
  final PredictionPlan plan;
  final Set<String> labeledIds;
  final Project project;

  const _PlanDialog({required this.fileName, required this.plan, required this.labeledIds, required this.project});

  @override
  State<_PlanDialog> createState() => _PlanDialogState();
}

class _PlanDialogState extends State<_PlanDialog> {
  bool _overwrite = false;
  bool _confirmed = false;
  bool _addClasses = true;

  /// 가져올 라벨 앞쪽 몇 장을 그림 위에 겹쳐 미리 보여 줍니다(좌표·클래스 순서가 맞는지 눈으로 확인).
  List<Widget> _samples(PredictionPlan plan) {
    final byId = {for (final d in widget.project.dataInfos) d.id: d};
    final classes = [...widget.project.classes, ...plan.newClasses];
    final picks = [
      for (final e in plan.labels.entries)
        if (byId[e.key] case final info? when isImageData(info)) (info, e.value),
    ].take(3).toList();
    if (picks.isEmpty) return const [];
    return [
      const SizedBox(height: 10),
      SizedBox(
        height: 76,
        child: Row(
          children: [
            for (final (info, label) in picks)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Tooltip(
                  message: info.fileName,
                  child: LabelThumbnail(key: ValueKey('predict-sample-${info.id}'), info: info, label: label, classes: classes, size: 76),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final plan = widget.plan;
    final found = plan.labels.length;
    final skipNew = _addClasses ? const <String>{} : plan.usesNewClasses;
    final existing = plan.labels.keys.where((id) => widget.labeledIds.contains(id) && !skipNew.contains(id)).length;
    final willImport = found - skipNew.length - (_overwrite ? 0 : existing);
    final problems = [for (final n in plan.unmatched.take(5)) '• $n — ${l.predict_notFound}', for (final (n, why) in plan.invalid.take(5)) '• $n — $why'];

    return AppDialog(
      iconData: LucideIcons.fileUp,
      tone: DialogTone.primary,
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
              ..._samples(plan),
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
              CheckboxListTile(
                key: const ValueKey('predict-confirmed'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _confirmed,
                onChanged: (v) => setState(() => _confirmed = v ?? false),
                title: Text(l.prediction_asConfirmed),
              ),
              if (plan.newClasses.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(l.predict_newClasses(plan.newClasses.length), style: theme.textTheme.titleSmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final c in plan.newClasses.take(12))
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: theme.colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(AppTheme.radiusPill)),
                        child: Text(c, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSecondaryContainer)),
                      ),
                    if (plan.newClasses.length > 12) Text('+${plan.newClasses.length - 12}', style: theme.textTheme.labelMedium),
                  ],
                ),
                CheckboxListTile(
                  key: const ValueKey('predict-add-classes'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _addClasses,
                  onChanged: (v) => setState(() => _addClasses = v ?? true),
                  title: Text(l.predict_addClasses),
                  subtitle: _addClasses ? null : Text(l.predict_skipNewClass(plan.usesNewClasses.length)),
                ),
              ],
              const SizedBox(height: 4),
              Text(_confirmed ? l.predict_confirmedKept : l.predict_approvedKept, style: theme.textTheme.bodySmall),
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
          onPressed: willImport > 0 ? () => Navigator.pop(context, (overwrite: _overwrite, asSuggestion: !_confirmed, addClasses: _addClasses)) : null,
          child: Text(l.predict_importCount(willImport)),
        ),
      ],
    );
  }
}

/// 가져오기 파일 선택 창에 보여 줄 확장자
const predictionFileExtensions = ['json', 'jsonl', 'ndjson', 'csv', 'tsv', 'xml', 'txt', 'names', 'yaml', 'yml', 'zip'];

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
      icon: const Icon(LucideIcons.inbox),
      tooltip: '${context.l10n.predict_import} — ${context.l10n.predict_formats}',
      onPressed: () => importPredictions(context, ref, project),
    );
  }
}

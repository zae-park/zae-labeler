// lib/src/features/autolabel/application/auto_label_undo.dart
//
// AI 초벌 한 번을 되돌리기. 실행할 때 항목마다 이전 라벨과 검수 표시를 남겨 두었다가 되돌립니다.
// 그 뒤에 사람이 고쳤거나 확인한 항목은 건드리지 않습니다(사람 작업을 지우지 않게).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/label/label_fingerprint.dart';
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../label/label.dart';
import 'auto_label_runner.dart';

/// 항목 하나에서 AI가 바꾼 것: 이전 라벨(없었으면 null)과 검수 표시, AI가 저장한 라벨의 지문.
class AutoLabelChange {
  final LabelModel? before;
  final ReviewMark? beforeMark;
  final String afterFingerprint;
  const AutoLabelChange({required this.before, required this.beforeMark, required this.afterFingerprint});
}

/// AI 초벌 한 번의 기록.
class AutoLabelRunRecord {
  final String projectId;
  final String source;
  final DateTime at;
  final Map<String, AutoLabelChange> changes;
  const AutoLabelRunRecord({required this.projectId, required this.source, required this.at, required this.changes});
}

class AutoLabelUndoResult {
  final int restored;

  /// 그 뒤에 사람이 고치거나 확인해서 그대로 둔 항목 수
  final int kept;
  const AutoLabelUndoResult(this.restored, this.kept);
}

/// [record]를 되돌립니다. 지금 라벨이 AI가 저장한 그대로이고 확인되지 않은 항목만 이전으로 돌립니다.
Future<AutoLabelUndoResult> undoAutoLabelRun(
  Project project,
  AutoLabelRunRecord record, {
  required LabelUseCases labels,
  required MarkReview markReview,
}) async {
  final current = await labels.loadMap(project.id);
  final paths = {for (final d in project.dataInfos) d.id: d.filePath ?? ''};
  final marks = <String, ReviewMark?>{};
  var restored = 0, kept = 0;
  for (final e in record.changes.entries) {
    final id = e.key, change = e.value;
    final mark = project.review[id];
    final untouched = labelFingerprint(current[id]) == change.afterFingerprint && mark?.status == ReviewStatus.aiSuggested && !mark!.edited;
    if (!untouched) {
      kept++;
      continue;
    }
    await labels.save(
      projectId: project.id,
      dataId: id,
      dataPath: paths[id] ?? '',
      model: change.before ?? LabelModelFactory.createNew(project.mode, dataId: id),
    );
    marks[id] = change.beforeMark;
    restored++;
  }
  if (marks.isNotEmpty) await markReview(project.id, marks);
  return AutoLabelUndoResult(restored, kept);
}

/// 프로젝트마다 마지막 AI 초벌 기록(앱을 켜 둔 동안만). 되돌리면 지웁니다.
class LastAutoLabelRun extends Notifier<Map<String, AutoLabelRunRecord>> {
  @override
  Map<String, AutoLabelRunRecord> build() => const {};

  void remember(AutoLabelRunRecord r) {
    if (r.changes.isEmpty) return;
    state = {...state, r.projectId: r};
  }

  void forget(String projectId) => state = {...state}..remove(projectId);
}

final lastAutoLabelRunProvider = NotifierProvider<LastAutoLabelRun, Map<String, AutoLabelRunRecord>>(LastAutoLabelRun.new);

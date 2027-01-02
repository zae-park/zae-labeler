// lib/src/features/autolabel/application/auto_label_runner.dart
//
// 여러 항목을 차례로(동시에 몇 개씩) Claude에게 묻고 저장합니다.
// 저장한 라벨은 "AI 제안"으로 표시되어 사람이 검수합니다. 사람이 승인한 항목은 건드리지 않습니다.
import 'dart:async';

import '../../../core/models/project/project_model.dart';
import '../../label/label.dart';
import '../../../core/codec/label_codec.dart';
import '../../../core/models/label/label_fingerprint.dart';
import '../data/claude_labeler.dart';
import '../domain/open_models.dart' show aiScoreKey;
import 'auto_label_undo.dart';

typedef LoadFiles = Future<List<AutoLabelFile>> Function(String itemId);
typedef AskLabel = Future<Map<String, dynamic>> Function(List<AutoLabelFile> files);
typedef MarkReview = Future<void> Function(String projectId, Map<String, ReviewMark?> marks);

class AutoLabelProgress {
  final int total;
  final int done;
  final int saved;
  final List<(String itemId, String error)> failed;

  /// 실행을 멈추게 한 오류(키가 틀림, 연결 안 됨 등).
  final String? stopError;

  const AutoLabelProgress({required this.total, this.done = 0, this.saved = 0, this.failed = const [], this.stopError});
}

class AutoLabelRunner {
  final Project project;
  final LoadFiles loadFiles;
  final AskLabel ask;
  final LabelUseCases labels;
  final MarkReview markReview;

  /// 검수 표시에 남길 출처(모델 이름).
  final String source;
  final int concurrency;

  bool _cancelled = false;

  /// 이번 실행에서 저장한 항목마다 이전 라벨과 검수 표시(되돌리기에 씀)
  final changes = <String, AutoLabelChange>{};

  AutoLabelRunRecord get record => AutoLabelRunRecord(projectId: project.id, source: source, at: DateTime.now(), changes: Map.unmodifiable(changes));

  AutoLabelRunner({
    required this.project,
    required this.loadFiles,
    required this.ask,
    required this.labels,
    required this.markReview,
    required this.source,
    this.concurrency = 3,
  });

  void cancel() => _cancelled = true;
  bool get cancelled => _cancelled;

  /// [itemIds]를 라벨링합니다. 진행할 때마다 [onProgress]를 부릅니다.
  Future<AutoLabelProgress> run(List<String> itemIds, {void Function(AutoLabelProgress)? onProgress}) async {
    final codec = LabelCodec(project);
    final paths = {for (final d in project.dataInfos) d.id: d.filePath ?? ''};
    final before = await labels.loadMap(project.id);
    final queue = [
      for (final id in itemIds)
        if (project.review[id]?.status != ReviewStatus.approved) id,
    ];
    var done = 0, saved = 0;
    final failed = <(String, String)>[];
    String? stopError;
    AutoLabelProgress snapshot() => AutoLabelProgress(total: queue.length, done: done, saved: saved, failed: List.unmodifiable(failed), stopError: stopError);

    var next = 0;
    var limit = 1; // 첫 항목이 끝날 때까지는 하나만
    Future<void> worker() async {
      while (!_cancelled && stopError == null && next < queue.length && next < limit) {
        final id = queue[next++];
        try {
          final files = await loadFiles(id);
          final out = await ask(files);
          final model = codec.build(id, out, text: files.length == 1 ? files.single.text : null);
          await labels.save(projectId: project.id, dataId: id, dataPath: paths[id] ?? '', model: model);
          final prev = before[id];
          changes[id] = AutoLabelChange(
            before: prev != null && prev.isLabeled ? prev : null,
            beforeMark: project.review[id],
            afterFingerprint: labelFingerprint(model),
          );
          // 검수자가 "수정 필요"로 돌려보낸 항목은 그 표시(메모)를 지킵니다. AI는 고치기를 도울 뿐, 검수 요청은 그대로 남습니다.
          if (project.review[id]?.status != ReviewStatus.needsFix) {
            final score = out[aiScoreKey];
            await markReview(project.id, {id: ReviewMark(ReviewStatus.aiSuggested, source, false, score is num ? score.round().clamp(0, 100) : null)});
          }
          saved++;
        } on ClaudeError catch (e) {
          if (e.stopsRun) {
            stopError = e.message;
          } else {
            failed.add((id, e.message));
          }
        } on AgentToolError catch (e) {
          failed.add((id, e.message));
        } catch (e) {
          failed.add((id, '$e'));
        }
        done++;
        onProgress?.call(snapshot());
      }
    }

    onProgress?.call(snapshot());
    // 첫 항목은 혼자 보내서, 키가 틀렸으면 요청 하나로 멈춥니다.
    await worker();
    limit = queue.length;
    await Future.wait([for (var i = 0; i < concurrency.clamp(1, 8); i++) worker()]);
    return snapshot();
  }
}

// lib/src/features/autolabel/application/example_check.dart
//
// 전체를 돌리기 전에, 예시로 쓰지 않은 사람 라벨 몇 개에 AI를 먼저 돌려서 얼마나 같은지 봅니다.
// 결과는 저장하지 않습니다.
import '../../../core/codec/label_codec.dart';
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../domain/label_examples.dart';
import 'auto_label_runner.dart';

class ExampleCheckResult {
  final int total;
  final int agreed;

  /// 묻다가 실패한 항목 수(같은지 셀 수 없음)
  final int failed;
  const ExampleCheckResult({required this.total, required this.agreed, this.failed = 0});

  int get compared => total - failed;
}

/// [humans]: 맞춰 볼 사람 라벨(예시에 쓰지 않은 것). 비교할 수 없는 라벨링 종류면 null.
Future<ExampleCheckResult?> checkAgainstHumans({
  required Project project,
  required List<LabelModel> humans,
  required LoadFiles loadFiles,
  required AskLabel ask,
  bool Function()? cancelled,
}) async {
  if (answersAgree(project.mode, const {}, const {}) == null) return null;
  final codec = LabelCodec(project);
  var agreed = 0, failed = 0;
  for (final h in humans) {
    if (cancelled?.call() ?? false) break;
    try {
      final files = await loadFiles(h.dataId);
      final out = await ask(files);
      final ai = codec.build(h.dataId, out, text: files.length == 1 ? files.single.text : null);
      if (answersAgree(project.mode, LabelCodec.toAgent(ai) as Map<String, dynamic>?, LabelCodec.toAgent(h) as Map<String, dynamic>?) == true) agreed++;
    } catch (_) {
      failed++;
    }
  }
  return ExampleCheckResult(total: humans.length, agreed: agreed, failed: failed);
}

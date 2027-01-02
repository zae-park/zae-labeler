// lib/src/features/autolabel/domain/open_models.dart
//
// 모델 탭의 오픈 모델 목록. 앱에는 이 목록만 있고, 가중치는 사용자가 고를 때 브라우저로 받습니다.
// 라이선스가 Apache-2.0·MIT인 모델만 넣습니다(앱이 MIT라 조건이 맞는 것만).
// 모델 결과를 라벨 형식(label_codec)으로 바꾸는 것도 여기 있습니다.
import 'dart:math' as math;

import '../../../core/models/label/label_types.dart';
import '../../../core/models/project/project_model.dart';

/// 모델이 하는 일
enum OpenModelTask {
  /// 클래스 이름으로 이미지 분류(학습 없이)
  zeroShotClassify('zero-shot-image-classification'),

  /// 클래스 이름으로 물체 찾기(박스)
  zeroShotDetect('zero-shot-object-detection'),

  /// 미리 배운 물체(COCO 80종) 찾기. 프로젝트 클래스 이름이 COCO 이름과 같아야 합니다.
  cocoDetect('object-detection'),

  /// 누른 점의 물체 영역 따기(SAM). 라벨링 화면의 AI 선택 도구에서 씁니다.
  pointSegment('sam');

  /// Transformers.js 작업 이름
  final String pipeline;
  const OpenModelTask(this.pipeline);

  bool get detects => this == zeroShotDetect || this == cocoDetect;

  /// 프로젝트 전체에 한꺼번에 적용할 수 있는지(영역 따기는 사람이 누르는 도구)
  bool get batch => this != pointSegment;

  /// 모델 탭에서 묶어 보여 줄 무리
  OpenModelGroup get group => switch (this) {
    zeroShotClassify => OpenModelGroup.classify,
    zeroShotDetect || cocoDetect => OpenModelGroup.box,
    pointSegment => OpenModelGroup.region,
  };
}

/// 모델 탭의 묶음(하는 일 기준)
enum OpenModelGroup { classify, box, region }

/// 묶음 순서: 내 프로젝트에 쓸 수 있는 묶음을 먼저(같으면 원래 순서). 묶음마다 쓸 수 있는 프로젝트 수도 돌려줍니다.
List<(OpenModelGroup, int)> orderedOpenModelGroups(Iterable<LabelingMode> projectModes) {
  final modes = projectModes.toList();
  final groups = [for (final g in OpenModelGroup.values) (g, modes.where((mode) => openModels.any((m) => m.task.group == g && m.supports(mode))).length)];
  return [...groups.where((g) => g.$2 > 0), ...groups.where((g) => g.$2 == 0)];
}

class OpenModel {
  final String id;

  /// Hugging Face 저장소(ONNX 변환본)
  final String repo;
  final String name;
  final OpenModelTask task;

  /// 받을 크기(대략, MB). 받은 뒤에는 실제 크기를 보여 줍니다.
  final int approxMb;
  final String license;

  /// 원래 모델을 만든 곳
  final String origin;

  /// 박스를 남길 최소 점수
  final double threshold;

  const OpenModel({
    required this.id,
    required this.repo,
    required this.name,
    required this.task,
    required this.approxMb,
    required this.license,
    required this.origin,
    this.threshold = 0.5,
    this.recommended = false,
  });

  /// 묶음에서 먼저 써 보기를 권하는 모델(어떤 클래스 이름에도 쓸 수 있고 가벼운 쪽)
  final bool recommended;

  String get pageUrl => 'https://huggingface.co/$repo';

  bool supports(LabelingMode mode) => switch (task) {
    OpenModelTask.zeroShotClassify => mode == LabelingMode.singleClassification || mode == LabelingMode.multiClassification,
    OpenModelTask.zeroShotDetect || OpenModelTask.cocoDetect => mode == LabelingMode.boundingBox,
    OpenModelTask.pointSegment => mode == LabelingMode.singleClassSegmentation || mode == LabelingMode.multiClassSegmentation,
  };
}

const openModels = <OpenModel>[
  OpenModel(
    id: 'clip-b32',
    repo: 'Xenova/clip-vit-base-patch32',
    name: 'CLIP ViT-B/32',
    task: OpenModelTask.zeroShotClassify,
    approxMb: 150,
    license: 'MIT',
    origin: 'OpenAI',
    recommended: true,
  ),
  OpenModel(
    id: 'owlvit-b32',
    repo: 'Xenova/owlvit-base-patch32',
    name: 'OWL-ViT B/32',
    task: OpenModelTask.zeroShotDetect,
    approxMb: 150,
    license: 'Apache-2.0',
    origin: 'Google',
    threshold: 0.1,
    recommended: true,
  ),
  OpenModel(
    id: 'detr-r50',
    repo: 'Xenova/detr-resnet-50',
    name: 'DETR ResNet-50',
    task: OpenModelTask.cocoDetect,
    approxMb: 45,
    license: 'Apache-2.0',
    origin: 'Meta',
    threshold: 0.7,
  ),
  OpenModel(
    id: 'yolos-tiny',
    repo: 'Xenova/yolos-tiny',
    name: 'YOLOS Tiny',
    task: OpenModelTask.cocoDetect,
    approxMb: 10,
    license: 'Apache-2.0',
    origin: 'HUST Vision Lab',
    threshold: 0.7,
  ),
  OpenModel(
    id: 'slimsam',
    repo: 'Xenova/slimsam-77-uniform',
    name: 'SlimSAM',
    task: OpenModelTask.pointSegment,
    approxMb: 15,
    license: 'Apache-2.0',
    origin: 'NUS (SAM: Meta)',
    recommended: true,
  ),
  OpenModel(
    id: 'sam-b',
    repo: 'Xenova/sam-vit-base',
    name: 'SAM ViT-B',
    task: OpenModelTask.pointSegment,
    approxMb: 100,
    license: 'Apache-2.0',
    origin: 'Meta',
  ),
];

/// AI 선택 도구에 쓸 모델: 받아 둔 것 중 정확한 것, 없으면 가벼운 것.
OpenModel pickSegmentModel(bool Function(OpenModel) isReady) {
  final all = openModels.where((m) => m.task == OpenModelTask.pointSegment).toList();
  for (final m in all.reversed) {
    if (isReady(m)) return m;
  }
  return all.first;
}

OpenModel? openModelById(String id) => openModels.where((m) => m.id == id).firstOrNull;

/// 분류 점수 하나
class LocalScore {
  final String label;
  final double score;
  const LocalScore(this.label, this.score);
}

/// 찾은 물체 하나(이미지 크기 대비 0~1)
/// 분류 모델(CLIP)이 본 이미지와 클래스 이름의 특징 벡터(길이 1로 맞춘 값).
class LocalEmbedding {
  final List<double> image;

  /// 클래스 이름 순서대로
  final List<List<double>> texts;
  const LocalEmbedding(this.image, this.texts);
}

class LocalBox {
  final String label;
  final double score;
  final double xmin, ymin, xmax, ymax;
  const LocalBox(this.label, this.score, this.xmin, this.ymin, this.xmax, this.ymax);
}

/// 모델이 결과를 내지 못했을 때(이 항목만 건너뜀)
class LocalModelNoResult implements Exception {
  final String message;
  const LocalModelNoResult(this.message);
  @override
  String toString() => message;
}

/// 분류 결과 → 라벨 형식. 다중 분류는 1등과, 점수가 [multiMin] 이상인 클래스.
/// 초벌 확신을 담는 키(0~100). 라벨 형식에는 쓰이지 않고, 실행기가 읽어 검수 표시에 남깁니다.
const aiScoreKey = 'score';

int _percent(double v) => (v * 100).round().clamp(0, 100);

Map<String, dynamic> classificationToLabel(Project project, List<LocalScore> scores, {double multiMin = 0.3}) {
  final sorted = [...scores.where((s) => project.classes.contains(s.label))]..sort((a, b) => b.score.compareTo(a.score));
  if (sorted.isEmpty) throw const LocalModelNoResult('No class scored.');
  if (project.mode == LabelingMode.multiClassification) {
    return {
      'classes': [
        for (final (i, s) in sorted.indexed)
          if (i == 0 || s.score >= multiMin) s.label,
      ],
      aiScoreKey: _percent(sorted.first.score),
    };
  }
  return {'class': sorted.first.label, aiScoreKey: _percent(sorted.first.score)};
}

/// 상자 이름 → 프로젝트 클래스(대소문자 무시). 없으면 null.
String? projectClassOf(Project project, String label) {
  final l = label.toLowerCase();
  return project.classes.where((c) => c.toLowerCase() == l).firstOrNull;
}

/// 박스 결과 → 라벨 형식. 프로젝트 클래스와 이름이 같은 것만(대소문자 무시) 남깁니다.
/// [minScore]: 클래스별 기준 점수([calibrateThresholds]). 있으면 그보다 낮은 상자는 버립니다.
Map<String, dynamic> boxesToLabel(Project project, List<LocalBox> boxes, {Map<String, double> minScore = const {}}) {
  final out = <Map<String, dynamic>>[];
  double? low;
  for (final b in boxes) {
    final cls = projectClassOf(project, b.label);
    if (cls == null || b.score < (minScore[cls] ?? 0)) continue;
    final x0 = b.xmin.clamp(0.0, 1.0), y0 = b.ymin.clamp(0.0, 1.0);
    final x1 = b.xmax.clamp(0.0, 1.0), y1 = b.ymax.clamp(0.0, 1.0);
    if (x1 - x0 <= 0 || y1 - y0 <= 0) continue;
    out.add({'class': cls, 'x': x0, 'y': y0, 'w': x1 - x0, 'h': y1 - y0});
    low = low == null ? b.score : (b.score < low ? b.score : low);
  }
  if (out.isEmpty) throw const LocalModelNoResult('No matching objects found.');
  // 상자는 가장 자신 없는 상자의 점수로(하나라도 의심스러우면 먼저 봐야 하므로)
  return {'boxes': out, aiScoreKey: _percent(low!)};
}

// ── 이 기기에서 쓸 수 있는지 ────────────────────────────────────────────────

/// 브라우저가 알려 주는 이 기기 정보. 모르는 값은 null(Safari는 메모리를 알려 주지 않음 등).
class LocalDeviceInfo {
  /// WebGPU(그래픽카드)를 쓸 수 있는지
  final bool gpu;

  /// 그래픽카드 제조사·구조(예: "apple", "qualcomm · adreno-7xx")
  final String? gpuName;

  /// 대략의 기기 메모리(GB, 브라우저가 8 이상은 8로 알려 줌)
  final double? memoryGb;

  /// 이 사이트가 더 쓸 수 있는 저장 공간(MB)
  final int? freeMb;

  /// 휴대폰·태블릿
  final bool mobile;

  const LocalDeviceInfo({this.gpu = false, this.gpuName, this.memoryGb, this.freeMb, this.mobile = false});

  LocalDeviceInfo withMobile(bool v) => LocalDeviceInfo(gpu: gpu, gpuName: gpuName, memoryGb: memoryGb, freeMb: freeMb, mobile: v);
}

enum LocalFit { ok, caution, hard }

enum LocalCheckReason {
  /// 받을 저장 공간이 모자람
  noSpace,

  /// 저장 공간이 빠듯함
  lowSpace,

  /// 메모리가 모자랄 수 있음
  lowMemory,

  /// 휴대폰에는 무거움(메모리를 모를 때)
  heavyForPhone,

  /// 그래픽카드 없이 CPU로 돌면 느림
  slowOnCpu,
}

class LocalCheck {
  final LocalFit fit;
  final List<LocalCheckReason> reasons;
  const LocalCheck(this.fit, this.reasons);
}

/// 받을 크기(MB): GPU용 원본 파일은 CPU용(8비트)의 약 4배.
int openModelMb(OpenModel m, {required bool gpu}) => gpu ? m.approxMb * 4 : m.approxMb;

/// 받기 전에 이 기기에서 쓸 만한지 어림합니다(실제로 돌려 보려면 시험 실행).
/// 돌릴 때 메모리는 받는 크기의 약 3배로 봅니다.
LocalCheck checkOpenModel(OpenModel m, LocalDeviceInfo d, {required bool gpu, bool downloaded = false}) {
  final size = openModelMb(m, gpu: gpu);
  final need = size * 3;
  var fit = LocalFit.ok;
  final reasons = <LocalCheckReason>[];
  void flag(LocalFit f, LocalCheckReason r) {
    if (f.index > fit.index) fit = f;
    reasons.add(r);
  }

  if (!downloaded && d.freeMb != null) {
    if (d.freeMb! < size * 1.2) {
      flag(LocalFit.hard, LocalCheckReason.noSpace);
    } else if (d.freeMb! < size * 3) {
      flag(LocalFit.caution, LocalCheckReason.lowSpace);
    }
  }
  if (d.memoryGb != null) {
    final mb = d.memoryGb! * 1024;
    if (need > mb * 0.5) {
      flag(LocalFit.hard, LocalCheckReason.lowMemory);
    } else if (need > mb * 0.25) {
      flag(LocalFit.caution, LocalCheckReason.lowMemory);
    }
  } else if (d.mobile && size >= 80) {
    flag(LocalFit.caution, LocalCheckReason.heavyForPhone);
  }
  // 누를 때마다 기다리는 AI 선택은 CPU에서 큰 모델이 답답합니다(일괄 라벨링은 기다릴 만함).
  if (!gpu && m.task == OpenModelTask.pointSegment && m.approxMb >= 50) flag(LocalFit.caution, LocalCheckReason.slowOnCpu);
  return LocalCheck(fit, reasons);
}

/// 시험 실행 결과: 작은 시험 이미지로 한 번 돌린 시간과 실제로 쓴 장치.
class LocalSelfTest {
  final bool ok;
  final int ms;

  /// 'webgpu' 또는 'wasm'
  final String device;
  final String? error;
  const LocalSelfTest({required this.ok, this.ms = 0, this.device = 'wasm', this.error});
}

/// 예시 이미지들의 특징 벡터를 클래스마다 평균 낸 "기준점"(길이 1). 여러 클래스가 붙은 예시는 그 클래스들 모두에 더합니다.
Map<String, List<double>> classPrototypes(Iterable<(Set<String> classes, List<double> image)> examples) {
  final sum = <String, List<double>>{};
  for (final (classes, v) in examples) {
    for (final c in classes) {
      final acc = sum.putIfAbsent(c, () => List.filled(v.length, 0.0));
      if (acc.length != v.length) continue;
      for (var i = 0; i < v.length; i++) {
        acc[i] += v[i];
      }
    }
  }
  return {for (final e in sum.entries) e.key: _unit(e.value)};
}

List<double> _unit(List<double> v) {
  var n = 0.0;
  for (final x in v) {
    n += x * x;
  }
  n = math.sqrt(n);
  return n == 0 ? v : [for (final x in v) x / n];
}

double _dot(List<double> a, List<double> b) {
  var s = 0.0;
  for (var i = 0; i < math.min(a.length, b.length); i++) {
    s += a[i] * b[i];
  }
  return s;
}

List<double> _softmax(List<double> logits) {
  final m = logits.reduce(math.max);
  final e = [for (final l in logits) math.exp(l - m)];
  final sum = e.fold(0.0, (a, b) => a + b);
  return [for (final x in e) x / sum];
}

/// 클래스 이름 점수와 예시 기준점 점수를 섞은 분류 점수. 기준점이 없는 클래스가 있으면 이름 점수만 씁니다.
/// 이미지끼리의 비슷함은 이름과의 비슷함보다 값의 폭이 넓어 온도를 낮게(50) 잡고, 예시 쪽에 조금 더 무게를 둡니다.
List<LocalScore> blendedScores(List<String> classes, LocalEmbedding e, Map<String, List<double>> prototypes, {double exampleWeight = 0.65}) {
  final img = _unit(e.image);
  final text = _softmax([for (final t in e.texts) 100 * _dot(img, _unit(t))]);
  if (!classes.every(prototypes.containsKey)) return [for (final (i, c) in classes.indexed) LocalScore(c, text[i])];
  final proto = _softmax([for (final c in classes) 50 * _dot(img, prototypes[c]!)]);
  return [for (final (i, c) in classes.indexed) LocalScore(c, (1 - exampleWeight) * text[i] + exampleWeight * proto[i])];
}

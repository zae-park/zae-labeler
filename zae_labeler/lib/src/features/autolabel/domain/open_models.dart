// lib/src/features/autolabel/domain/open_models.dart
//
// 모델 탭의 오픈 모델 목록. 앱에는 이 목록만 있고, 가중치는 사용자가 고를 때 브라우저로 받습니다.
// 라이선스가 Apache-2.0·MIT인 모델만 넣습니다(앱이 MIT라 조건이 맞는 것만).
// 모델 결과를 라벨 형식(label_codec)으로 바꾸는 것도 여기 있습니다.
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
  });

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
Map<String, dynamic> classificationToLabel(Project project, List<LocalScore> scores, {double multiMin = 0.3}) {
  final sorted = [...scores.where((s) => project.classes.contains(s.label))]..sort((a, b) => b.score.compareTo(a.score));
  if (sorted.isEmpty) throw const LocalModelNoResult('No class scored.');
  if (project.mode == LabelingMode.multiClassification) {
    return {
      'classes': [
        for (final (i, s) in sorted.indexed)
          if (i == 0 || s.score >= multiMin) s.label,
      ],
    };
  }
  return {'class': sorted.first.label};
}

/// 박스 결과 → 라벨 형식. 프로젝트 클래스와 이름이 같은 것만(대소문자 무시) 남깁니다.
Map<String, dynamic> boxesToLabel(Project project, List<LocalBox> boxes) {
  final byLower = {for (final c in project.classes) c.toLowerCase(): c};
  final out = <Map<String, dynamic>>[];
  for (final b in boxes) {
    final cls = byLower[b.label.toLowerCase()];
    if (cls == null) continue;
    final x0 = b.xmin.clamp(0.0, 1.0), y0 = b.ymin.clamp(0.0, 1.0);
    final x1 = b.xmax.clamp(0.0, 1.0), y1 = b.ymax.clamp(0.0, 1.0);
    if (x1 - x0 <= 0 || y1 - y0 <= 0) continue;
    out.add({'class': cls, 'x': x0, 'y': y0, 'w': x1 - x0, 'h': y1 - y0});
  }
  if (out.isEmpty) throw const LocalModelNoResult('No matching objects found.');
  return {'boxes': out};
}

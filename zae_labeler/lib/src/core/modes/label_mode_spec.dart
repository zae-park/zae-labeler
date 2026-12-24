// lib/src/core/modes/label_mode_spec.dart
//
// 라벨링 종류마다 다른 도메인 규칙(Strategy)을 한 곳에 모읍니다.
//   - 빈 라벨 만들기, 저장된 JSON 읽기
//   - 완료/경고 판단(프로젝트 클래스와 맞는지)
//   - 클래스별 개수(통계·검수)
//
// 화면(페이지·뷰모델)은 features/label/modes/labeling_mode_registry.dart의 LabelingModeSpec,
// 에이전트 변환·내보내기처럼 기능에 딸린 변환은 각 기능에 있습니다.
// 새 종류를 추가하면 [labelModeSpecOf]의 switch가 빠짐없이 채우도록 컴파일러가 알려 줍니다.
import '../models/label/label_model.dart';
import '../models/project/project_model.dart';

typedef LabelPayloadParser<M> = M Function({required String dataId, String? dataPath, required DateTime labeledAt, required Map<String, dynamic> payload});

/// 통계에서 클래스 개수를 세는 단위.
/// [item]은 항목당 1, 나머지는 한 항목 안에 여러 개(상자·폴리곤 수, 칠한 칸 수).
enum LabelCountUnit { item, box, polygon, cell }

/// 한 라벨링 종류의 도메인 규칙.
class LabelModeSpec<M extends LabelModel> {
  final LabelingMode mode;

  /// 통계에서 개수를 세는 단위
  final LabelCountUnit countUnit;
  final M Function(String dataId, DateTime at) _empty;
  final LabelPayloadParser<M> _parse;

  /// 라벨이 채워져 있을 때(isLabeled) 프로젝트 설정과 맞는지
  final bool Function(M label, Project project) _valid;

  /// 라벨이 채워져 있을 때 클래스별 개수
  final Map<String, int> Function(M label) _counts;

  const LabelModeSpec({
    required this.mode,
    this.countUnit = LabelCountUnit.item,
    required M Function(String dataId, DateTime at) empty,
    required LabelPayloadParser<M> parse,
    required bool Function(M label, Project project) valid,
    required Map<String, int> Function(M label) counts,
  }) : _empty = empty,
       _parse = parse,
       _valid = valid,
       _counts = counts;

  /// 이 종류의 라벨 모델 타입
  Type get modelType => M;

  /// 아직 아무것도 표시하지 않은 라벨
  M createEmpty(String dataId, {DateTime? at}) => _empty(dataId, at ?? DateTime.now());

  /// 저장된 내부 JSON(label_data)에서 라벨 읽기
  M fromPayload({required String dataId, String? dataPath, required DateTime labeledAt, required Map<String, dynamic> payload}) =>
      _parse(dataId: dataId, dataPath: dataPath, labeledAt: labeledAt, payload: payload);

  /// 채워진 라벨이 프로젝트 설정(클래스 등)과 맞는지. 다른 종류의 라벨이면 false.
  bool isValid(LabelModel label, Project project) => label is M && label.isLabeled && _valid(label, project);

  /// 클래스별 개수. 비었거나 다른 종류의 라벨이면 빈 맵.
  Map<String, int> classCounts(LabelModel label) => label is M && label.isLabeled ? _counts(label) : const {};
}

Map<String, int> _countBy<T>(Iterable<T> items, String Function(T) key) {
  final out = <String, int>{};
  for (final i in items) {
    out.update(key(i), (n) => n + 1, ifAbsent: () => 1);
  }
  return out;
}

Map<String, int> _segmentCounts(SegmentationLabelModel m) => {
  for (final s in m.label?.segments.values ?? const <Segment>[])
    if (s.indices.isNotEmpty) s.classLabel: s.indices.length,
};

final _single = LabelModeSpec<SingleClassificationLabelModel>(
  mode: LabelingMode.singleClassification,
  empty: (id, at) => SingleClassificationLabelModel(dataId: id, labeledAt: at, label: null),
  parse: SingleClassificationLabelModel.fromPayloadJson,
  valid: (m, p) => p.classes.contains(m.label),
  counts: (m) => {m.label!: 1},
);

final _multi = LabelModeSpec<MultiClassificationLabelModel>(
  mode: LabelingMode.multiClassification,
  empty: (id, at) => MultiClassificationLabelModel(dataId: id, labeledAt: at, label: null),
  parse: MultiClassificationLabelModel.fromPayloadJson,
  valid: (m, p) => m.label!.every(p.classes.contains),
  counts: (m) => {for (final c in m.label!) c: 1},
);

final _cross = LabelModeSpec<CrossClassificationLabelModel>(
  mode: LabelingMode.crossClassification,
  empty: (id, at) => CrossClassificationLabelModel(dataId: id, labeledAt: at, label: null),
  parse: CrossClassificationLabelModel.fromPayloadJson,
  valid: (m, p) => p.classes.contains(m.label!.relation),
  counts: (m) => {m.label!.relation: 1},
);

// 세그멘테이션: 칠한 칸이 있으면 완료(클래스 확인은 아직 하지 않음)
final _singleSeg = LabelModeSpec<SingleClassSegmentationLabelModel>(
  mode: LabelingMode.singleClassSegmentation,
  countUnit: LabelCountUnit.cell,
  empty: (id, at) => SingleClassSegmentationLabelModel(dataId: id, labeledAt: at, label: null),
  parse: SingleClassSegmentationLabelModel.fromPayloadJson,
  valid: (m, p) => true,
  counts: _segmentCounts,
);

final _multiSeg = LabelModeSpec<MultiClassSegmentationLabelModel>(
  mode: LabelingMode.multiClassSegmentation,
  countUnit: LabelCountUnit.cell,
  empty: (id, at) => MultiClassSegmentationLabelModel(dataId: id, labeledAt: at, label: null),
  parse: MultiClassSegmentationLabelModel.fromPayloadJson,
  valid: (m, p) => true,
  counts: _segmentCounts,
);

// 프로젝트에서 지운 클래스의 표시가 남아 있으면 경고
final _box = LabelModeSpec<BoundingBoxLabelModel>(
  mode: LabelingMode.boundingBox,
  countUnit: LabelCountUnit.box,
  empty: (id, at) => BoundingBoxLabelModel(dataId: id, labeledAt: at, label: const []),
  parse: BoundingBoxLabelModel.fromPayloadJson,
  valid: (m, p) => m.boxes.every((b) => p.classes.contains(b.classLabel)),
  counts: (m) => _countBy(m.boxes, (b) => b.classLabel),
);

final _polygon = LabelModeSpec<PolygonLabelModel>(
  mode: LabelingMode.polygon,
  countUnit: LabelCountUnit.polygon,
  empty: (id, at) => PolygonLabelModel(dataId: id, labeledAt: at, label: const []),
  parse: PolygonLabelModel.fromPayloadJson,
  valid: (m, p) => m.polygons.every((g) => g.isValid && p.classes.contains(g.classLabel)),
  counts: (m) => _countBy(m.polygons.where((g) => g.isValid), (g) => g.classLabel),
);

// 키포인트: 클래스 = 점 이름. 이름마다 그 점이 찍힌 항목 1로 셈(객체 수는 행 요약에서)
final _keypoint = LabelModeSpec<KeypointLabelModel>(
  mode: LabelingMode.keypoint,
  empty: (id, at) => KeypointLabelModel(dataId: id, labeledAt: at, label: const []),
  parse: KeypointLabelModel.fromPayloadJson,
  valid: (m, p) => m.instances.every((i) => i.points.every((k) => p.classes.contains(k.name))),
  counts: (m) => {
    for (final i in m.instances)
      for (final k in i.points) k.name: 1,
  },
);

final _textSpan = LabelModeSpec<TextSpanLabelModel>(
  mode: LabelingMode.textSpan,
  empty: (id, at) => TextSpanLabelModel(dataId: id, labeledAt: at, label: const []),
  parse: TextSpanLabelModel.fromPayloadJson,
  valid: (m, p) => m.spans.every((s) => s.isValid && p.classes.contains(s.classLabel)),
  counts: (m) => _countBy(m.spans, (s) => s.classLabel),
);

final _timeSpan = LabelModeSpec<TimeSpanLabelModel>(
  mode: LabelingMode.timeSeriesSpan,
  empty: (id, at) => TimeSpanLabelModel(dataId: id, labeledAt: at, label: const []),
  parse: TimeSpanLabelModel.fromPayloadJson,
  valid: (m, p) => m.spans.every((s) => s.isValid && p.classes.contains(s.classLabel)),
  counts: (m) => _countBy(m.spans, (s) => s.classLabel),
);

/// 종류 → 도메인 규칙. 종류별 도메인 분기는 여기 한 곳에서만 일어납니다.
LabelModeSpec labelModeSpecOf(LabelingMode mode) => switch (mode) {
  LabelingMode.singleClassification => _single,
  LabelingMode.multiClassification => _multi,
  LabelingMode.crossClassification => _cross,
  LabelingMode.singleClassSegmentation => _singleSeg,
  LabelingMode.multiClassSegmentation => _multiSeg,
  LabelingMode.boundingBox => _box,
  LabelingMode.polygon => _polygon,
  LabelingMode.keypoint => _keypoint,
  LabelingMode.textSpan => _textSpan,
  LabelingMode.timeSeriesSpan => _timeSpan,
};

extension LabelingModeSpecX on LabelingMode {
  /// 이 종류의 도메인 규칙
  LabelModeSpec get spec => labelModeSpecOf(this);
}

extension LabelModelSpecX on LabelModel {
  /// 이 라벨 종류의 도메인 규칙
  LabelModeSpec get spec => labelModeSpecOf(mode);
}

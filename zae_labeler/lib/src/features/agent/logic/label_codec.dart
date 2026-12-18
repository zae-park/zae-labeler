// lib/src/features/agent/logic/label_codec.dart
//
// 밖에서 들어온 라벨(에이전트, 예측 결과 가져오기) ↔ 앱 라벨 모델.
// 형식(모드별):
//   단일 분류   {"class": "cat"}
//   다중 분류   {"classes": ["cat", "dog"]}
//   교차 분류   {"relation": "same"}            (항목 = 데이터 쌍, id는 pairId)
//   바운딩 박스 {"boxes": [{"class", "x", "y", "w", "h"}]}  (이미지 크기 대비 0~1, x·y는 왼쪽 위)
//   폴리곤     {"polygons": [{"class", "points": [[x, y], ...]}]}  (꼭짓점 3개 이상, 0~1)
//   키포인트   {"instances": [{"points": [{"name", "x", "y", "visible"?}]}]}  (name = 프로젝트 클래스, 0~1)
// 클래스는 프로젝트 클래스 목록에 있어야 합니다. 세그멘테이션은 아직 받지 않습니다.
import '../../../core/models/data/data_info.dart';
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../../utils/cross_pairing.dart';

/// 라벨을 받을 수 없을 때(사람·에이전트에게 그대로 보여 줄 문장).
class AgentToolError implements Exception {
  final String message;
  const AgentToolError(this.message);
  @override
  String toString() => message;
}

/// 에이전트에게 알려 주는 라벨 형식(브릿지의 LABEL_FORMATS와 같은 내용).
String agentLabelFormat(LabelingMode mode) => switch (mode) {
  LabelingMode.singleClassification => '{"class": "<one class>"}',
  LabelingMode.multiClassification => '{"classes": ["<class>", ...]}',
  LabelingMode.crossClassification => '{"relation": "<class>"} (the item is a pair of files; the class describes their relation)',
  LabelingMode.boundingBox =>
    '{"boxes": [{"class": "<class>", "x": 0.1, "y": 0.2, "w": 0.3, "h": 0.4}, ...]} — fractions of image width/height, x,y = top-left corner',
  LabelingMode.polygon => '{"polygons": [{"class": "<class>", "points": [[0.1, 0.2], [0.4, 0.2], [0.3, 0.6], ...]}, ...]} — at least 3 points per polygon, fractions of image width/height',
  LabelingMode.keypoint =>
    '{"instances": [{"points": [{"name": "<keypoint name>", "x": 0.5, "y": 0.3}, ...]}, ...]} — one entry per object; the classes are the keypoint names; '
        'leave out points you cannot place, add "visible": false for a point that is hidden but whose position you can infer; fractions of image width/height',
  LabelingMode.singleClassSegmentation || LabelingMode.multiClassSegmentation => 'not supported through the agent yet',
};

bool agentSupportsMode(LabelingMode mode) => switch (mode) {
  LabelingMode.singleClassSegmentation || LabelingMode.multiClassSegmentation => false,
  _ => true,
};

class LabelCodec {
  final Project project;
  final Map<String, DataInfo> infos;

  /// 교차 분류의 쌍(pairId → 쌍)
  final Map<String, CrossDataPair> pairs;

  LabelCodec(this.project)
    : infos = {for (final d in project.dataInfos) d.id: d},
      pairs = project.mode == LabelingMode.crossClassification
          ? {
              for (final c in generateCrossPairs([for (final d in project.dataInfos) d.id])) c.pairId: c,
            }
          : const {};

  /// 이 프로젝트에 있는 항목 id인지(교차 분류는 pairId).
  bool hasItem(String itemId) => project.mode == LabelingMode.crossClassification ? pairs.containsKey(itemId) : infos.containsKey(itemId);

  LabelModel build(String itemId, Map<String, dynamic> j) {
    final p = project;
    final classes = p.classes.toSet();
    String cls(Object? v, String field) {
      if (v is! String || v.isEmpty) throw AgentToolError('"$field" must be a class name.');
      if (!classes.contains(v)) throw AgentToolError('"$v" is not a class of this project. Classes: ${p.classes.join(', ')}');
      return v;
    }

    final now = DateTime.now();
    if (p.mode != LabelingMode.crossClassification && !infos.containsKey(itemId)) throw AgentToolError('No item "$itemId" in this project.');
    final path = infos[itemId]?.filePath;

    switch (p.mode) {
      case LabelingMode.singleClassification:
        return SingleClassificationLabelModel(dataId: itemId, dataPath: path, label: cls(j['class'], 'class'), labeledAt: now);
      case LabelingMode.multiClassification:
        final list = j['classes'];
        if (list is! List || list.isEmpty) throw const AgentToolError('"classes" must be a non-empty list.');
        return MultiClassificationLabelModel(dataId: itemId, dataPath: path, label: {for (final c in list) cls(c, 'classes')}, labeledAt: now);
      case LabelingMode.crossClassification:
        final pair = pairs[itemId] ?? (throw AgentToolError('No pair "$itemId" in this project.'));
        return CrossClassificationLabelModel(
          dataId: itemId,
          label: pair.copyWith(relation: cls(j['relation'], 'relation')),
          labeledAt: now,
        );
      case LabelingMode.boundingBox:
        final list = j['boxes'];
        if (list is! List) throw const AgentToolError('"boxes" must be a list (use [] for an image with nothing to box).');
        final boxes = <BoundingBox>[];
        for (final b in list) {
          if (b is! Map) throw const AgentToolError('Each box must be an object.');
          double n(String k) {
            final v = b[k];
            if (v is! num || !v.isFinite) throw AgentToolError('Box "$k" must be a number between 0 and 1.');
            return v.toDouble();
          }

          final x = n('x'), y = n('y'), w = n('w'), h = n('h');
          if (w <= 0 || h <= 0) throw const AgentToolError('Box w and h must be greater than 0.');
          if (x < -0.01 || y < -0.01 || x + w > 1.01 || y + h > 1.01) {
            throw const AgentToolError('Box coordinates are fractions of the image size (0 to 1); this box is outside the image.');
          }
          boxes.add(BoundingBox.fromCorners(cls(b['class'], 'class'), x, y, x + w, y + h));
        }
        return BoundingBoxLabelModel(dataId: itemId, dataPath: path, label: boxes, labeledAt: now);
      case LabelingMode.polygon:
        final list = j['polygons'];
        if (list is! List) throw const AgentToolError('"polygons" must be a list (use [] for an image with nothing to outline).');
        final polygons = <PolygonShape>[];
        for (final g in list) {
          if (g is! Map) throw const AgentToolError('Each polygon must be an object.');
          final pts = g['points'];
          if (pts is! List || pts.length < PolygonShape.minPoints) throw const AgentToolError('Each polygon needs "points" with at least 3 [x, y] pairs.');
          polygons.add(PolygonShape(classLabel: cls(g['class'], 'class'), points: [for (final p in pts) _point(p)]));
        }
        return PolygonLabelModel(dataId: itemId, dataPath: path, label: polygons, labeledAt: now);
      case LabelingMode.keypoint:
        final list = j['instances'];
        if (list is! List) throw const AgentToolError('"instances" must be a list (use [] when there is no object).');
        final instances = <KeypointInstance>[];
        for (final raw in list) {
          final inst = KeypointInstance.fromJson(raw);
          if (inst == null) throw const AgentToolError('Each instance must be {"points": [{"name", "x", "y"}, ...]}.');
          for (final k in inst.points) {
            cls(k.name, 'name');
            _check(k.x, k.y);
          }
          if (!inst.isEmpty) instances.add(KeypointInstance([for (final k in inst.points) Keypoint.clamped(k.name, k.x, k.y, visible: k.visible)]));
        }
        return KeypointLabelModel(dataId: itemId, dataPath: path, label: instances, labeledAt: now);
      case LabelingMode.singleClassSegmentation || LabelingMode.multiClassSegmentation:
        throw const AgentToolError('Segmentation labels cannot be imported this way yet.');
    }
  }

  static void _check(double x, double y) {
    if (!x.isFinite || !y.isFinite || x < -0.01 || y < -0.01 || x > 1.01 || y > 1.01) {
      throw const AgentToolError('Coordinates are fractions of the image size (0 to 1); this point is outside the image.');
    }
  }

  static NormPoint _point(Object? p) {
    final n = NormPoint.fromJson(p) ?? (throw const AgentToolError('Each point must be [x, y].'));
    _check(n.x, n.y);
    return NormPoint.clamped(n.x, n.y);
  }

  /// 저장된 라벨 → 밖으로 보이는 형식.
  static Object? toAgent(LabelModel? m) {
    if (m == null || !m.isLabeled) return null;
    if (m is SingleClassificationLabelModel) return {'class': m.label};
    if (m is MultiClassificationLabelModel) return {'classes': (m.label ?? const <String>{}).toList()..sort()};
    if (m is CrossClassificationLabelModel) return {'relation': m.label?.relation ?? ''};
    if (m is BoundingBoxLabelModel) {
      return {
        'boxes': [
          for (final b in m.boxes) {'class': b.classLabel, 'x': b.x, 'y': b.y, 'w': b.w, 'h': b.h},
        ],
      };
    }
    if (m is PolygonLabelModel)
      return {
        'polygons': [for (final g in m.polygons) g.toJson()],
      };
    if (m is KeypointLabelModel)
      return {
        'instances': [for (final i in m.instances) i.toJson()],
      };
    return null;
  }
}

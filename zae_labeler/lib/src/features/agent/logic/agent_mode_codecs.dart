// lib/src/features/agent/logic/agent_mode_codecs.dart
//
// 라벨링 종류마다 밖(에이전트·예측 결과) 형식 ↔ 앱 라벨 모델 변환(Strategy).
// 종류를 추가하면 [agentCodecOf]의 switch가 빠짐없이 채우도록 컴파일러가 알려 줍니다.
import '../../../core/models/label/label_model.dart';
import 'label_codec.dart';

/// 한 라벨링 종류의 변환 규칙.
abstract class AgentModeCodec<M extends LabelModel> {
  const AgentModeCodec();

  /// 에이전트에게 알려 주는 형식 설명(브릿지의 LABEL_FORMATS와 같은 내용)
  String get format;

  /// 밖에서 라벨을 받을 수 있는지
  bool get supported => true;

  /// 밖에서 온 JSON → 라벨. 형식이 틀리면 [AgentToolError].
  M build(AgentLabelContext c, Map<String, dynamic> j);

  /// 채워진 라벨 → 밖으로 보이는 형식
  Object? encode(M m);

  /// [m]이 이 종류의 라벨일 때만 변환
  Object? encodeAny(LabelModel m) => m is M ? encode(m) : null;
}

List _list(Map<String, dynamic> j, String key, String hint) {
  final v = j[key];
  if (v is! List) throw AgentToolError('"$key" must be a list ($hint).');
  return v;
}

class _Single extends AgentModeCodec<SingleClassificationLabelModel> {
  const _Single();
  @override
  String get format => '{"class": "<one class>"}';
  @override
  SingleClassificationLabelModel build(AgentLabelContext c, Map<String, dynamic> j) =>
      SingleClassificationLabelModel(dataId: c.itemId, dataPath: c.path, label: c.cls(j['class'], 'class'), labeledAt: c.now);
  @override
  Object? encode(SingleClassificationLabelModel m) => {'class': m.label};
}

class _Multi extends AgentModeCodec<MultiClassificationLabelModel> {
  const _Multi();
  @override
  String get format => '{"classes": ["<class>", ...]}';
  @override
  MultiClassificationLabelModel build(AgentLabelContext c, Map<String, dynamic> j) {
    final list = j['classes'];
    if (list is! List || list.isEmpty) throw const AgentToolError('"classes" must be a non-empty list.');
    return MultiClassificationLabelModel(dataId: c.itemId, dataPath: c.path, label: {for (final v in list) c.cls(v, 'classes')}, labeledAt: c.now);
  }

  @override
  Object? encode(MultiClassificationLabelModel m) => {'classes': (m.label ?? const <String>{}).toList()..sort()};
}

class _Cross extends AgentModeCodec<CrossClassificationLabelModel> {
  const _Cross();
  @override
  String get format => '{"relation": "<class>"} (the item is a pair of files; the class describes their relation)';
  @override
  CrossClassificationLabelModel build(AgentLabelContext c, Map<String, dynamic> j) {
    final pair = c.pair ?? (throw AgentToolError('No pair "${c.itemId}" in this project.'));
    return CrossClassificationLabelModel(
      dataId: c.itemId,
      label: pair.copyWith(relation: c.cls(j['relation'], 'relation')),
      labeledAt: c.now,
    );
  }

  @override
  Object? encode(CrossClassificationLabelModel m) => {'relation': m.label?.relation ?? ''};
}

class _Segmentation<M extends SegmentationLabelModel> extends AgentModeCodec<M> {
  const _Segmentation();
  @override
  String get format => 'not supported through the agent yet';
  @override
  bool get supported => false;
  @override
  M build(AgentLabelContext c, Map<String, dynamic> j) => throw const AgentToolError('Segmentation labels cannot be imported this way yet.');
  @override
  Object? encode(M m) => null;
}

class _Box extends AgentModeCodec<BoundingBoxLabelModel> {
  const _Box();
  @override
  String get format =>
      '{"boxes": [{"class": "<class>", "x": 0.1, "y": 0.2, "w": 0.3, "h": 0.4}, ...]} — fractions of image width/height, x,y = top-left corner';
  @override
  BoundingBoxLabelModel build(AgentLabelContext c, Map<String, dynamic> j) {
    final boxes = <BoundingBox>[];
    for (final b in _list(j, 'boxes', 'use [] for an image with nothing to box')) {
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
      boxes.add(BoundingBox.fromCorners(c.cls(b['class'], 'class'), x, y, x + w, y + h).copyWith(tags: c.tags(b)));
    }
    return BoundingBoxLabelModel(dataId: c.itemId, dataPath: c.path, label: boxes, labeledAt: c.now);
  }

  @override
  Object? encode(BoundingBoxLabelModel m) => {
    'boxes': [
      for (final b in m.boxes) {'class': b.classLabel, 'x': b.x, 'y': b.y, 'w': b.w, 'h': b.h},
    ],
  };
}

class _Polygon extends AgentModeCodec<PolygonLabelModel> {
  const _Polygon();
  @override
  String get format =>
      '{"polygons": [{"class": "<class>", "points": [[0.1, 0.2], [0.4, 0.2], [0.3, 0.6], ...]}, ...]} — at least 3 points per polygon, fractions of image width/height';
  @override
  PolygonLabelModel build(AgentLabelContext c, Map<String, dynamic> j) {
    final polygons = <PolygonShape>[];
    for (final g in _list(j, 'polygons', 'use [] for an image with nothing to outline')) {
      if (g is! Map) throw const AgentToolError('Each polygon must be an object.');
      final pts = g['points'];
      if (pts is! List || pts.length < PolygonShape.minPoints) throw const AgentToolError('Each polygon needs "points" with at least 3 [x, y] pairs.');
      polygons.add(PolygonShape(classLabel: c.cls(g['class'], 'class'), points: [for (final p in pts) c.point(p)], tags: c.tags(g)));
    }
    return PolygonLabelModel(dataId: c.itemId, dataPath: c.path, label: polygons, labeledAt: c.now);
  }

  @override
  Object? encode(PolygonLabelModel m) => {
    'polygons': [for (final g in m.polygons) g.toJson()],
  };
}

class _Keypoint extends AgentModeCodec<KeypointLabelModel> {
  const _Keypoint();
  @override
  String get format =>
      '{"instances": [{"points": [{"name": "<keypoint name>", "x": 0.5, "y": 0.3}, ...]}, ...]} — one entry per object; the classes are the keypoint names; '
      'leave out points you cannot place, add "visible": false for a point that is hidden but whose position you can infer; fractions of image width/height';
  @override
  KeypointLabelModel build(AgentLabelContext c, Map<String, dynamic> j) {
    final instances = <KeypointInstance>[];
    for (final raw in _list(j, 'instances', 'use [] when there is no object')) {
      final inst = KeypointInstance.fromJson(raw);
      if (inst == null) throw const AgentToolError('Each instance must be {"points": [{"name", "x", "y"}, ...]}.');
      for (final k in inst.points) {
        c.cls(k.name, 'name');
        AgentLabelContext.check(k.x, k.y);
      }
      if (!inst.isEmpty) instances.add(KeypointInstance([for (final k in inst.points) Keypoint.clamped(k.name, k.x, k.y, visible: k.visible)]));
    }
    return KeypointLabelModel(dataId: c.itemId, dataPath: c.path, label: instances, labeledAt: c.now);
  }

  @override
  Object? encode(KeypointLabelModel m) => {
    'instances': [for (final i in m.instances) i.toJson()],
  };
}

class _TextSpan extends AgentModeCodec<TextSpanLabelModel> {
  const _TextSpan();
  @override
  String get format =>
      '{"spans": [{"class": "<class>", "text": "<exact words from the document>"}, ...]} — one entry per mention; "text" must be copied exactly from the document. '
      'If the same words appear more than once, add "occurrence": n (1 = first). You may give "start"/"end" character offsets (end exclusive) instead of "text". Use [] when there is nothing to tag';
  @override
  TextSpanLabelModel build(AgentLabelContext c, Map<String, dynamic> j) {
    var spans = <EntitySpan>[];
    for (final raw in _list(j, 'spans', 'use [] when there is nothing to tag')) {
      if (raw is! Map) throw const AgentToolError('Each span must be an object.');
      spans = putSpan(spans, _span(raw, c.cls(raw['class'] ?? raw['label'], 'class'), c.text).copyWith(tags: c.tags(raw)));
    }
    return TextSpanLabelModel(dataId: c.itemId, dataPath: c.path, label: spans, labeledAt: c.now);
  }

  @override
  Object? encode(TextSpanLabelModel m) => {
    'spans': [for (final s in m.spans) s.toJson()],
  };

  /// 구간 하나: "text"(+occurrence)로 위치를 찾거나, "start"/"end"를 씁니다.
  static EntitySpan _span(Map raw, String cls, String? doc) {
    final words = raw['text'];
    final s = raw['start'], e = raw['end'];
    if (s is num && e is num) {
      final start = s.toInt(), end = e.toInt();
      if (start < 0 || end <= start) throw const AgentToolError('Span "start" must be ≥ 0 and "end" greater than "start".');
      if (doc != null) {
        if (end > doc.length) throw AgentToolError('Span $start-$end is past the end of the text (${doc.length} characters).');
        final actual = doc.substring(start, end);
        // 위치와 글자가 어긋나면 글자를 믿고 다시 찾습니다.
        if (words is String && words.isNotEmpty && actual != words) return _find(doc, words, cls, raw['occurrence']);
        return EntitySpan(start: start, end: end, classLabel: cls, text: actual);
      }
      return EntitySpan(start: start, end: end, classLabel: cls, text: words is String ? words : '');
    }
    if (words is! String || words.trim().isEmpty) throw const AgentToolError('Each span needs "text" (exact words) or "start"/"end".');
    if (doc == null) throw const AgentToolError('Give "start"/"end" character offsets for each span.');
    return _find(doc, words, cls, raw['occurrence']);
  }

  static EntitySpan _find(String doc, String words, String cls, Object? occurrence) {
    final n = occurrence is num ? occurrence.toInt() : 1;
    if (n < 1) throw const AgentToolError('"occurrence" starts at 1.');
    var at = -1;
    for (var i = 0; i < n; i++) {
      at = doc.indexOf(words, at + 1);
      if (at < 0) break;
    }
    if (at < 0) {
      final count = words.allMatches(doc).length;
      throw AgentToolError(
        count == 0 ? '"$words" does not appear in the text; copy the words exactly.' : '"$words" appears only $count time(s); occurrence $n does not exist.',
      );
    }
    return EntitySpan(start: at, end: at + words.length, classLabel: cls, text: words);
  }
}

class _TimeSpan extends AgentModeCodec<TimeSpanLabelModel> {
  const _TimeSpan();
  @override
  String get format =>
      '{"spans": [{"class": "<class>", "start": 0, "end": 10}, ...]} — sample indices of the series (end exclusive, 0 = first value). Use [] when there is nothing to tag';
  @override
  TimeSpanLabelModel build(AgentLabelContext c, Map<String, dynamic> j) {
    var spans = <TimeSpan>[];
    for (final raw in _list(j, 'spans', 'use [] when there is nothing to tag')) {
      if (raw is! Map) throw const AgentToolError('Each span must be an object.');
      final s = raw['start'], e = raw['end'];
      if (s is! num || e is! num || s < 0 || e <= s) {
        throw const AgentToolError('Each span needs "start" ≥ 0 and "end" greater than "start" (sample indices).');
      }
      spans = putTimeSpan(spans, TimeSpan(start: s.toInt(), end: e.toInt(), classLabel: c.cls(raw['class'] ?? raw['label'], 'class'), tags: c.tags(raw)));
    }
    return TimeSpanLabelModel(dataId: c.itemId, dataPath: c.path, label: spans, labeledAt: c.now);
  }

  @override
  Object? encode(TimeSpanLabelModel m) => {
    'spans': [for (final s in m.spans) s.toJson()],
  };
}

/// 종류 → 변환 규칙. 에이전트 변환의 종류별 분기는 여기 한 곳에서만 일어납니다.
AgentModeCodec agentCodecOf(LabelingMode mode) => switch (mode) {
  LabelingMode.singleClassification => const _Single(),
  LabelingMode.multiClassification => const _Multi(),
  LabelingMode.crossClassification => const _Cross(),
  LabelingMode.singleClassSegmentation => const _Segmentation<SingleClassSegmentationLabelModel>(),
  LabelingMode.multiClassSegmentation => const _Segmentation<MultiClassSegmentationLabelModel>(),
  LabelingMode.boundingBox => const _Box(),
  LabelingMode.polygon => const _Polygon(),
  LabelingMode.keypoint => const _Keypoint(),
  LabelingMode.textSpan => const _TextSpan(),
  LabelingMode.timeSeriesSpan => const _TimeSpan(),
};

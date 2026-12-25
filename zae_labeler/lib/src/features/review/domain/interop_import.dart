// lib/src/features/review/domain/interop_import.dart
//
// 다른 라벨링 도구의 결과 가져오기: YOLO(.txt 여러 개 + 클래스 이름), Pascal VOC XML, Label Studio JSON, 그리고 이것들을 묶은 ZIP.
part of 'prediction_import.dart';

/// 고른 파일들(ZIP 포함)을 읽어 가져올 라벨을 만듭니다. 파일 하나가 틀리면 그 파일만 "형식 오류"로 남깁니다(파일이 하나뿐이면 예외).
PredictionPlan parsePredictionFiles(Project project, List<(String, Uint8List)> files) {
  if (!agentSupportsMode(project.mode)) throw const PredictionFormatException('Segmentation predictions cannot be imported yet.');
  final entries = <(String, Uint8List)>[];
  for (final (name, bytes) in files) {
    if (!isZipName(name)) {
      entries.add((name, bytes));
      continue;
    }
    try {
      entries.addAll([for (final e in expandZip(bytes, accept: _importable)) (e.path, e.bytes)]);
    } on FormatException {
      throw const PredictionFormatException('Could not read the ZIP file.');
    }
  }
  if (entries.isEmpty) throw const PredictionFormatException('No label files found.');

  final builder = _PlanBuilder(project);
  final yolo = <(String, String)>[];
  final classNames = <String>[], keypointNames = <String>[];
  final others = <(String, String)>[];
  for (final (path, bytes) in entries) {
    final text = _decode(bytes);
    final name = path.split('/').last.toLowerCase();
    if (name == 'keypoints.txt') {
      keypointNames.addAll(_lines(text));
    } else if (name == 'classes.txt' || name.endsWith('.names')) {
      classNames.addAll(_lines(text));
    } else if (name.endsWith('.yaml') || name.endsWith('.yml')) {
      if (classNames.isEmpty) classNames.addAll(_yamlNames(text));
    } else if (name.endsWith('.txt')) {
      if (!const ['readme.txt', 'license.txt', 'labels.txt'].contains(name)) yolo.add((path, text));
    } else {
      others.add((path, text));
    }
  }
  for (final (path, text) in others) {
    try {
      _parseInto(builder, path, text);
    } on PredictionFormatException catch (e) {
      if (entries.length == 1) rethrow;
      builder.invalid.add((path, e.message));
    }
  }
  if (yolo.isNotEmpty) {
    builder.format = PredictionFormat.yolo;
    _readYolo(builder, yolo, classNames, keypointNames);
  }
  return builder.build();
}

bool _importable(String name) {
  final n = name.toLowerCase();
  return const ['.json', '.jsonl', '.ndjson', '.csv', '.tsv', '.xml', '.txt', '.names', '.yaml', '.yml'].any(n.endsWith);
}

String _decode(Uint8List b) {
  final t = utf8.decode(b, allowMalformed: true);
  return t.startsWith('\uFEFF') ? t.substring(1) : t;
}

List<String> _lines(String text) => [
  for (final l in const LineSplitter().convert(text))
    if (l.trim().isNotEmpty) l.trim(),
];

/// data.yaml의 `names`: `[a, b]` 한 줄 목록, `- a` 목록, `0: a` 맵 모두 받습니다.
List<String> _yamlNames(String text) {
  String unq(String s) {
    final t = s.trim();
    return t.length >= 2 && (t[0] == '"' || t[0] == "'") && t[t.length - 1] == t[0] ? t.substring(1, t.length - 1) : t;
  }

  final lines = const LineSplitter().convert(text);
  for (var i = 0; i < lines.length; i++) {
    final m = RegExp(r'^names\s*:\s*(.*)$').firstMatch(lines[i]);
    if (m == null) continue;
    final rest = m.group(1)!.trim();
    if (rest.startsWith('[')) {
      final inner = rest.substring(1, rest.contains(']') ? rest.lastIndexOf(']') : rest.length);
      return [
        for (final p in inner.split(','))
          if (unq(p).isNotEmpty) unq(p),
      ];
    }
    final byIndex = <int, String>{};
    final listed = <String>[];
    for (var j = i + 1; j < lines.length; j++) {
      final l = lines[j];
      if (l.trim().isEmpty || l.trimLeft().startsWith('#')) continue;
      if (!l.startsWith(' ') && !l.startsWith('\t') && !l.startsWith('-')) break;
      final t = l.trim();
      if (t.startsWith('-')) {
        listed.add(unq(t.substring(1)));
      } else if (RegExp(r'^(\d+)\s*:\s*(.+)$').firstMatch(t) case final kv?) {
        byIndex[int.parse(kv.group(1)!)] = unq(kv.group(2)!);
      }
    }
    if (listed.isNotEmpty) return listed;
    if (byIndex.isEmpty) return const [];
    final n = byIndex.keys.reduce((a, b) => a > b ? a : b) + 1;
    return [for (var k = 0; k < n; k++) byIndex[k] ?? '$k'];
  }
  return const [];
}

// ─────────────────────────────────────────────────────────────────────────────
// YOLO: 줄마다 `클래스번호 ...`(0~1 비율). 상자 `cx cy w h`, 세그 `x1 y1 x2 y2 ...`, 포즈 `cx cy w h px py [v] ...`
// ─────────────────────────────────────────────────────────────────────────────

void _readYolo(_PlanBuilder b, List<(String, String)> files, List<String> classNames, List<String> keypointNames) {
  final mode = b.project.mode;
  if (mode != LabelingMode.boundingBox && mode != LabelingMode.polygon && mode != LabelingMode.keypoint) {
    throw const PredictionFormatException('YOLO files can be imported into bounding box, polygon and keypoint projects only.');
  }
  String className(int i) => i >= 0 && i < classNames.length ? classNames[i] : (i >= 0 && i < b.project.classes.length ? b.project.classes[i] : '$i');
  final kpNames = keypointNames.isNotEmpty ? keypointNames : b.project.classes;

  for (final (path, text) in files) {
    final id = b.dataIdByStem(path);
    if (id == null) {
      b.unmatched.add(path);
      continue;
    }
    final boxes = <Map<String, dynamic>>[], polygons = <Map<String, dynamic>>[], instances = <Map<String, dynamic>>[];
    var bad = false;
    for (final line in _lines(text)) {
      final nums = [for (final t in line.split(RegExp(r'\s+'))) double.tryParse(t)];
      if (nums.length < 5 || nums.any((n) => n == null)) {
        bad = true;
        continue;
      }
      final v = nums.cast<double>();
      final cls = className(v[0].round());
      final rest = v.sublist(1);
      switch (mode) {
        case LabelingMode.boundingBox:
          final (cx, cy, w, h) = rest.length == 4 || rest.length == 5 ? (rest[0], rest[1], rest[2], rest[3]) : _boundsOf(rest);
          boxes.add({'class': cls, 'x': cx - w / 2, 'y': cy - h / 2, 'w': w, 'h': h});
        case LabelingMode.polygon:
          if (rest.length == 4) {
            final (cx, cy, w, h) = (rest[0], rest[1], rest[2], rest[3]);
            polygons.add({
              'class': cls,
              'points': [
                [cx - w / 2, cy - h / 2],
                [cx + w / 2, cy - h / 2],
                [cx + w / 2, cy + h / 2],
                [cx - w / 2, cy + h / 2],
              ],
            });
          } else {
            polygons.add({
              'class': cls,
              'points': [
                for (var i = 0; i + 1 < rest.length; i += 2) [rest[i], rest[i + 1]],
              ],
            });
          }
        default: // keypoint
          final kps = rest.length > 4 ? rest.sublist(4) : const <double>[];
          final dims = kpNames.isNotEmpty && kps.length == kpNames.length * 3
              ? 3
              : kpNames.isNotEmpty && kps.length == kpNames.length * 2
              ? 2
              : (kps.length % 3 == 0 ? 3 : 2);
          final pts = <Map<String, dynamic>>[];
          for (var i = 0; (i + 1) * dims <= kps.length; i++) {
            final vis = dims == 3 ? kps[i * dims + 2] : 2.0;
            if (vis <= 0) continue;
            pts.add({'name': i < kpNames.length ? kpNames[i] : '${i + 1}', 'x': kps[i * dims], 'y': kps[i * dims + 1], 'visible': vis >= 2});
          }
          if (pts.isNotEmpty) instances.add({'points': pts});
      }
    }
    if (bad && boxes.isEmpty && polygons.isEmpty && instances.isEmpty) {
      b.invalid.add((path, 'not a YOLO label file'));
      continue;
    }
    b.addObject({
      'item_id': id,
      if (mode == LabelingMode.boundingBox) 'boxes': boxes,
      if (mode == LabelingMode.polygon) 'polygons': polygons,
      if (mode == LabelingMode.keypoint) 'instances': instances,
    }, path);
  }
}

/// 점 목록 [x1, y1, x2, y2, ...]을 감싸는 상자 (cx, cy, w, h)
(double, double, double, double) _boundsOf(List<double> xy) {
  var l = 1.0, t = 1.0, r = 0.0, bt = 0.0;
  for (var i = 0; i + 1 < xy.length; i += 2) {
    l = xy[i] < l ? xy[i] : l;
    r = xy[i] > r ? xy[i] : r;
    t = xy[i + 1] < t ? xy[i + 1] : t;
    bt = xy[i + 1] > bt ? xy[i + 1] : bt;
  }
  if (r < l || bt < t) return (0, 0, 0, 0);
  return ((l + r) / 2, (t + bt) / 2, r - l, bt - t);
}

// ─────────────────────────────────────────────────────────────────────────────
// Pascal VOC XML
// ─────────────────────────────────────────────────────────────────────────────

void _readVoc(_PlanBuilder b, String text, String fileName) {
  if (!text.contains('<annotation')) throw const PredictionFormatException('Not a Pascal VOC XML file.');
  if (b.project.mode != LabelingMode.boundingBox) throw const PredictionFormatException('Pascal VOC files can be imported into bounding box projects only.');
  String? tag(String src, String name) => RegExp('<$name>\\s*([^<]*?)\\s*</$name>').firstMatch(src)?.group(1);
  double? num(String src, String name) => double.tryParse(tag(src, name) ?? '');
  String unxml(String s) => s.replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll('&quot;', '"').replaceAll('&apos;', "'").replaceAll('&amp;', '&');

  final file = tag(text, 'filename');
  final size = RegExp(r'<size>([\s\S]*?)</size>').firstMatch(text)?.group(1) ?? '';
  final width = num(size, 'width') ?? 0, height = num(size, 'height') ?? 0;
  final boxes = <Map<String, dynamic>>[];
  for (final m in RegExp(r'<object>([\s\S]*?)</object>').allMatches(text)) {
    final o = m.group(1)!;
    final bb = RegExp(r'<bndbox>([\s\S]*?)</bndbox>').firstMatch(o)?.group(1);
    final name = tag(o, 'name');
    if (bb == null || name == null) continue;
    final x1 = num(bb, 'xmin'), y1 = num(bb, 'ymin'), x2 = num(bb, 'xmax'), y2 = num(bb, 'ymax');
    if (x1 == null || y1 == null || x2 == null || y2 == null) continue;
    boxes.add(
      width > 0 && height > 0
          ? {'class': unxml(name), 'x': x1 / width, 'y': y1 / height, 'w': (x2 - x1) / width, 'h': (y2 - y1) / height}
          : {
              'class': unxml(name),
              'bbox': [x1, y1, x2 - x1, y2 - y1],
            },
    );
  }
  final shown = file == null ? fileName : unxml(file);
  final id = (file == null ? null : b.itemIdOf(unxml(file))) ?? b.dataIdByStem(fileName);
  if (id == null) {
    b.unmatched.add(shown);
    return;
  }
  b.addObject({'item_id': id, 'boxes': boxes}, shown);
}

// ─────────────────────────────────────────────────────────────────────────────
// Label Studio JSON 내보내기: [{"data": {...}, "annotations": [{"result": [...]}], "predictions": [...]}]
// ─────────────────────────────────────────────────────────────────────────────

bool _isLabelStudio(Object? j) =>
    j is List && j.isNotEmpty && j.every((t) => t is Map && t['data'] is Map) && j.any((t) => (t as Map)['annotations'] is List || t['predictions'] is List);

void _readLabelStudio(_PlanBuilder b, List<dynamic> tasks) {
  final mode = b.project.mode;
  for (var i = 0; i < tasks.length; i++) {
    final t = tasks[i] as Map;
    final data = t['data'] as Map;
    final candidates = <String>[
      for (final k in const ['file_name', 'image', 'img', 'file', 'audio', 'url'])
        if (data[k] case final String v) v,
      if (t['file_upload'] case final String v) v,
    ];
    String? id;
    String shown = candidates.firstOrNull ?? '#${i + 1}';
    for (final c in candidates) {
      final base = c.split('/').last;
      // Label Studio가 올린 파일 이름 앞에 붙이는 "1a2b3c4d-"를 뗀 이름도 봅니다.
      id = b.itemIdOf(c) ?? b.itemIdOf(base) ?? b.itemIdOf(base.replaceFirst(RegExp(r'^[0-9a-f]{8}-'), ''));
      if (id != null) {
        shown = c;
        break;
      }
    }
    if (id == null) {
      b.unmatched.add(shown);
      continue;
    }
    final result = _lsResult(t);
    if (result == null) continue;
    final values = [
      for (final r in result)
        if (r is Map && r['value'] is Map) (r['type'], r['value'] as Map),
    ];
    double pc(Object? v) => (v is num ? v.toDouble() : 0) / 100;
    String? first(Object? l) => l is List && l.isNotEmpty ? '${l.first}' : null;
    final choices = [
      for (final (type, v) in values)
        if (type == 'choices' && v['choices'] is List) ...[for (final c in v['choices'] as List) '$c'],
    ];
    final o = <String, dynamic>{'item_id': id};
    switch (mode) {
      case LabelingMode.singleClassification:
        if (choices.isEmpty) continue;
        o['class'] = choices.first;
      case LabelingMode.multiClassification:
        o['classes'] = choices;
      case LabelingMode.boundingBox:
        o['boxes'] = [
          for (final (type, v) in values)
            if (type == 'rectanglelabels') {'class': first(v['rectanglelabels']), 'x': pc(v['x']), 'y': pc(v['y']), 'w': pc(v['width']), 'h': pc(v['height'])},
        ];
      case LabelingMode.polygon:
        o['polygons'] = [
          for (final (type, v) in values)
            if (type == 'polygonlabels' && v['points'] is List)
              {
                'class': first(v['polygonlabels']),
                'points': [
                  for (final p in v['points'] as List)
                    if (p is List && p.length >= 2) [pc(p[0]), pc(p[1])],
                ],
              },
        ];
      case LabelingMode.keypoint:
        final pts = [
          for (final (type, v) in values)
            if (type == 'keypointlabels') {'name': first(v['keypointlabels']), 'x': pc(v['x']), 'y': pc(v['y'])},
        ];
        o['instances'] = [
          if (pts.isNotEmpty) {'points': pts},
        ];
      case LabelingMode.textSpan:
        o['spans'] = [
          for (final (type, v) in values)
            if (type == 'labels') {'class': first(v['labels']), 'start': v['start'], 'end': v['end'], 'text': v['text']},
        ];
      case LabelingMode.timeSeriesSpan:
        o['spans'] = [
          for (final (type, v) in values)
            if (type == 'timeserieslabels') {'class': first(v['timeserieslabels']), 'start': v['start'], 'end': v['end']},
        ];
      default:
        throw const PredictionFormatException('This Label Studio file does not match the project labeling type.');
    }
    b.addObject(o, shown);
  }
}

/// 사람이 한 마지막 주석(취소한 것 제외), 없으면 첫 예측의 result.
List<dynamic>? _lsResult(Map t) {
  final anns = t['annotations'];
  if (anns is List) {
    for (final a in anns.reversed) {
      if (a is Map && a['was_cancelled'] != true && a['result'] is List) return a['result'] as List;
    }
  }
  final preds = t['predictions'];
  if (preds is List) {
    for (final p in preds) {
      if (p is Map && p['result'] is List) return p['result'] as List;
    }
  }
  return null;
}

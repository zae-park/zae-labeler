// lib/src/features/review/domain/prediction_import.dart
//
// 다른 모델이 만든 예측 결과를 라벨로 가져옵니다. 가져온 라벨은 "AI 제안"으로 표시해 사람이 검수합니다.
//
// 받는 형식(파일 이름이나 항목 id로 데이터와 맞춥니다):
//   JSON  [{"file": "cat_01.jpg", "class": "cat"}, ...]           (또는 {"predictions": [...]})
//         [{"file": "a.jpg", "label": {"classes": ["cat", "dog"]}}, ...]
//         [{"file": "a.jpg", "boxes": [{"class": "cat", "x": .1, "y": .2, "w": .3, "h": .4}]}]
//         [{"source": "a.jpg", "target": "b.jpg", "relation": "same"}]   (교차 분류)
//   JSONL 한 줄에 위 객체 하나
//   CSV   file,class   /  file,classes("cat;dog")  /  file,class,x,y,w,h (상자 하나에 한 줄)
//   COCO  {"images", "annotations", "categories"} — 바운딩 박스·폴리곤(segmentation)·키포인트 프로젝트(픽셀 좌표를 이미지 크기로 나눔)
//   YOLO  이미지마다 .txt(상자·YOLO-seg·YOLO-pose) + classes.txt / obj.names / data.yaml — 여러 파일이나 ZIP으로
//   VOC   Pascal VOC XML(이미지마다 하나)
//   Label Studio JSON 내보내기(작업 목록)
//   ZIP   위 파일들을 묶은 것
import 'dart:convert';
import 'dart:typed_data';

import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../../core/codec/label_codec.dart';
import '../../label/label.dart';
import '../../datasource/datasource.dart' show expandZip, isZipName;

part 'interop_import.dart';

enum PredictionFormat { json, jsonl, csv, coco, yolo, voc, labelStudio }

/// 가져오기 전에 보여 줄 결과.
class PredictionPlan {
  final PredictionFormat format;

  /// 항목 id → 만든 라벨
  final Map<String, LabelModel> labels;

  /// 데이터에서 찾지 못한 이름
  final List<String> unmatched;

  /// 형식이 틀린 예측 (이름, 이유)
  final List<(String, String)> invalid;

  /// 프로젝트에 없는 클래스(처음 나온 순서). 가져오면서 프로젝트 클래스에 더할 수 있습니다.
  final List<String> newClasses;

  /// [newClasses]를 쓰는 항목 id(클래스를 더하지 않으면 이 항목들은 건너뜀)
  final Set<String> usesNewClasses;

  const PredictionPlan({
    required this.format,
    required this.labels,
    this.unmatched = const [],
    this.invalid = const [],
    this.newClasses = const [],
    this.usesNewClasses = const {},
  });
}

class PredictionFormatException implements Exception {
  final String message;
  const PredictionFormatException(this.message);
  @override
  String toString() => message;
}

/// 파일 내용을 읽어 가져올 라벨을 만듭니다. 형식을 알 수 없으면 [PredictionFormatException].
PredictionPlan parsePredictions(Project project, String fileName, String content) {
  if (!agentSupportsMode(project.mode)) throw const PredictionFormatException('Segmentation predictions cannot be imported yet.');
  final text = content.startsWith('\uFEFF') ? content.substring(1) : content;
  final builder = _PlanBuilder(project);
  _parseInto(builder, fileName, text);
  return builder.build();
}

void _parseInto(_PlanBuilder builder, String fileName, String text) {
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.xml')) {
    builder.format = PredictionFormat.voc;
    _readVoc(builder, text, fileName);
    return;
  }
  if (lower.endsWith('.csv') || lower.endsWith('.tsv')) {
    builder.format = PredictionFormat.csv;
    _readCsv(builder, text, delimiter: lower.endsWith('.tsv') ? '\t' : ',');
    return;
  }
  if (lower.endsWith('.jsonl') || lower.endsWith('.ndjson')) {
    builder.format = PredictionFormat.jsonl;
    var line = 0;
    for (final raw in const LineSplitter().convert(text)) {
      line++;
      if (raw.trim().isEmpty) continue;
      final Object? o;
      try {
        o = jsonDecode(raw);
      } catch (_) {
        builder.invalid.add(('line $line', 'not JSON'));
        continue;
      }
      builder.addObject(o, 'line $line');
    }
    return;
  }

  final Object? json;
  try {
    json = jsonDecode(text);
  } catch (_) {
    throw const PredictionFormatException('The file is not JSON, JSONL or CSV.');
  }
  if (json is Map && json['images'] is List && json['annotations'] is List) {
    builder.format = PredictionFormat.coco;
    _readCoco(builder, json);
    return;
  }
  if (_isLabelStudio(json)) {
    builder.format = PredictionFormat.labelStudio;
    _readLabelStudio(builder, json as List);
    return;
  }
  builder.format = PredictionFormat.json;
  final list = json is List ? json : (json is Map ? (json['predictions'] ?? json['labels'] ?? json['items']) : null);
  if (list is List) {
    for (var i = 0; i < list.length; i++) {
      builder.addObject(list[i], '#${i + 1}');
    }
  } else if (json is Map) {
    // {"cat_01.jpg": "cat", "cat_02.jpg": {"classes": [...]}} 처럼 이름 → 라벨
    for (final e in json.entries) {
      builder.addLabel('${e.key}', e.value, '${e.key}');
    }
  } else {
    throw const PredictionFormatException('Expected a list of predictions.');
  }
}

class _PlanBuilder {
  final Project project;
  LabelCodec codec;
  final newClasses = <String>[];
  final usesNewClasses = <String>{};
  PredictionFormat format = PredictionFormat.json;
  final labels = <String, LabelModel>{};
  final unmatched = <String>[];
  final invalid = <(String, String)>[];

  /// 이름(전체 경로·파일 이름, 소문자) → dataId
  final Map<String, String> _byName = {};

  /// 확장자를 뺀 파일 이름(소문자) → dataId (YOLO·VOC 라벨 파일 이름 맞추기)
  final Map<String, String> _byStem = {};

  _PlanBuilder(this.project) : codec = LabelCodec(project) {
    for (final d in project.dataInfos) {
      _byName[d.fileName.toLowerCase()] = d.id;
      _byName.putIfAbsent(_base(d.fileName), () => d.id);
      final path = d.filePath;
      if (path != null && path.isNotEmpty) _byName.putIfAbsent(_base(path), () => d.id);
      _byStem.putIfAbsent(_stemOf(d.fileName), () => d.id);
    }
  }

  static String _stemOf(String s) {
    final b = _base(s);
    final i = b.lastIndexOf('.');
    return i > 0 ? b.substring(0, i) : b;
  }

  /// 확장자를 뺀 이름으로 찾기
  String? dataIdByStem(String name) => _byStem[_stemOf(name)];

  static String _base(String s) => s.split(RegExp(r'[\\/]')).last.split('?').first.toLowerCase();

  String? _dataId(String key) {
    if (project.dataInfos.any((d) => d.id == key)) return key;
    return _byName[key.toLowerCase()] ?? _byName[_base(key)];
  }

  /// 이름(또는 id) → 항목 id. 교차 분류는 "a ↔ b" / pairId.
  String? itemIdOf(String key) {
    if (project.mode != LabelingMode.crossClassification) return _dataId(key);
    if (codec.hasItem(key)) return key;
    final parts = key.split(RegExp(r'\s*(↔|<->|\|)\s*'));
    return parts.length == 2 ? pairIdOf(parts[0], parts[1]) : null;
  }

  String? pairIdOf(String a, String b) {
    final s = _dataId(a), t = _dataId(b);
    if (s == null || t == null) return null;
    for (final id in [CrossDataPair.idFor(s, t), CrossDataPair.idFor(t, s)]) {
      if (codec.hasItem(id)) return id;
    }
    return null;
  }

  static const _keyFields = ['item_id', 'file', 'file_name', 'filename', 'image', 'image_path', 'path', 'name', 'id'];

  void addObject(Object? o, String where) {
    if (o is! Map) {
      invalid.add((where, 'not an object'));
      return;
    }
    String? itemId;
    String? shown;
    if (project.mode == LabelingMode.crossClassification && o['source'] != null && o['target'] != null) {
      shown = '${o['source']} ↔ ${o['target']}';
      itemId = pairIdOf('${o['source']}', '${o['target']}');
    } else {
      for (final f in _keyFields) {
        final v = o[f];
        if (v is String && v.isNotEmpty || v is num) {
          shown = '$v';
          itemId = itemIdOf('$v');
          if (itemId != null) break;
        }
      }
    }
    if (shown == null) {
      invalid.add((where, 'no "file" or "item_id"'));
      return;
    }
    if (itemId == null) {
      unmatched.add(shown);
      return;
    }
    final label = o['label'] ?? o['labels'] ?? o['prediction'] ?? o['predictions'];
    final source = label is Map ? label : (label != null ? {'label': label} : o);
    _add(itemId, shown, Map<String, dynamic>.from(source), o);
  }

  void addLabel(String key, Object? value, String where) {
    final itemId = itemIdOf(key);
    if (itemId == null) {
      unmatched.add(key);
      return;
    }
    _add(itemId, where, value is Map ? Map<String, dynamic>.from(value) : {'label': value}, const {});
  }

  void _add(String itemId, String shown, Map<String, dynamic> raw, Map<dynamic, dynamic> outer) {
    try {
      final normalized = _normalize(raw, outer);
      if (project.mode == LabelingMode.boundingBox && (normalized['boxes'] as List).isEmpty) return; // 상자 없음 = 예측 없음
      // 프로젝트에 없는 클래스는 "새 클래스"로 모아 두고, 클래스를 더한 프로젝트 기준으로 검사합니다.
      final unknown = _classNamesIn(normalized).where((c) => !project.classes.contains(c)).toSet();
      if (unknown.isNotEmpty) {
        final fresh = unknown.where((c) => !newClasses.contains(c)).toList();
        if (fresh.isNotEmpty) {
          newClasses.addAll(fresh);
          codec = LabelCodec(project.copyWith(classes: [...project.classes, ...newClasses]));
        }
      }
      labels[itemId] = codec.build(itemId, normalized);
      if (unknown.isNotEmpty) usesNewClasses.add(itemId);
    } on AgentToolError catch (e) {
      invalid.add((shown, e.message));
    }
  }

  /// 정리한 라벨에 쓰인 클래스 이름(키포인트는 점 이름)
  Iterable<String> _classNamesIn(Map<String, dynamic> n) sync* {
    Iterable<Object?> field(String list, String key) => [
      for (final e in (n[list] as List?) ?? const [])
        if (e is Map) e[key],
    ];
    final raw = switch (project.mode) {
      LabelingMode.singleClassification => [n['class']],
      LabelingMode.multiClassification => (n['classes'] as List?) ?? const [],
      LabelingMode.crossClassification => [n['relation']],
      LabelingMode.boundingBox => field('boxes', 'class'),
      LabelingMode.polygon => field('polygons', 'class'),
      LabelingMode.keypoint => [
        for (final inst in (n['instances'] as List?) ?? const [])
          for (final p in (inst is Map ? inst['points'] as List? : null) ?? const [])
            if (p is Map) p['name'],
      ],
      LabelingMode.textSpan || LabelingMode.timeSeriesSpan => field('spans', 'class'),
      _ => const <Object?>[],
    };
    for (final c in raw) {
      if (c is String && c.trim().isNotEmpty) yield c;
    }
  }

  /// 흔한 별칭을 앱 형식으로 맞춥니다.
  Map<String, dynamic> _normalize(Map<String, dynamic> j, Map<dynamic, dynamic> outer) {
    Object? first(List<String> keys) => keys.map((k) => j[k]).firstWhere((v) => v != null, orElse: () => null);
    switch (project.mode) {
      case LabelingMode.singleClassification:
        final v = first(['class', 'label', 'prediction', 'predicted_class', 'category']);
        return {'class': v is List && v.length == 1 ? '${v.first}' : v};
      case LabelingMode.multiClassification:
        final v = first(['classes', 'labels', 'label', 'class', 'categories']);
        final list = v is List ? [for (final c in v) '$c'] : (v is String ? v.split(RegExp(r'\s*[;|]\s*')).where((c) => c.isNotEmpty).toList() : v);
        return {'classes': list};
      case LabelingMode.crossClassification:
        return {
          'relation': first(['relation', 'class', 'label', 'prediction']),
        };
      case LabelingMode.boundingBox:
        final boxes = first(['boxes', 'bboxes', 'objects', 'detections', 'label']);
        if (boxes is! List) throw const AgentToolError('"boxes" must be a list.');
        final width = _num(j['width'] ?? outer['width']), height = _num(j['height'] ?? outer['height']);
        return {
          'boxes': [for (final b in boxes) _box(b, width, height)],
        };
      case LabelingMode.polygon:
        final list = first(['polygons', 'objects', 'detections', 'label']);
        if (list is! List) throw const AgentToolError('"polygons" must be a list.');
        final scale = _Scale(_num(j['width'] ?? outer['width']), _num(j['height'] ?? outer['height']));
        return {
          'polygons': [
            for (final g in list)
              if (g is Map)
                {'class': g['class'] ?? g['label'] ?? g['category'] ?? g['name'], 'points': scale.points(g['points'] ?? g['segmentation'] ?? g['polygon'])}
              else
                throw const AgentToolError('Each polygon must be an object.'),
          ],
        };
      case LabelingMode.keypoint:
        final list = first(['instances', 'objects', 'people', 'label']);
        if (list is! List) throw const AgentToolError('"instances" must be a list.');
        final scale = _Scale(_num(j['width'] ?? outer['width']), _num(j['height'] ?? outer['height']));
        return {
          'instances': [
            for (final inst in list)
              if (KeypointInstance.fromJson(inst) case final k?)
                {'points': scale.keypoints(k)}
              else
                throw const AgentToolError('Each instance must be {"points": [{"name", "x", "y"}]} or {"<name>": [x, y], ...}.'),
          ],
        };
      case LabelingMode.textSpan:
        final list = first(['spans', 'entities', 'ents', 'label']);
        if (list is! List) throw const AgentToolError('"spans" must be a list.');
        return {
          'spans': [
            for (final e in list)
              if (e is List && e.length >= 3)
                {'start': e[0], 'end': e[1], 'class': e[2]} // spaCy: [start, end, label]
              else if (e is Map)
                {
                  'class': e['class'] ?? e['label'] ?? e['entity_group'] ?? e['entity'] ?? e['type'],
                  'start': e['start'] ?? e['start_offset'],
                  'end': e['end'] ?? e['end_offset'],
                  'text': e['text'] ?? e['word'],
                }
              else
                throw const AgentToolError('Each span must be {"class", "start", "end"} or [start, end, class].'),
          ],
        };
      case LabelingMode.timeSeriesSpan:
        final list = first(['spans', 'segments', 'intervals', 'events', 'label']);
        if (list is! List) throw const AgentToolError('"spans" must be a list.');
        return {
          'spans': [
            for (final e in list)
              if (e is List && e.length >= 3)
                {'start': e[0], 'end': e[1], 'class': e[2]}
              else if (e is Map)
                {'class': e['class'] ?? e['label'] ?? e['type'], 'start': e['start'] ?? e['onset'] ?? e['begin'], 'end': e['end'] ?? e['offset'] ?? e['stop']}
              else
                throw const AgentToolError('Each span must be {"class", "start", "end"} or [start, end, class].'),
          ],
        };
      case LabelingMode.singleClassSegmentation || LabelingMode.multiClassSegmentation:
        throw const AgentToolError('Segmentation predictions cannot be imported yet.');
    }
  }

  /// 상자 하나: {class, x, y, w, h}(0~1) 또는 {class, bbox: [x, y, w, h]}(픽셀이면 width·height 필요).
  static Map<String, dynamic> _box(Object? b, double? width, double? height) {
    if (b is! Map) throw const AgentToolError('Each box must be an object.');
    final cls = b['class'] ?? b['label'] ?? b['category'] ?? b['name'];
    double? x = _num(b['x']), y = _num(b['y']), w = _num(b['w'] ?? b['width']), h = _num(b['h'] ?? b['height']);
    final bbox = b['bbox'];
    if (bbox is List && bbox.length == 4) {
      x = _num(bbox[0]);
      y = _num(bbox[1]);
      w = _num(bbox[2]);
      h = _num(bbox[3]);
    }
    if (x == null || y == null || w == null || h == null) throw const AgentToolError('A box needs x, y, w, h (or bbox).');
    // 1보다 크면 픽셀 좌표로 보고 이미지 크기로 나눕니다.
    if (x > 1 || y > 1 || w > 1 || h > 1) {
      if (width == null || height == null || width <= 0 || height <= 0) {
        throw const AgentToolError('Pixel box coordinates need the image "width" and "height".');
      }
      x /= width;
      w /= width;
      y /= height;
      h /= height;
    }
    return {'class': cls, 'x': x, 'y': y, 'w': w, 'h': h};
  }

  static double? _num(Object? v) => v is num ? v.toDouble() : (v is String ? double.tryParse(v.trim()) : null);

  PredictionPlan build() =>
      PredictionPlan(format: format, labels: labels, unmatched: unmatched, invalid: invalid, newClasses: newClasses, usesNewClasses: usesNewClasses);
}

/// 픽셀 좌표를 이미지 크기로 나눠 0~1로 맞춥니다. 항목 안의 좌표 중 하나라도 1보다 크면 모두 픽셀로 봅니다.
class _Scale {
  final double? width;
  final double? height;
  _Scale(this.width, this.height);

  List<(double, double)> normalize(List<(double, double)> pts) {
    if (!pts.any((p) => p.$1 > 1 || p.$2 > 1)) return pts;
    final w = width, h = height;
    if (w == null || h == null || w <= 0 || h <= 0) throw const AgentToolError('Pixel coordinates need the image "width" and "height".');
    return [for (final (x, y) in pts) (x / w, y / h)];
  }

  /// [[x, y], ...] 또는 COCO식 [x1, y1, x2, y2, ...](한 겹 감싼 [[...]]도 받음).
  List<List<double>> points(Object? raw) {
    var list = raw;
    if (list is List && list.length == 1 && list.first is List && (list.first as List).isNotEmpty && (list.first as List).first is num) list = list.first;
    if (list is! List) throw const AgentToolError('A polygon needs "points".');
    final pairs = <(double, double)>[];
    if (list.isNotEmpty && list.first is num) {
      for (var i = 0; i + 1 < list.length; i += 2) {
        final x = list[i], y = list[i + 1];
        if (x is! num || y is! num) throw const AgentToolError('Each point must be [x, y].');
        pairs.add((x.toDouble(), y.toDouble()));
      }
    } else {
      for (final p in list) {
        final n = NormPoint.fromJson(p) ?? (throw const AgentToolError('Each point must be [x, y].'));
        pairs.add((n.x, n.y));
      }
    }
    return [
      for (final (x, y) in normalize(pairs)) [x, y],
    ];
  }

  /// 객체 하나의 키포인트(픽셀이면 이미지 크기로 나눔).
  List<Map<String, dynamic>> keypoints(KeypointInstance inst) {
    final pts = normalize([for (final k in inst.points) (k.x, k.y)]);
    return [
      for (var i = 0; i < pts.length; i++) {'name': inst.points[i].name, 'x': pts[i].$1, 'y': pts[i].$2, 'visible': inst.points[i].visible},
    ];
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CSV
// ─────────────────────────────────────────────────────────────────────────────

void _readCsv(_PlanBuilder b, String text, {String delimiter = ','}) {
  final rows = parseCsv(text, delimiter: delimiter).where((r) => r.any((c) => c.trim().isNotEmpty)).toList();
  if (rows.isEmpty) throw const PredictionFormatException('The CSV file is empty.');
  final header = [for (final h in rows.first) h.trim().toLowerCase()];
  int col(List<String> names) => header.indexWhere(names.contains);
  final fileCol = col(['item_id', 'file', 'file_name', 'filename', 'image', 'image_path', 'path', 'name']);
  final sourceCol = col(['source']), targetCol = col(['target']);
  if (fileCol < 0 && (sourceCol < 0 || targetCol < 0)) {
    throw const PredictionFormatException('The CSV needs a header with a "file" column (and "class", "classes" or box columns).');
  }
  String cell(List<String> r, int i) => i >= 0 && i < r.length ? r[i].trim() : '';

  if (b.project.mode == LabelingMode.boundingBox) {
    // 상자 하나에 한 줄 → 파일별로 모읍니다.
    final grouped = <String, List<Map<String, dynamic>>>{};
    final sizes = <String, (String, String)>{};
    for (final r in rows.skip(1)) {
      final key = cell(r, fileCol);
      final box = <String, dynamic>{for (var i = 0; i < header.length; i++) header[i]: cell(r, i)};
      (grouped[key] ??= []).add(box);
      sizes[key] = (cell(r, col(['image_width', 'width_px', 'img_width'])), cell(r, col(['image_height', 'height_px', 'img_height'])));
    }
    for (final e in grouped.entries) {
      final (w, h) = sizes[e.key]!;
      b.addObject({'file': e.key, 'boxes': e.value, if (w.isNotEmpty) 'width': w, if (h.isNotEmpty) 'height': h}, e.key);
    }
    return;
  }
  for (final r in rows.skip(1)) {
    final o = <String, dynamic>{for (var i = 0; i < header.length; i++) header[i]: cell(r, i)};
    b.addObject(o, sourceCol >= 0 && targetCol >= 0 && fileCol < 0 ? '${cell(r, sourceCol)} ↔ ${cell(r, targetCol)}' : cell(r, fileCol));
  }
}

/// 따옴표("…", "" 이스케이프)를 지원하는 작은 CSV 파서.
List<List<String>> parseCsv(String text, {String delimiter = ','}) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var quoted = false;
  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        field.write(c);
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == delimiter) {
      row.add(field.toString());
      field.clear();
    } else if (c == '\n' || c == '\r') {
      if (c == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
      row.add(field.toString());
      field.clear();
      rows.add(row);
      row = <String>[];
    } else {
      field.write(c);
    }
  }
  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}

// ─────────────────────────────────────────────────────────────────────────────
// COCO
// ─────────────────────────────────────────────────────────────────────────────

void _readCoco(_PlanBuilder b, Map<dynamic, dynamic> json) {
  if (b.project.mode == LabelingMode.polygon) return _readCocoPolygons(b, json);
  if (b.project.mode == LabelingMode.keypoint) return _readCocoKeypoints(b, json);
  if (b.project.mode != LabelingMode.boundingBox) {
    throw const PredictionFormatException('COCO files can be imported into bounding box, polygon and keypoint projects only.');
  }
  final categories = {
    for (final c in (json['categories'] as List?) ?? const [])
      if (c is Map) c['id']: '${c['name']}',
  };
  final images = <Object?, Map<dynamic, dynamic>>{
    for (final im in json['images'] as List)
      if (im is Map) im['id']: im,
  };
  final boxes = <Object?, List<Map<String, dynamic>>>{};
  for (final a in json['annotations'] as List) {
    if (a is! Map) continue;
    (boxes[a['image_id']] ??= []).add({'class': categories[a['category_id']] ?? '${a['category_id']}', 'bbox': a['bbox']});
  }
  for (final e in images.entries) {
    final im = e.value;
    b.addObject({'file': im['file_name'], 'width': im['width'], 'height': im['height'], 'boxes': boxes[e.key] ?? const []}, '${im['file_name']}');
  }
}

Map<Object?, Map<dynamic, dynamic>> _cocoImages(Map<dynamic, dynamic> json) => {
  for (final im in json['images'] as List)
    if (im is Map) im['id']: im,
};

/// segmentation이 다각형 목록이면 다각형마다 하나(RLE 마스크는 건너뜀).
void _readCocoPolygons(_PlanBuilder b, Map<dynamic, dynamic> json) {
  final categories = {
    for (final c in (json['categories'] as List?) ?? const [])
      if (c is Map) c['id']: '${c['name']}',
  };
  final polygons = <Object?, List<Map<String, dynamic>>>{};
  for (final a in json['annotations'] as List) {
    if (a is! Map || a['segmentation'] is! List) continue;
    for (final seg in a['segmentation'] as List) {
      if (seg is List && seg.length >= 6) (polygons[a['image_id']] ??= []).add({'class': categories[a['category_id']] ?? '${a['category_id']}', 'points': seg});
    }
  }
  for (final e in _cocoImages(json).entries) {
    final im = e.value;
    b.addObject({'file': im['file_name'], 'width': im['width'], 'height': im['height'], 'polygons': polygons[e.key] ?? const []}, '${im['file_name']}');
  }
}

/// keypoints [x, y, v, ...]를 카테고리의 keypoints 이름 순서로 읽습니다(v = 0인 점은 없음).
void _readCocoKeypoints(_PlanBuilder b, Map<dynamic, dynamic> json) {
  final names = <Object?, List<String>>{
    for (final c in (json['categories'] as List?) ?? const [])
      if (c is Map && c['keypoints'] is List) c['id']: [for (final n in c['keypoints'] as List) '$n'],
  };
  final instances = <Object?, List<Map<String, dynamic>>>{};
  for (final a in json['annotations'] as List) {
    final kps = a is Map ? a['keypoints'] : null;
    final kn = a is Map ? names[a['category_id']] : null;
    if (kps is! List || kn == null) continue;
    final pts = <Map<String, dynamic>>[];
    for (var i = 0; i < kn.length && i * 3 + 2 < kps.length; i++) {
      final v = kps[i * 3 + 2];
      if (v is num && v > 0) pts.add({'name': kn[i], 'x': kps[i * 3], 'y': kps[i * 3 + 1], 'visible': v >= 2});
    }
    if (pts.isNotEmpty) (instances[a['image_id']] ??= []).add({'points': pts});
  }
  for (final e in _cocoImages(json).entries) {
    final im = e.value;
    b.addObject({'file': im['file_name'], 'width': im['width'], 'height': im['height'], 'instances': instances[e.key] ?? const []}, '${im['file_name']}');
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 적용
// ─────────────────────────────────────────────────────────────────────────────

class PredictionImportResult {
  final int imported;

  /// 이미 라벨이 있어 건너뜀(덮어쓰기 끔)
  final int skippedExisting;

  /// 사람이 확인한 항목이라 건너뜀
  final int skippedApproved;

  /// 새 클래스를 더하지 않아 건너뜀
  final int skippedNewClass;

  const PredictionImportResult({required this.imported, required this.skippedExisting, required this.skippedApproved, this.skippedNewClass = 0});
}

/// 계획대로 저장하고 "AI 제안"으로 표시합니다([asSuggestion]이 false면 확정 라벨로). 사람이 확인한 항목은 바꾸지 않습니다.
/// [addNewClasses]가 true면 [PredictionPlan.newClasses]를 [addClasses]로 프로젝트에 먼저 더하고, 아니면 그 클래스를 쓰는 항목은 건너뜁니다.
/// [labeledIds]: 이미 라벨이 있는 항목. [overwrite]가 false면 이 항목들은 건너뜁니다.
Future<PredictionImportResult> applyPredictionPlan({
  required Project project,
  required PredictionPlan plan,
  required Set<String> labeledIds,
  required bool overwrite,
  required LabelUseCases labels,
  required Future<void> Function(String projectId, Map<String, ReviewMark?> marks) markReview,
  required String source,
  bool asSuggestion = true,
  bool addNewClasses = true,
  Future<void> Function(List<String> classes)? addClasses,
}) async {
  var existing = 0, approved = 0, newClass = 0;
  final saved = <String>[];
  final adding = addNewClasses && plan.newClasses.isNotEmpty && addClasses != null;
  if (adding) await addClasses(plan.newClasses);
  for (final e in plan.labels.entries) {
    if (!adding && plan.usesNewClasses.contains(e.key)) {
      newClass++;
      continue;
    }
    if (project.review[e.key]?.status == ReviewStatus.approved) {
      approved++;
      continue;
    }
    if (!overwrite && labeledIds.contains(e.key)) {
      existing++;
      continue;
    }
    final path = project.dataInfos.where((d) => d.id == e.key).firstOrNull?.filePath ?? '';
    await labels.save(projectId: project.id, dataId: e.key, dataPath: path, model: e.value);
    saved.add(e.key);
  }
  if (saved.isNotEmpty && asSuggestion) await markReview(project.id, {for (final id in saved) id: ReviewMark(ReviewStatus.aiSuggested, source)});
  if (!asSuggestion) {
    // 확정 라벨로 가져오면 예전 "AI 제안" 표시를 지웁니다.
    final stale = {
      for (final id in saved)
        if (project.review[id]?.status == ReviewStatus.aiSuggested) id: null,
    };
    if (stale.isNotEmpty) await markReview(project.id, stale);
  }
  return PredictionImportResult(imported: saved.length, skippedExisting: existing, skippedApproved: approved, skippedNewClass: newClass);
}

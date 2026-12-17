// lib/src/features/review/logic/prediction_import.dart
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
//   COCO  {"images", "annotations", "categories"} — 바운딩 박스 프로젝트(픽셀 좌표를 이미지 크기로 나눔)
import 'dart:convert';

import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../agent/logic/label_codec.dart';
import '../../label/use_cases/label_use_cases.dart';

enum PredictionFormat { json, jsonl, csv, coco }

/// 가져오기 전에 보여 줄 결과.
class PredictionPlan {
  final PredictionFormat format;

  /// 항목 id → 만든 라벨
  final Map<String, LabelModel> labels;

  /// 데이터에서 찾지 못한 이름
  final List<String> unmatched;

  /// 형식이 틀린 예측 (이름, 이유)
  final List<(String, String)> invalid;

  const PredictionPlan({required this.format, required this.labels, this.unmatched = const [], this.invalid = const []});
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
  final lower = fileName.toLowerCase();
  final builder = _PlanBuilder(project);

  if (lower.endsWith('.csv') || lower.endsWith('.tsv')) {
    builder.format = PredictionFormat.csv;
    _readCsv(builder, text, delimiter: lower.endsWith('.tsv') ? '\t' : ',');
    return builder.build();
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
    return builder.build();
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
    return builder.build();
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
  return builder.build();
}

class _PlanBuilder {
  final Project project;
  final LabelCodec codec;
  PredictionFormat format = PredictionFormat.json;
  final labels = <String, LabelModel>{};
  final unmatched = <String>[];
  final invalid = <(String, String)>[];

  /// 이름(전체 경로·파일 이름, 소문자) → dataId
  final Map<String, String> _byName = {};

  _PlanBuilder(this.project) : codec = LabelCodec(project) {
    for (final d in project.dataInfos) {
      _byName[d.fileName.toLowerCase()] = d.id;
      _byName.putIfAbsent(_base(d.fileName), () => d.id);
      final path = d.filePath;
      if (path != null && path.isNotEmpty) _byName.putIfAbsent(_base(path), () => d.id);
    }
  }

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
      labels[itemId] = codec.build(itemId, normalized);
    } on AgentToolError catch (e) {
      invalid.add((shown, e.message));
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

  PredictionPlan build() => PredictionPlan(format: format, labels: labels, unmatched: unmatched, invalid: invalid);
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
  if (b.project.mode != LabelingMode.boundingBox) throw const PredictionFormatException('COCO files can be imported into bounding box projects only.');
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

// ─────────────────────────────────────────────────────────────────────────────
// 적용
// ─────────────────────────────────────────────────────────────────────────────

class PredictionImportResult {
  final int imported;

  /// 이미 라벨이 있어 건너뜀(덮어쓰기 끔)
  final int skippedExisting;

  /// 사람이 확인한 항목이라 건너뜀
  final int skippedApproved;

  const PredictionImportResult({required this.imported, required this.skippedExisting, required this.skippedApproved});
}

/// 계획대로 저장하고 "AI 제안"으로 표시합니다. 사람이 확인한 항목은 바꾸지 않습니다.
/// [labeledIds]: 이미 라벨이 있는 항목. [overwrite]가 false면 이 항목들은 건너뜁니다.
Future<PredictionImportResult> applyPredictionPlan({
  required Project project,
  required PredictionPlan plan,
  required Set<String> labeledIds,
  required bool overwrite,
  required LabelUseCases labels,
  required Future<void> Function(String projectId, Map<String, ReviewMark?> marks) markReview,
  required String source,
}) async {
  var existing = 0, approved = 0;
  final saved = <String>[];
  for (final e in plan.labels.entries) {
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
  if (saved.isNotEmpty) await markReview(project.id, {for (final id in saved) id: ReviewMark(ReviewStatus.aiSuggested, source)});
  return PredictionImportResult(imported: saved.length, skippedExisting: existing, skippedApproved: approved);
}

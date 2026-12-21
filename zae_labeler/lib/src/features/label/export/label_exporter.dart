// lib/src/features/label/export/label_exporter.dart
//
// 라벨 내보내기. 사용자가 고른 형식(여러 개 가능)으로 파일을 만들고, 하나면 그 파일을, 여럿이거나
// 원본 데이터를 포함하면 ZIP 하나로 묶어 돌려줍니다.
//
// 모든 처리는 순수 Dart라서 브라우저에서 그대로 동작합니다(서버·업로드 없음).
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../../core/models/data/data_info.dart';
import '../../../core/models/label/label_taxonomy.dart';
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../data/services/unified_data_decoder.dart' show decodeText;
import 'image_codec.dart';

/// 내보내기 형식.
enum ExportFormat {
  /// 앱 형식 JSON(다시 가져오기용, 모든 모드)
  appJson,

  /// CSV: 파일명,라벨 (다중 분류는 `;`로 구분)
  csv,

  /// JSON Lines: 한 줄에 항목 하나
  jsonl,

  /// 원-핫 CSV: 파일명,클래스1,클래스2,... (0/1)
  oneHotCsv,

  /// 클래스별 폴더: `클래스명/파일` (이미지 분류 학습용, 원본 포함)
  classFolders,

  /// 교차 분류 CSV: 기준 파일,대상 파일,관계
  pairCsv,

  /// 인덱스 마스크 PNG: 픽셀 값 = 클래스 번호(0 = 배경)
  maskPng,

  /// COCO JSON (세그멘테이션: RLE, 바운딩 박스: bbox)
  coco,

  /// YOLO: 이미지마다 `클래스번호 cx cy w h`(비율) .txt + classes.txt (바운딩 박스)
  yolo,
}

extension ExportFormatInfo on ExportFormat {
  /// [mode]에서 쓸 수 있는지.
  bool supports(LabelingMode mode) => switch (this) {
    ExportFormat.appJson => true,
    ExportFormat.csv || ExportFormat.jsonl => mode != LabelingMode.singleClassSegmentation && mode != LabelingMode.multiClassSegmentation,
    ExportFormat.yolo => mode == LabelingMode.boundingBox || mode == LabelingMode.polygon || mode == LabelingMode.keypoint,
    ExportFormat.oneHotCsv => mode == LabelingMode.singleClassification || mode == LabelingMode.multiClassification,
    ExportFormat.classFolders => mode == LabelingMode.singleClassification,
    ExportFormat.pairCsv => mode == LabelingMode.crossClassification,
    ExportFormat.maskPng => mode == LabelingMode.singleClassSegmentation || mode == LabelingMode.multiClassSegmentation,
    ExportFormat.coco =>
      mode != LabelingMode.singleClassification &&
          mode != LabelingMode.multiClassification &&
          mode != LabelingMode.crossClassification &&
          mode != LabelingMode.textSpan &&
          mode != LabelingMode.timeSeriesSpan,
  };

  /// 원본 데이터 파일이 반드시 필요한 형식(폴더에 파일을 넣음).
  bool get embedsData => this == ExportFormat.classFolders;

  /// 원본 이미지 크기를 알면 더 정확해지는 형식(없으면 격자 크기로).
  bool get usesImageSize => this == ExportFormat.maskPng || this == ExportFormat.coco || this == ExportFormat.csv;
}

/// 모드별로 쓸 수 있는 형식(표시 순서).
List<ExportFormat> exportFormatsFor(LabelingMode mode) => [
  for (final f in ExportFormat.values)
    if (f.supports(mode)) f,
];

/// 모드별 기본 선택.
ExportFormat defaultExportFormat(LabelingMode mode) => switch (mode) {
  LabelingMode.singleClassification || LabelingMode.multiClassification => ExportFormat.csv,
  LabelingMode.crossClassification => ExportFormat.pairCsv,
  LabelingMode.singleClassSegmentation || LabelingMode.multiClassSegmentation => ExportFormat.maskPng,
  LabelingMode.boundingBox || LabelingMode.polygon || LabelingMode.keypoint => ExportFormat.coco,
  LabelingMode.textSpan || LabelingMode.timeSeriesSpan => ExportFormat.jsonl,
};

class ExportOptions {
  final Set<ExportFormat> formats;

  /// 원본 데이터 파일도 ZIP의 `data/`에 넣을지.
  final bool includeData;

  /// 라벨이 있는 항목만 내보낼지(아니면 빈 라벨도 행으로 포함).
  final bool labeledOnly;

  /// 검수에서 "확인"한 항목만 내보낼지(라벨 있는 항목만으로 제한됨).
  final bool approvedOnly;

  /// 빼고 내보낼 항목 id(예: 공동 작업에서 검수 대기 중인 항목). 항목 자체가 결과에서 빠집니다.
  final Set<String> excludeIds;

  const ExportOptions({required this.formats, this.includeData = false, this.labeledOnly = true, this.approvedOnly = false, this.excludeIds = const {}});
}

/// 만들어진 내보내기 파일 하나.
class ExportArtifact {
  final String fileName;
  final Uint8List bytes;
  final String mimeType;
  const ExportArtifact(this.fileName, this.bytes, this.mimeType);
}

/// 원본 데이터 바이트를 읽는 함수(없으면 null).
typedef DataReader = Future<Uint8List?> Function(DataInfo info);

class LabelExporter {
  LabelExporter({required this.project, required this.labels, required this.readData, this.gridSize = 32, DateTime? now}) : _now = now ?? DateTime.now();

  final Project project;

  /// dataId(교차 분류는 쌍 id) → 라벨
  final Map<String, LabelModel> labels;
  final DataReader readData;

  /// 세그멘테이션 격자 한 변의 칸 수(라벨 좌표계)
  final int gridSize;
  final DateTime _now;

  late final Map<String, DataInfo> _infoById = {for (final d in project.dataInfos) d.id: d};
  late final Map<String, String> _uniqueNames = _buildUniqueNames();
  final Map<String, Uint8List?> _bytesCache = {};

  String get _baseName {
    final safe = project.name.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
    return safe.isEmpty ? 'project' : safe;
  }

  /// 같은 파일명이 여러 개면 ZIP 안에서 겹치지 않도록 `이름 (2).ext`로 바꿉니다.
  Map<String, String> _buildUniqueNames() {
    final used = <String>{};
    final out = <String, String>{};
    for (final d in project.dataInfos) {
      var name = d.fileName.split(RegExp(r'[\\/]')).last;
      if (name.isEmpty) name = d.id;
      final dot = name.lastIndexOf('.');
      final stem = dot > 0 ? name.substring(0, dot) : name;
      final ext = dot > 0 ? name.substring(dot) : '';
      var candidate = name;
      for (var n = 2; !used.add(candidate.toLowerCase()); n++) {
        candidate = '$stem ($n)$ext';
      }
      out[d.id] = candidate;
    }
    return out;
  }

  String nameOf(String dataId) => _uniqueNames[dataId] ?? dataId;

  Future<Uint8List?> _bytes(DataInfo info) async {
    if (_bytesCache.containsKey(info.id)) return _bytesCache[info.id];
    Uint8List? b;
    try {
      b = await readData(info);
    } catch (_) {
      b = null;
    }
    return _bytesCache[info.id] = b;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 라벨 해석
  // ───────────────────────────────────────────────────────────────────────────

  /// 분류 라벨 값 목록(단일은 0~1개).
  List<String> _classesOf(LabelModel? m) {
    final v = m?.label;
    if (v is String) return v.isEmpty ? const [] : [v];
    if (v is Set)
      return [
        for (final c in project.classes)
          if (v.contains(c)) c,
        for (final c in v.whereType<String>())
          if (!project.classes.contains(c)) c,
      ];
    return const [];
  }

  static bool _hasLabel(LabelModel? m) {
    final v = m?.label;
    if (v == null) return false;
    if (v is String) return v.isNotEmpty;
    if (v is Set) return v.isNotEmpty;
    if (v is CrossDataPair) return v.relation.isNotEmpty;
    if (v is SegmentationData) return v.isNotEmpty;
    if (v is List) return v.isNotEmpty;
    return true;
  }

  /// 데이터 단위 항목(교차 분류 제외).
  Iterable<(DataInfo, LabelModel?)> _items(bool labeledOnly) sync* {
    for (final d in project.dataInfos) {
      final m = labels[d.id];
      if (labeledOnly && !_hasLabel(m)) continue;
      yield (d, m);
    }
  }

  /// 교차 분류 쌍(저장된 라벨 기준).
  Iterable<CrossDataPair> _pairs(bool labeledOnly) sync* {
    for (final m in labels.values) {
      final v = m.label;
      if (v is! CrossDataPair) continue;
      if (labeledOnly && v.relation.isEmpty) continue;
      yield v;
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 형식별 생성
  // ───────────────────────────────────────────────────────────────────────────

  static String _csvCell(String s) => RegExp(r'[",\n\r]').hasMatch(s) ? '"${s.replaceAll('"', '""')}"' : s;
  static String _csvRow(List<String> cells) => cells.map(_csvCell).join(',');

  /// UTF-8 BOM: 엑셀에서 한글이 깨지지 않도록.
  static Uint8List _csvBytes(List<List<String>> rows) => Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('${rows.map(_csvRow).join('\r\n')}\r\n')]);

  static Uint8List _text(String s) => Uint8List.fromList(utf8.encode(s));

  Map<String, dynamic> _appEntry(String dataId, LabelModel m) => {
    'data_id': dataId,
    'file_name': _infoById[dataId]?.fileName,
    'mode': m.mode.name,
    'labeled_at': m.labeledAt.toIso8601String(),
    'label_data': LabelModelConverter.toJson(m),
  };

  Map<String, Uint8List> _appJson(bool labeledOnly) {
    final entries = [
      for (final e in labels.entries)
        if (!labeledOnly || _hasLabel(e.value)) _appEntry(e.key, e.value),
    ];
    final doc = {
      'format': 'zae-labeler',
      'version': 1,
      'exported_at': _now.toIso8601String(),
      'project': {
        'id': project.id,
        'name': project.name,
        'mode': project.mode.name,
        'task': {...project.mode.taxonomy.toJson(), if (project.tags.isNotEmpty) 'tags': project.tags},
        'classes': project.classes,
      },
      'labels': entries,
    };
    return {'labels.json': _text(const JsonEncoder.withIndent('  ').convert(doc))};
  }

  Future<Map<String, Uint8List>> _csv(bool labeledOnly) async {
    if (project.mode == LabelingMode.crossClassification) return _pairCsv(labeledOnly, fileName: 'labels.csv');
    if (project.mode == LabelingMode.boundingBox) return _boxCsv(labeledOnly);
    if (project.mode == LabelingMode.polygon) return _polygonCsv(labeledOnly);
    if (project.mode == LabelingMode.keypoint) return _keypointCsv(labeledOnly);
    if (project.mode == LabelingMode.textSpan) {
      return {
        'labels.csv': _csvBytes([
          ['file_name', 'start', 'end', 'class', 'text', if (_tagged) 'tags'],
          for (final (d, m) in _items(labeledOnly))
            if (_spansOf(m).isEmpty)
              [nameOf(d.id), '', '', '', '', if (_tagged) '']
            else
              for (final sp in _spansOf(m)) [nameOf(d.id), '${sp.start}', '${sp.end}', sp.classLabel, sp.text, if (_tagged) sp.tags.join(';')],
        ]),
      };
    }
    if (project.mode == LabelingMode.timeSeriesSpan) {
      return {
        'labels.csv': _csvBytes([
          ['file_name', 'start', 'end', 'class', if (_tagged) 'tags'],
          for (final (d, m) in _items(labeledOnly))
            if (_timeSpansOf(m).isEmpty)
              [nameOf(d.id), '', '', '', if (_tagged) '']
            else
              for (final sp in _timeSpansOf(m)) [nameOf(d.id), '${sp.start}', '${sp.end}', sp.classLabel, if (_tagged) sp.tags.join(';')],
        ]),
      };
    }
    final multi = project.mode == LabelingMode.multiClassification;
    return {
      'labels.csv': _csvBytes([
        ['file_name', multi ? 'labels' : 'label'],
        for (final (d, m) in _items(labeledOnly)) [nameOf(d.id), _classesOf(m).join(';')],
      ]),
    };
  }

  /// 프로젝트에 태그가 있으면 CSV에 `tags` 열(`;`로 구분)을 더합니다. 없으면 기존 열 그대로.
  bool get _tagged => project.tags.isNotEmpty;

  static List<EntitySpan> _spansOf(LabelModel? m) => m is TextSpanLabelModel ? m.spans : const [];
  static List<TimeSpan> _timeSpansOf(LabelModel? m) => m is TimeSpanLabelModel ? m.spans : const [];

  /// 시계열 구간 JSONL: 한 줄에 파일 하나, `label`은 `[start, end, class]`(샘플 번호, end 미포함).
  Map<String, Uint8List> _timeSpanJsonl(bool labeledOnly) {
    final lines = [
      for (final (d, m) in _items(labeledOnly))
        jsonEncode({
          'file_name': nameOf(d.id),
          'label': [
            for (final sp in _timeSpansOf(m)) [sp.start, sp.end, sp.classLabel],
          ],
          'spans': [for (final sp in _timeSpansOf(m)) sp.toJson()],
        }),
    ];
    return {'labels.jsonl': _text(lines.isEmpty ? '' : '${lines.join('\n')}\n')};
  }

  /// 텍스트 구간 JSONL: 한 줄에 문서 하나. 본문을 읽을 수 있으면 `text`도 넣고,
  /// `label`은 doccano 형식(`[start, end, class]`)이라 바로 학습 도구에 넣을 수 있습니다.
  Future<Map<String, Uint8List>> _spanJsonl(bool labeledOnly) async {
    final lines = <String>[];
    for (final (d, m) in _items(labeledOnly)) {
      final b = await _bytes(d);
      final spans = _spansOf(m);
      lines.add(
        jsonEncode({
          'file_name': nameOf(d.id),
          if (b != null) 'text': decodeText(b),
          'label': [
            for (final sp in spans) [sp.start, sp.end, sp.classLabel],
          ],
          'spans': [for (final sp in spans) sp.toJson()],
        }),
      );
    }
    return {'labels.jsonl': _text(lines.isEmpty ? '' : '${lines.join('\n')}\n')};
  }

  Map<String, Uint8List> _jsonl(bool labeledOnly) {
    final lines = <String>[];
    if (project.mode == LabelingMode.boundingBox) {
      for (final (d, m) in _items(labeledOnly)) {
        lines.add(
          jsonEncode({
            'file_name': nameOf(d.id),
            'boxes': [for (final b in _boxesOf(m)) b.toJson()],
          }),
        );
      }
    } else if (project.mode == LabelingMode.polygon) {
      for (final (d, m) in _items(labeledOnly)) {
        lines.add(
          jsonEncode({
            'file_name': nameOf(d.id),
            'polygons': [for (final g in _polygonsOf(m)) g.toJson()],
          }),
        );
      }
    } else if (project.mode == LabelingMode.keypoint) {
      for (final (d, m) in _items(labeledOnly)) {
        lines.add(
          jsonEncode({
            'file_name': nameOf(d.id),
            'instances': [for (final i in _instancesOf(m)) i.toJson()],
          }),
        );
      }
    } else if (project.mode == LabelingMode.crossClassification) {
      for (final p in _pairs(labeledOnly)) {
        lines.add(jsonEncode({'source': nameOf(p.sourceId), 'target': nameOf(p.targetId), 'relation': p.relation}));
      }
    } else {
      final multi = project.mode == LabelingMode.multiClassification;
      for (final (d, m) in _items(labeledOnly)) {
        final cs = _classesOf(m);
        lines.add(jsonEncode({'file_name': nameOf(d.id), if (multi) 'labels': cs else 'label': cs.firstOrNull}));
      }
    }
    return {'labels.jsonl': _text(lines.isEmpty ? '' : '${lines.join('\n')}\n')};
  }

  Map<String, Uint8List> _oneHotCsv(bool labeledOnly) => {
    'labels_onehot.csv': _csvBytes([
      ['file_name', ...project.classes],
      for (final (d, m) in _items(labeledOnly)) [nameOf(d.id), for (final c in project.classes) _classesOf(m).contains(c) ? '1' : '0'],
    ]),
  };

  Map<String, Uint8List> _pairCsv(bool labeledOnly, {String fileName = 'pairs.csv'}) => {
    fileName: _csvBytes([
      ['source', 'target', 'relation'],
      for (final p in _pairs(labeledOnly)) [nameOf(p.sourceId), nameOf(p.targetId), p.relation],
    ]),
  };

  Future<Map<String, Uint8List>> _classFolders() async {
    final out = <String, Uint8List>{};
    for (final (d, m) in _items(true)) {
      final cls = _classesOf(m).firstOrNull;
      final bytes = cls == null ? null : await _bytes(d);
      if (cls == null || bytes == null) continue;
      out['${_safeFolder(cls)}/${nameOf(d.id)}'] = bytes;
    }
    return out;
  }

  static String _safeFolder(String s) {
    final v = s.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    return v.isEmpty ? '_' : v;
  }

  /// 클래스 번호: 프로젝트 클래스 순서대로 1부터(0 = 배경). 프로젝트에 없는 클래스는 뒤에 이어 붙입니다.
  late final List<String> _segClasses = () {
    final list = [...project.classes];
    for (final m in labels.values) {
      final v = m.label;
      if (v is SegmentationData) {
        for (final c in v.segments.keys) {
          if (!list.contains(c)) list.add(c);
        }
      }
    }
    return list;
  }();

  /// 격자 라벨을 (w×h) 인덱스 마스크로 늘립니다(최근접). 격자가 이미지 전체를 덮는다고 보고 비율대로 맞춥니다.
  /// 해상도는 라벨마다 다를 수 있습니다([SegmentationData.gridSize]).
  Uint8List _mask(SegmentationData seg, int w, int h) {
    final n = seg.gridSize;
    final grid = Uint8List(n * n);
    for (final s in seg.segments.values) {
      final idx = _segClasses.indexOf(s.classLabel) + 1;
      for (final (x, y) in s.indices) {
        if (x >= 0 && y >= 0 && x < n && y < n) grid[y * n + x] = idx.clamp(0, 255);
      }
    }
    if (w == n && h == n) return grid;
    final out = Uint8List(w * h);
    for (var py = 0; py < h; py++) {
      final gy = (py * n ~/ h).clamp(0, n - 1);
      for (var px = 0; px < w; px++) {
        out[py * w + px] = grid[gy * n + (px * n ~/ w).clamp(0, n - 1)];
      }
    }
    return out;
  }

  /// 원본 이미지 크기(알 수 없으면 격자 크기 — 세그멘테이션 라벨이 있으면 그 해상도).
  Future<(int, int)> _sizeOf(DataInfo d, [LabelModel? m]) async {
    final b = await _bytes(d);
    final s = b == null ? null : imageSizeOf(b);
    if (s == null || s.$1 <= 0 || s.$2 <= 0 || s.$1 * s.$2 > 40000000) {
      final v = m?.label;
      final n = v is SegmentationData && v.isNotEmpty ? v.gridSize : gridSize;
      return (n, n);
    }
    return s;
  }

  static String _stem(String name) {
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  Future<Map<String, Uint8List>> _maskPng(bool labeledOnly) async {
    final out = <String, Uint8List>{};
    for (final (d, m) in _items(labeledOnly)) {
      final seg = m?.label is SegmentationData ? m!.label as SegmentationData : SegmentationData.empty;
      final (w, h) = await _sizeOf(d, m);
      out['masks/${_stem(nameOf(d.id))}.png'] = encodeGrayPng(w, h, _mask(seg, w, h));
    }
    out['masks/classes.csv'] = _csvBytes([
      ['value', 'class'],
      ['0', '_background_'],
      for (var i = 0; i < _segClasses.length; i++) ['${i + 1}', _segClasses[i]],
    ]);
    return out;
  }

  /// COCO 비압축 RLE(column-major).
  static List<int> _rle(Uint8List mask, int w, int h, int value) {
    final counts = <int>[];
    var current = 0; // 0부터 시작(배경)
    var run = 0;
    for (var x = 0; x < w; x++) {
      for (var y = 0; y < h; y++) {
        final on = mask[y * w + x] == value ? 1 : 0;
        if (on == current) {
          run++;
        } else {
          counts.add(run);
          current = on;
          run = 1;
        }
      }
    }
    counts.add(run);
    return counts;
  }

  Future<Map<String, Uint8List>> _coco(bool labeledOnly) async {
    if (project.mode == LabelingMode.boundingBox) return _cocoBoxes(labeledOnly);
    if (project.mode == LabelingMode.polygon) return _cocoPolygons(labeledOnly);
    if (project.mode == LabelingMode.keypoint) return _cocoKeypoints(labeledOnly);
    final images = <Map<String, dynamic>>[];
    final annotations = <Map<String, dynamic>>[];
    var imageId = 0;
    var annId = 0;
    for (final (d, m) in _items(labeledOnly)) {
      final (w, h) = await _sizeOf(d, m);
      images.add({'id': ++imageId, 'file_name': nameOf(d.id), 'width': w, 'height': h});
      final seg = m?.label;
      if (seg is! SegmentationData) continue;
      final mask = _mask(seg, w, h);
      for (var c = 0; c < _segClasses.length; c++) {
        final v = c + 1;
        var area = 0, minX = w, minY = h, maxX = -1, maxY = -1;
        for (var y = 0; y < h; y++) {
          for (var x = 0; x < w; x++) {
            if (mask[y * w + x] != v) continue;
            area++;
            if (x < minX) minX = x;
            if (y < minY) minY = y;
            if (x > maxX) maxX = x;
            if (y > maxY) maxY = y;
          }
        }
        if (area == 0) continue;
        annotations.add({
          'id': ++annId,
          'image_id': imageId,
          'category_id': v,
          'segmentation': {
            'size': [h, w],
            'counts': _rle(mask, w, h, v),
          },
          'area': area,
          'bbox': [minX, minY, maxX - minX + 1, maxY - minY + 1],
          'iscrowd': 1,
        });
      }
    }
    final doc = {
      'info': {'description': project.name, 'date_created': _now.toIso8601String(), 'version': '1.0', 'contributor': 'ZAE Labeler'},
      'images': images,
      'annotations': annotations,
      'categories': [
        for (var i = 0; i < _segClasses.length; i++) {'id': i + 1, 'name': _segClasses[i], 'supercategory': ''},
      ],
    };
    return {'annotations_coco.json': _text(jsonEncode(doc))};
  }

  Future<Map<String, Uint8List>> _filesFor(ExportFormat f, bool labeledOnly) async => switch (f) {
    ExportFormat.appJson => _appJson(labeledOnly),
    ExportFormat.csv => await _csv(labeledOnly),
    ExportFormat.jsonl => switch (project.mode) {
      LabelingMode.textSpan => await _spanJsonl(labeledOnly),
      LabelingMode.timeSeriesSpan => _timeSpanJsonl(labeledOnly),
      _ => _jsonl(labeledOnly),
    },
    ExportFormat.oneHotCsv => _oneHotCsv(labeledOnly),
    ExportFormat.classFolders => await _classFolders(),
    ExportFormat.pairCsv => _pairCsv(labeledOnly),
    ExportFormat.maskPng => await _maskPng(labeledOnly),
    ExportFormat.coco => await _coco(labeledOnly),
    ExportFormat.yolo => _yolo(labeledOnly),
  };

  // ───────────────────────────────────────────────────────────────────────────
  // 바운딩 박스
  // ───────────────────────────────────────────────────────────────────────────

  static List<BoundingBox> _boxesOf(LabelModel? m) => m is BoundingBoxLabelModel ? m.boxes : const [];

  static List<PolygonShape> _polygonsOf(LabelModel? m) => m is PolygonLabelModel ? m.polygons.where((g) => g.isValid).toList() : const [];
  static List<KeypointInstance> _instancesOf(LabelModel? m) => m is KeypointLabelModel ? m.instances.where((i) => !i.isEmpty).toList() : const [];

  /// 클래스 번호(0부터): 프로젝트 클래스 순서, 프로젝트에 없는 클래스(상자·다각형)는 뒤에.
  late final List<String> _boxClasses = () {
    final list = [...project.classes];
    for (final m in labels.values) {
      for (final c in [for (final b in _boxesOf(m)) b.classLabel, for (final g in _polygonsOf(m)) g.classLabel]) {
        if (!list.contains(c)) list.add(c);
      }
    }
    return list;
  }();

  /// 원본 이미지 크기(모르면 null).
  Future<(int, int)?> _imageSize(DataInfo d) async {
    final b = await _bytes(d);
    final s = b == null ? null : imageSizeOf(b);
    return (s == null || s.$1 <= 0 || s.$2 <= 0) ? null : s;
  }

  /// 소수 2자리까지, 정수면 정수로.
  static String _num(double v) {
    final r = (v * 100).roundToDouble() / 100;
    if (r == r.roundToDouble()) return r.toStringAsFixed(0);
    return r.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
  }

  /// 상자마다 한 줄. 이미지 크기를 알면 픽셀 좌표, 모르면 비율(0~1) 좌표와 빈 크기 칸.
  Future<Map<String, Uint8List>> _boxCsv(bool labeledOnly) async {
    final rows = <List<String>>[
      ['file_name', 'class', 'x_min', 'y_min', 'x_max', 'y_max', 'image_width', 'image_height', if (_tagged) 'tags'],
    ];
    for (final (d, m) in _items(labeledOnly)) {
      final size = await _imageSize(d);
      final boxes = _boxesOf(m);
      if (boxes.isEmpty) rows.add([nameOf(d.id), '', '', '', '', '', '${size?.$1 ?? ''}', '${size?.$2 ?? ''}', if (_tagged) '']);
      for (final b in boxes) {
        final (w, h) = size == null ? (1.0, 1.0) : (size.$1.toDouble(), size.$2.toDouble());
        rows.add([
          nameOf(d.id),
          b.classLabel,
          _num(b.x * w),
          _num(b.y * h),
          _num(b.right * w),
          _num(b.bottom * h),
          '${size?.$1 ?? ''}',
          '${size?.$2 ?? ''}',
          if (_tagged) b.tags.join(';'),
        ]);
      }
    }
    return {'labels.csv': _csvBytes(rows)};
  }

  /// YOLO: `labels/<이미지 이름>.txt`에 `클래스번호 cx cy w h`(비율, 소수 6자리) + `classes.txt`.
  /// 폴리곤은 YOLO-seg(`클래스번호 x1 y1 x2 y2 ...`), 키포인트는 YOLO-pose(`0 cx cy w h x1 y1 v1 ...`).
  Map<String, Uint8List> _yolo(bool labeledOnly) {
    if (project.mode == LabelingMode.polygon) return _yoloSeg(labeledOnly);
    if (project.mode == LabelingMode.keypoint) return _yoloPose(labeledOnly);
    final out = <String, Uint8List>{};
    for (final (d, m) in _items(labeledOnly)) {
      final lines = [
        for (final b in _boxesOf(m))
          '${_boxClasses.indexOf(b.classLabel)} ${(b.x + b.w / 2).toStringAsFixed(6)} ${(b.y + b.h / 2).toStringAsFixed(6)} ${b.w.toStringAsFixed(6)} ${b.h.toStringAsFixed(6)}',
      ];
      out['labels/${_stem(nameOf(d.id))}.txt'] = _text(lines.isEmpty ? '' : '${lines.join('\n')}\n');
    }
    out['classes.txt'] = _text('${_boxClasses.join('\n')}\n');
    return out;
  }

  /// COCO: 상자마다 bbox [x, y, w, h](픽셀), area. 이미지 크기를 모르면 width/height 0, 좌표는 비율.
  Future<Map<String, Uint8List>> _cocoBoxes(bool labeledOnly) async {
    final images = <Map<String, dynamic>>[];
    final annotations = <Map<String, dynamic>>[];
    var imageId = 0;
    var annId = 0;
    for (final (d, m) in _items(labeledOnly)) {
      final size = await _imageSize(d);
      final (w, h) = size == null ? (1.0, 1.0) : (size.$1.toDouble(), size.$2.toDouble());
      images.add({'id': ++imageId, 'file_name': nameOf(d.id), 'width': size?.$1 ?? 0, 'height': size?.$2 ?? 0});
      for (final b in _boxesOf(m)) {
        final bw = b.w * w, bh = b.h * h;
        annotations.add({
          'id': ++annId,
          'image_id': imageId,
          'category_id': _boxClasses.indexOf(b.classLabel) + 1,
          'bbox': [_round(b.x * w), _round(b.y * h), _round(bw), _round(bh)],
          'area': _round(bw * bh),
          'iscrowd': 0,
          if (b.tags.isNotEmpty) 'attributes': {'tags': b.tags},
        });
      }
    }
    final doc = {
      'info': {'description': project.name, 'date_created': _now.toIso8601String(), 'version': '1.0', 'contributor': 'ZAE Labeler'},
      'images': images,
      'annotations': annotations,
      'categories': [
        for (var i = 0; i < _boxClasses.length; i++) {'id': i + 1, 'name': _boxClasses[i], 'supercategory': ''},
      ],
    };
    return {'annotations_coco.json': _text(jsonEncode(doc))};
  }

  static num _round(double v) => (v * 100).roundToDouble() / 100;

  static String _f6(double v) => v.toStringAsFixed(6);

  // ───────────────────────────────────────────────────────────────────────────
  // 폴리곤
  // ───────────────────────────────────────────────────────────────────────────

  /// 다각형마다 한 줄. points = `x1 y1;x2 y2;...` (이미지 크기를 알면 픽셀, 모르면 비율)
  Future<Map<String, Uint8List>> _polygonCsv(bool labeledOnly) async {
    final rows = <List<String>>[
      ['file_name', 'class', 'points', 'image_width', 'image_height', if (_tagged) 'tags'],
    ];
    for (final (d, m) in _items(labeledOnly)) {
      final size = await _imageSize(d);
      final (w, h) = size == null ? (1.0, 1.0) : (size.$1.toDouble(), size.$2.toDouble());
      final sw = '${size?.$1 ?? ''}', sh = '${size?.$2 ?? ''}';
      final polygons = _polygonsOf(m);
      if (polygons.isEmpty) rows.add([nameOf(d.id), '', '', sw, sh, if (_tagged) '']);
      for (final g in polygons) {
        final pts = size == null ? [for (final p in g.points) '${_f6(p.x)} ${_f6(p.y)}'] : [for (final p in g.points) '${_num(p.x * w)} ${_num(p.y * h)}'];
        rows.add([nameOf(d.id), g.classLabel, pts.join(';'), sw, sh, if (_tagged) g.tags.join(';')]);
      }
    }
    return {'labels.csv': _csvBytes(rows)};
  }

  Map<String, Uint8List> _yoloSeg(bool labeledOnly) {
    final out = <String, Uint8List>{};
    for (final (d, m) in _items(labeledOnly)) {
      final lines = [
        for (final g in _polygonsOf(m)) '${_boxClasses.indexOf(g.classLabel)} ${[for (final p in g.points) '${_f6(p.x)} ${_f6(p.y)}'].join(' ')}',
      ];
      out['labels/${_stem(nameOf(d.id))}.txt'] = _text(lines.isEmpty ? '' : '${lines.join('\n')}\n');
    }
    out['classes.txt'] = _text('${_boxClasses.join('\n')}\n');
    return out;
  }

  /// COCO: 다각형마다 segmentation [[x1, y1, x2, y2, ...]](픽셀), bbox, area(다각형 넓이).
  Future<Map<String, Uint8List>> _cocoPolygons(bool labeledOnly) async {
    final images = <Map<String, dynamic>>[];
    final annotations = <Map<String, dynamic>>[];
    var imageId = 0;
    var annId = 0;
    for (final (d, m) in _items(labeledOnly)) {
      final size = await _imageSize(d);
      final (w, h) = size == null ? (1.0, 1.0) : (size.$1.toDouble(), size.$2.toDouble());
      images.add({'id': ++imageId, 'file_name': nameOf(d.id), 'width': size?.$1 ?? 0, 'height': size?.$2 ?? 0});
      for (final g in _polygonsOf(m)) {
        final (l, t, r, b) = g.bounds;
        annotations.add({
          'id': ++annId,
          'image_id': imageId,
          'category_id': _boxClasses.indexOf(g.classLabel) + 1,
          'segmentation': [
            [
              for (final p in g.points) ...[_round(p.x * w), _round(p.y * h)],
            ],
          ],
          'bbox': [_round(l * w), _round(t * h), _round((r - l) * w), _round((b - t) * h)],
          'area': _round(PolygonShape.areaOf(g.points, w, h)),
          'iscrowd': 0,
          if (g.tags.isNotEmpty) 'attributes': {'tags': g.tags},
        });
      }
    }
    return {
      'annotations_coco.json': _text(
        jsonEncode(
          _cocoDoc(images, annotations, [
            for (var i = 0; i < _boxClasses.length; i++) {'id': i + 1, 'name': _boxClasses[i], 'supercategory': ''},
          ]),
        ),
      ),
    };
  }

  Map<String, dynamic> _cocoDoc(List<Map<String, dynamic>> images, List<Map<String, dynamic>> annotations, List<Map<String, dynamic>> categories) => {
    'info': {'description': project.name, 'date_created': _now.toIso8601String(), 'version': '1.0', 'contributor': 'ZAE Labeler'},
    'images': images,
    'annotations': annotations,
    'categories': categories,
  };

  // ───────────────────────────────────────────────────────────────────────────
  // 키포인트 (클래스 = 키포인트 이름, 객체는 한 종류 "object")
  // ───────────────────────────────────────────────────────────────────────────

  /// COCO 가시성: 0 = 없음, 1 = 가려짐, 2 = 보임
  static int _v(Keypoint? k) => k == null ? 0 : (k.visible ? 2 : 1);

  /// 객체마다 한 줄: file_name, instance, <이름>_x, <이름>_y, <이름>_v, ..., image_width, image_height
  Future<Map<String, Uint8List>> _keypointCsv(bool labeledOnly) async {
    final names = project.classes;
    final rows = <List<String>>[
      [
        'file_name',
        'instance',
        for (final n in names) ...['${n}_x', '${n}_y', '${n}_v'],
        'image_width',
        'image_height',
      ],
    ];
    for (final (d, m) in _items(labeledOnly)) {
      final size = await _imageSize(d);
      final (w, h) = size == null ? (1.0, 1.0) : (size.$1.toDouble(), size.$2.toDouble());
      final sw = '${size?.$1 ?? ''}', sh = '${size?.$2 ?? ''}';
      final instances = _instancesOf(m);
      if (instances.isEmpty)
        rows.add([
          nameOf(d.id),
          '',
          for (final _ in names) ...['', '', '0'],
          sw,
          sh,
        ]);
      for (var i = 0; i < instances.length; i++) {
        rows.add([
          nameOf(d.id),
          '${i + 1}',
          for (final n in names)
            if (instances[i][n] case final k?) ...[
              size == null ? _f6(k.x) : _num(k.x * w),
              size == null ? _f6(k.y) : _num(k.y * h),
              '${_v(k)}',
            ] else ...[
              '',
              '',
              '0',
            ],
          sw,
          sh,
        ]);
      }
    }
    return {'labels.csv': _csvBytes(rows)};
  }

  /// YOLO-pose: `0 cx cy w h x1 y1 v1 ...`(비율, 키포인트는 프로젝트 클래스 순서), classes.txt = object,
  /// keypoints.txt = 키포인트 이름(데이터셋 yaml의 kpt_shape: [N, 3]).
  Map<String, Uint8List> _yoloPose(bool labeledOnly) {
    final names = project.classes;
    final out = <String, Uint8List>{};
    for (final (d, m) in _items(labeledOnly)) {
      final lines = <String>[];
      for (final inst in _instancesOf(m)) {
        final (l, t, r, b) = inst.bounds!;
        final kps = [
          for (final n in names)
            if (inst[n] case final k?) '${_f6(k.x)} ${_f6(k.y)} ${_v(k)}' else '0 0 0',
        ];
        lines.add('0 ${_f6((l + r) / 2)} ${_f6((t + b) / 2)} ${_f6(r - l)} ${_f6(b - t)} ${kps.join(' ')}');
      }
      out['labels/${_stem(nameOf(d.id))}.txt'] = _text(lines.isEmpty ? '' : '${lines.join('\n')}\n');
    }
    out['classes.txt'] = _text('object\n');
    out['keypoints.txt'] = _text('${names.join('\n')}\n');
    return out;
  }

  /// COCO keypoints: 카테고리 하나("object", keypoints = 이름 목록), 객체마다 keypoints [x, y, v, ...], bbox(점을 감싸는 상자).
  Future<Map<String, Uint8List>> _cocoKeypoints(bool labeledOnly) async {
    final names = project.classes;
    final images = <Map<String, dynamic>>[];
    final annotations = <Map<String, dynamic>>[];
    var imageId = 0;
    var annId = 0;
    for (final (d, m) in _items(labeledOnly)) {
      final size = await _imageSize(d);
      final (w, h) = size == null ? (1.0, 1.0) : (size.$1.toDouble(), size.$2.toDouble());
      images.add({'id': ++imageId, 'file_name': nameOf(d.id), 'width': size?.$1 ?? 0, 'height': size?.$2 ?? 0});
      for (final inst in _instancesOf(m)) {
        final (l, t, r, b) = inst.bounds!;
        annotations.add({
          'id': ++annId,
          'image_id': imageId,
          'category_id': 1,
          'keypoints': [
            for (final n in names)
              if (inst[n] case final k?) ...[_round(k.x * w), _round(k.y * h), _v(k)] else ...[0, 0, 0],
          ],
          'num_keypoints': inst.points.where((k) => names.contains(k.name)).length,
          'bbox': [_round(l * w), _round(t * h), _round((r - l) * w), _round((b - t) * h)],
          'area': _round((r - l) * w * (b - t) * h),
          'iscrowd': 0,
        });
      }
    }
    return {
      'annotations_coco.json': _text(
        jsonEncode(
          _cocoDoc(images, annotations, [
            {'id': 1, 'name': 'object', 'supercategory': '', 'keypoints': names, 'skeleton': <List<int>>[]},
          ]),
        ),
      ),
    };
  }

  static String _mimeOf(String name) => switch (name.split('.').last) {
    'csv' => 'text/csv',
    'json' => 'application/json',
    'jsonl' => 'application/x-ndjson',
    'png' => 'image/png',
    'txt' => 'text/plain',
    _ => 'application/octet-stream',
  };

  // ───────────────────────────────────────────────────────────────────────────
  // 묶기
  // ───────────────────────────────────────────────────────────────────────────

  /// 선택한 형식으로 내보내기 파일을 만듭니다.
  /// 결과가 파일 하나면 그 파일 그대로(예: `프로젝트_labels.csv`), 아니면 ZIP(`프로젝트_export.zip`).
  Future<ExportArtifact> build(ExportOptions options) async {
    if (options.excludeIds.isNotEmpty) {
      final ex = options.excludeIds;
      return LabelExporter(
        project: project.copyWith(
          dataInfos: [
            for (final d in project.dataInfos)
              if (!ex.contains(d.id)) d,
          ],
        ),
        labels: {
          for (final e in labels.entries)
            if (!ex.contains(e.key)) e.key: e.value,
        },
        readData: readData,
        gridSize: gridSize,
        now: _now,
      ).build(ExportOptions(formats: options.formats, includeData: options.includeData, labeledOnly: options.labeledOnly, approvedOnly: options.approvedOnly));
    }
    if (options.approvedOnly) {
      final approved = {
        for (final e in labels.entries)
          if (project.review[e.key]?.status == ReviewStatus.approved) e.key: e.value,
      };
      return LabelExporter(
        project: project,
        labels: approved,
        readData: readData,
        gridSize: gridSize,
        now: _now,
      ).build(ExportOptions(formats: options.formats, includeData: options.includeData));
    }
    final formats = [
      for (final f in ExportFormat.values)
        if (options.formats.contains(f) && f.supports(project.mode)) f,
    ];
    if (formats.isEmpty) throw ArgumentError('No export format selected for ${project.mode.name}');

    final files = <String, Uint8List>{};
    final multiple = formats.length > 1;
    for (final f in formats) {
      final made = await _filesFor(f, options.labeledOnly);
      for (final e in made.entries) {
        // 여러 형식을 고르면 형식마다 폴더를 나눠 이름이 겹치지 않게 합니다.
        files[multiple ? '${f.name}/${e.key}' : e.key] = e.value;
      }
    }
    if (options.includeData) {
      for (final d in project.dataInfos) {
        if (options.labeledOnly && !_hasLabel(labels[d.id])) continue;
        final b = await _bytes(d);
        if (b != null) files['data/${nameOf(d.id)}'] = b;
      }
    }

    if (files.length == 1 && !formats.first.embedsData) {
      final e = files.entries.single;
      final ext = e.key.split('.').last;
      final stem = _stem(e.key.split('/').last);
      return ExportArtifact('${_baseName}_$stem.$ext', e.value, _mimeOf(e.key));
    }

    final archive = Archive();
    for (final e in files.entries) {
      archive.addFile(ArchiveFile(e.key, e.value.length, e.value));
    }
    return ExportArtifact('${_baseName}_export.zip', Uint8List.fromList(ZipEncoder().encode(archive)), 'application/zip');
  }
}

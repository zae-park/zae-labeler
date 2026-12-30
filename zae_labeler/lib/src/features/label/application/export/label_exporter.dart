// lib/src/features/label/application/export/label_exporter.dart
//
// 라벨 내보내기. 사용자가 고른 형식(여러 개 가능)으로 파일을 만들고, 하나면 그 파일을, 여럿이거나
// 원본 데이터를 포함하면 ZIP 하나로 묶어 돌려줍니다.
//
// 모든 처리는 순수 Dart라서 브라우저에서 그대로 동작합니다(서버·업로드 없음).
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../../../core/models/data/data_info.dart';
import '../../../../core/models/data/file_type.dart';
import '../../../../core/models/label/data_compatibility.dart';
import '../../../../core/models/label/label_taxonomy.dart';
import '../../../../core/models/label/label_model.dart';
import '../../../../core/models/project/project_model.dart';
import '../../../datasource/datasource.dart' show decodeText;
import 'image_codec.dart';

part 'formats/general_formats.dart';
part 'formats/span_formats.dart';
part 'formats/segmentation_formats.dart';
part 'formats/box_formats.dart';
part 'formats/polygon_formats.dart';
part 'formats/keypoint_formats.dart';
part 'formats/interop_formats.dart';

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

  /// Pascal VOC XML: 이미지마다 Annotations/<이름>.xml (바운딩 박스, 픽셀 좌표)
  vocXml,

  /// CoNLL: 토큰마다 `토큰<TAB>BIO 태그` (텍스트 구간)
  conll,

  /// Label Studio JSON: 다른 라벨링 도구로 옮기기
  labelStudio,

  /// Hugging Face datasets: 이미지 + metadata.jsonl(분류·박스) / tokens·ner_tags(텍스트 구간)
  huggingFace,
}

extension ExportFormatInfo on ExportFormat {
  /// [mode]에서 쓸 수 있는지.
  bool supports(LabelingMode mode) => switch (this) {
    ExportFormat.appJson => true,
    ExportFormat.csv || ExportFormat.jsonl => mode != LabelingMode.singleClassSegmentation && mode != LabelingMode.multiClassSegmentation,
    ExportFormat.yolo => mode == LabelingMode.boundingBox || mode == LabelingMode.polygon || mode == LabelingMode.keypoint,
    ExportFormat.vocXml => mode == LabelingMode.boundingBox,
    ExportFormat.conll => mode == LabelingMode.textSpan,
    ExportFormat.labelStudio =>
      mode == LabelingMode.singleClassification ||
          mode == LabelingMode.multiClassification ||
          mode == LabelingMode.boundingBox ||
          mode == LabelingMode.polygon ||
          mode == LabelingMode.keypoint ||
          mode == LabelingMode.textSpan,
    ExportFormat.huggingFace =>
      mode == LabelingMode.singleClassification ||
          mode == LabelingMode.multiClassification ||
          mode == LabelingMode.boundingBox ||
          mode == LabelingMode.textSpan,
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
  bool get embedsData => this == ExportFormat.classFolders || this == ExportFormat.huggingFace;

  /// 원본 이미지 크기를 알면 더 정확해지는 형식(없으면 격자 크기로).
  bool get usesImageSize =>
      this == ExportFormat.maskPng ||
      this == ExportFormat.coco ||
      this == ExportFormat.csv ||
      this == ExportFormat.vocXml ||
      this == ExportFormat.labelStudio ||
      this == ExportFormat.huggingFace;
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
    if (v is Set) {
      return [
        for (final c in project.classes)
          if (v.contains(c)) c,
        for (final c in v.whereType<String>())
          if (!project.classes.contains(c)) c,
      ];
    }
    return const [];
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

  /// 프로젝트에 태그가 있으면 CSV에 `tags` 열(`;`로 구분)을 더합니다. 없으면 기존 열 그대로.
  bool get _tagged => project.tags.isNotEmpty;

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
    ExportFormat.vocXml => await _vocXml(labeledOnly),
    ExportFormat.conll => await _conll(labeledOnly),
    ExportFormat.labelStudio => await _labelStudio(labeledOnly),
    ExportFormat.huggingFace => await _huggingFace(labeledOnly),
  };

  // ───────────────────────────────────────────────────────────────────────────
  // 바운딩 박스
  // ───────────────────────────────────────────────────────────────────────────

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

  Map<String, dynamic> _cocoDoc(List<Map<String, dynamic>> images, List<Map<String, dynamic>> annotations, List<Map<String, dynamic>> categories) => {
    'info': {'description': project.name, 'date_created': _now.toIso8601String(), 'version': '1.0', 'contributor': 'ZAE Labeler'},
    'images': images,
    'annotations': annotations,
    'categories': categories,
  };

  // ───────────────────────────────────────────────────────────────────────────
  // 키포인트 (클래스 = 키포인트 이름, 객체는 한 종류 "object")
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
          // 확인한 뒤 라벨이 바뀐 항목은 빼고, 확인한 그대로인 것만
          if (project.review.isApproved(e.key, e.value)) e.key: e.value,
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

bool _hasLabel(LabelModel? m) {
  final v = m?.label;
  if (v == null) return false;
  if (v is String) return v.isNotEmpty;
  if (v is Set) return v.isNotEmpty;
  if (v is CrossDataPair) return v.relation.isNotEmpty;
  if (v is SegmentationData) return v.isNotEmpty;
  if (v is List) return v.isNotEmpty;
  return true;
}

String _csvCell(String s) => RegExp(r'[",\n\r]').hasMatch(s) ? '"${s.replaceAll('"', '""')}"' : s;

String _csvRow(List<String> cells) => cells.map(_csvCell).join(',');

/// UTF-8 BOM: 엑셀에서 한글이 깨지지 않도록.
Uint8List _csvBytes(List<List<String>> rows) => Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('${rows.map(_csvRow).join('\r\n')}\r\n')]);

Uint8List _text(String s) => Uint8List.fromList(utf8.encode(s));

List<BoundingBox> _boxesOf(LabelModel? m) => m is BoundingBoxLabelModel ? m.boxes : const [];

List<PolygonShape> _polygonsOf(LabelModel? m) => m is PolygonLabelModel ? m.polygons.where((g) => g.isValid).toList() : const [];

List<KeypointInstance> _instancesOf(LabelModel? m) => m is KeypointLabelModel ? m.instances.where((i) => !i.isEmpty).toList() : const [];

/// 소수 2자리까지, 정수면 정수로.
String _num(double v) {
  final r = (v * 100).roundToDouble() / 100;
  if (r == r.roundToDouble()) return r.toStringAsFixed(0);
  return r.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
}

num _round(double v) => (v * 100).roundToDouble() / 100;

String _f6(double v) => v.toStringAsFixed(6);

// ───────────────────────────────────────────────────────────────────────────
// 폴리곤
// ───────────────────────────────────────────────────────────────────────────

String _mimeOf(String name) => switch (name.split('.').last) {
  'csv' => 'text/csv',
  'json' => 'application/json',
  'jsonl' => 'application/x-ndjson',
  'png' => 'image/png',
  'txt' => 'text/plain',
  'xml' => 'application/xml',
  'conll' => 'text/plain',
  _ => 'application/octet-stream',
};

// ───────────────────────────────────────────────────────────────────────────
// 묶기
// ───────────────────────────────────────────────────────────────────────────

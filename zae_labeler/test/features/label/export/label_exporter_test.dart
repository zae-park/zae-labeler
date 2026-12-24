// test/features/label/export/label_exporter_test.dart
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/label/application/export/image_codec.dart';
import 'package:zae_labeler/src/features/label/application/export/label_exporter.dart';

final _t = DateTime(2025, 1, 1);

Project _project(LabelingMode mode, List<String> files, {List<String> classes = const ['cat', 'dog']}) => Project(
  id: 'p1',
  name: 'My Proj',
  mode: mode,
  classes: classes,
  dataInfos: [for (var i = 0; i < files.length; i++) DataInfo(id: 'd$i', fileName: files[i])],
);

/// 8비트 그레이 PNG를 풀어서 (w, h, 픽셀)로.
(int, int, Uint8List) _decodeGrayPng(Uint8List png) {
  final (w, h) = imageSizeOf(png)!;
  final idat = BytesBuilder();
  var i = 8;
  while (i < png.length) {
    final len = (png[i] << 24) | (png[i + 1] << 16) | (png[i + 2] << 8) | png[i + 3];
    final type = String.fromCharCodes(png.sublist(i + 4, i + 8));
    if (type == 'IDAT') idat.add(png.sublist(i + 8, i + 8 + len));
    i += 12 + len;
  }
  final raw = const ZLibDecoder().decodeBytes(idat.takeBytes());
  final px = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    expect(raw[y * (w + 1)], 0, reason: 'filter None');
    px.setRange(y * w, (y + 1) * w, raw, y * (w + 1) + 1);
  }
  return (w, h, px);
}

Map<String, Uint8List> _unzip(Uint8List zip) => {
  for (final f in ZipDecoder().decodeBytes(zip).files)
    if (f.isFile) f.name: f.content,
};

String _csv(Uint8List b) {
  expect(b.sublist(0, 3), [0xEF, 0xBB, 0xBF], reason: 'Excel용 UTF-8 BOM');
  return utf8.decode(b.sublist(3));
}

void main() {
  group('형식 목록', () {
    test('모드별로 맞는 형식만', () {
      expect(exportFormatsFor(LabelingMode.singleClassification), containsAll([ExportFormat.csv, ExportFormat.oneHotCsv, ExportFormat.classFolders]));
      expect(exportFormatsFor(LabelingMode.multiClassification), isNot(contains(ExportFormat.classFolders)));
      expect(exportFormatsFor(LabelingMode.crossClassification), contains(ExportFormat.pairCsv));
      expect(exportFormatsFor(LabelingMode.multiClassSegmentation), [ExportFormat.appJson, ExportFormat.maskPng, ExportFormat.coco]);
      for (final m in LabelingMode.values) {
        expect(exportFormatsFor(m), contains(defaultExportFormat(m)));
      }
    });
  });

  group('분류', () {
    final project = _project(LabelingMode.singleClassification, ['a.png', 'b,"x".png', 'a.png', 'c.png']);
    final labels = <String, LabelModel>{
      'd0': SingleClassificationLabelModel(dataId: 'd0', label: 'cat', labeledAt: _t),
      'd1': SingleClassificationLabelModel(dataId: 'd1', label: 'dog', labeledAt: _t),
      'd2': SingleClassificationLabelModel(dataId: 'd2', label: 'cat', labeledAt: _t),
    };
    LabelExporter exporter() => LabelExporter(project: project, labels: labels, readData: (d) async => Uint8List.fromList(utf8.encode('bytes-${d.id}')));

    test('CSV 하나면 파일 그대로: 따옴표·쉼표 이스케이프, 같은 이름은 (2), 라벨 없는 항목 제외', () async {
      final a = await exporter().build(const ExportOptions(formats: {ExportFormat.csv}));
      expect(a.fileName, 'My_Proj_labels.csv');
      expect(a.mimeType, 'text/csv');
      expect(_csv(a.bytes).trim().split('\r\n'), ['file_name,label', 'a.png,cat', '"b,""x"".png",dog', 'a (2).png,cat']);
    });

    test('라벨 없는 항목 포함 옵션', () async {
      final a = await exporter().build(const ExportOptions(formats: {ExportFormat.csv}, labeledOnly: false));
      expect(_csv(a.bytes).trim().split('\r\n').last, 'c.png,');
    });

    test('원-핫 CSV와 JSONL', () async {
      final oh = await exporter().build(const ExportOptions(formats: {ExportFormat.oneHotCsv}));
      expect(_csv(oh.bytes).trim().split('\r\n').take(2), ['file_name,cat,dog', 'a.png,1,0']);
      final jl = await exporter().build(const ExportOptions(formats: {ExportFormat.jsonl}));
      expect(jsonDecode(utf8.decode(jl.bytes).split('\n').first), {'file_name': 'a.png', 'label': 'cat'});
    });

    test('클래스별 폴더: 원본을 클래스 폴더에 넣은 ZIP', () async {
      final a = await exporter().build(const ExportOptions(formats: {ExportFormat.classFolders}));
      expect(a.fileName, 'My_Proj_export.zip');
      final files = _unzip(a.bytes);
      expect(files.keys.toSet(), {'cat/a.png', 'dog/b,"x".png', 'cat/a (2).png'});
      expect(utf8.decode(files['cat/a.png']!), 'bytes-d0');
    });

    test('여러 형식 + 원본 포함이면 형식별 폴더와 data/가 든 ZIP', () async {
      final a = await exporter().build(const ExportOptions(formats: {ExportFormat.csv, ExportFormat.appJson}, includeData: true));
      final files = _unzip(a.bytes);
      expect(files.keys, containsAll(['csv/labels.csv', 'appJson/labels.json', 'data/a.png', 'data/a (2).png']));
      expect(files.keys, isNot(contains('data/c.png')), reason: '라벨 있는 항목만');
      final doc = jsonDecode(utf8.decode(files['appJson/labels.json']!));
      expect(doc['format'], 'zae-labeler');
      expect((doc['labels'] as List).length, 3);
    });

    test('다중 분류 CSV는 ;로, 원-핫은 클래스마다', () async {
      final p = _project(LabelingMode.multiClassification, ['x.png']);
      final a = await LabelExporter(
        project: p,
        labels: {
          'd0': MultiClassificationLabelModel(dataId: 'd0', label: {'dog', 'cat'}, labeledAt: _t),
        },
        readData: (_) async => null,
      ).build(const ExportOptions(formats: {ExportFormat.csv}));
      expect(_csv(a.bytes).trim().split('\r\n'), ['file_name,labels', 'x.png,cat;dog']);
    });
  });

  test('교차 분류: 쌍 CSV', () async {
    final p = _project(LabelingMode.crossClassification, ['a.png', 'b.png']);
    final a = await LabelExporter(
      project: p,
      labels: {
        'd0_d1': CrossClassificationLabelModel(
          dataId: 'd0_d1',
          label: const CrossDataPair(sourceId: 'd0', targetId: 'd1', relation: 'cat'),
          labeledAt: _t,
        ),
      },
      readData: (_) async => null,
    ).build(const ExportOptions(formats: {ExportFormat.pairCsv}));
    expect(_csv(a.bytes).trim().split('\r\n'), ['source,target,relation', 'a.png,b.png,cat']);
  });

  group('세그멘테이션', () {
    // 64×32 PNG (원본 크기를 읽어 마스크를 맞추는지)
    final source = encodeGrayPng(64, 32, Uint8List(64 * 32));
    final p = _project(LabelingMode.multiClassSegmentation, ['img.png'], classes: const ['road', 'car']);
    final labels = <String, LabelModel>{
      'd0': MultiClassSegmentationLabelModel(
        dataId: 'd0',
        labeledAt: _t,
        label: const SegmentationData(
          segments: {
            'road': Segment(indices: {(0, 0)}, classLabel: 'road'),
            'car': Segment(indices: {(31, 31)}, classLabel: 'car'),
          },
        ),
      ),
    };
    LabelExporter exporter() => LabelExporter(project: p, labels: labels, readData: (_) async => source);

    test('마스크 PNG: 원본 크기, 픽셀 값 = 클래스 번호, classes.csv', () async {
      final files = _unzip((await exporter().build(const ExportOptions(formats: {ExportFormat.maskPng}))).bytes);
      final (w, h, px) = _decodeGrayPng(files['masks/img.png']!);
      expect((w, h), (64, 32));
      expect(px[0], 1, reason: '격자 (0,0) → road = 1');
      expect(px[1], 1, reason: '가로 2배로 늘어남');
      expect(px[2], 0);
      expect(px[31 * 64 + 63], 2, reason: '격자 (31,31) → car = 2');
      expect(_csv(files['masks/classes.csv']!).trim().split('\r\n'), ['value,class', '0,_background_', '1,road', '2,car']);
    });

    test('원본 크기를 모르면 격자 크기(32×32)', () async {
      final files = _unzip(
        (await LabelExporter(project: p, labels: labels, readData: (_) async => null).build(const ExportOptions(formats: {ExportFormat.maskPng}))).bytes,
      );
      final (w, h, _) = _decodeGrayPng(files['masks/img.png']!);
      expect((w, h), (32, 32));
    });

    test('고해상도 라벨(128): 라벨 해상도로 늘리고, 크기를 모르면 128×128', () async {
      final fine = <String, LabelModel>{
        'd0': MultiClassSegmentationLabelModel(
          dataId: 'd0',
          labeledAt: _t,
          label: const SegmentationData(
            gridSize: 128,
            segments: {
              'car': Segment(indices: {(126, 0), (127, 0)}, classLabel: 'car'),
            },
          ),
        ),
      };
      var files = _unzip(
        (await LabelExporter(project: p, labels: fine, readData: (_) async => source).build(const ExportOptions(formats: {ExportFormat.maskPng}))).bytes,
      );
      var (w, h, px) = _decodeGrayPng(files['masks/img.png']!);
      expect((w, h), (64, 32));
      expect(px[63], 2, reason: '128칸 중 마지막 열 → 64px 중 마지막 열');
      expect(px[62], 0);
      files = _unzip(
        (await LabelExporter(project: p, labels: fine, readData: (_) async => null).build(const ExportOptions(formats: {ExportFormat.maskPng}))).bytes,
      );
      (w, h, px) = _decodeGrayPng(files['masks/img.png']!);
      expect((w, h), (128, 128));
    });

    test('COCO: 이미지·카테고리·RLE 주석', () async {
      final a = await exporter().build(const ExportOptions(formats: {ExportFormat.coco}));
      expect(a.fileName, 'My_Proj_annotations_coco.json');
      final doc = jsonDecode(utf8.decode(a.bytes));
      expect(doc['images'], [
        {'id': 1, 'file_name': 'img.png', 'width': 64, 'height': 32},
      ]);
      expect([for (final c in doc['categories']) c['name']], ['road', 'car']);
      final anns = doc['annotations'] as List;
      expect(anns, hasLength(2));
      final road = anns.firstWhere((a) => a['category_id'] == 1);
      expect(road['area'], 2);
      expect(road['bbox'], [0, 0, 2, 1]);
      final counts = (road['segmentation']['counts'] as List).cast<int>();
      expect(counts.fold<int>(0, (s, c) => s + c), 64 * 32, reason: 'RLE 합 = 전체 픽셀');
      expect(counts.take(2), [0, 1], reason: 'column-major: (0,0)부터 1픽셀 켜짐');
    });
  });

  group('이미지 크기 읽기', () {
    test('PNG / GIF / JPEG / 알 수 없음', () {
      expect(imageSizeOf(encodeGrayPng(7, 3, Uint8List(21))), (7, 3));
      expect(imageSizeOf(Uint8List.fromList([...'GIF89a'.codeUnits, 10, 0, 20, 0])), (10, 20));
      final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 4, 0, 0, 0xFF, 0xC0, 0, 11, 8, 0, 50, 0, 120, 3, 0, 0, 0]);
      expect(imageSizeOf(jpeg), (120, 50));
      expect(imageSizeOf(Uint8List.fromList([1, 2, 3])), isNull);
    });
  });
}

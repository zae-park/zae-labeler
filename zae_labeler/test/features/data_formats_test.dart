// test/features/data_formats_test.dart
//
// 데이터 형식 확장: 다른 도구 라벨 가져오기(YOLO·VOC·Label Studio·ZIP), 새 내보내기(VOC·CoNLL·Label Studio·HF),
// 새 확장자(AVIF·TIFF·TSV), ZIP으로 데이터 한 번에 추가.
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/label/data_compatibility.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/datasource/datasource.dart';
import 'package:zae_labeler/src/features/datasource/domain/unified_data_decoder.dart';
import 'package:zae_labeler/src/features/label/application/export/image_codec.dart';
import 'package:zae_labeler/src/features/label/application/export/label_exporter.dart';
import 'package:zae_labeler/src/features/label/application/label_use_cases.dart';
import 'package:zae_labeler/src/features/project/application/project_editor_provider.dart';
import 'package:zae_labeler/src/features/review/domain/prediction_import.dart';
import 'package:zae_labeler/src/infra/drop/file_drop.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/infra/repositories/label_repository.dart';
import 'package:zae_labeler/src/infra/repositories/project_repository.dart';

import '../support/in_memory_storage_helper.dart';

final _t = DateTime(2026, 1, 1);
Uint8List _b(String s) => Uint8List.fromList(utf8.encode(s));

Uint8List _zip(Map<String, String> files) {
  final a = Archive();
  for (final e in files.entries) {
    a.addFile(ArchiveFile(e.key, utf8.encode(e.value).length, utf8.encode(e.value)));
  }
  return Uint8List.fromList(ZipEncoder().encode(a));
}

Project _project(LabelingMode mode, {List<String> classes = const ['car', 'person'], List<DataInfo>? data}) => Project(
  id: 'p',
  name: 'P',
  mode: mode,
  classes: classes,
  dataInfos: data ?? const [DataInfo(id: 'd0', fileName: 'img0.png'), DataInfo(id: 'd1', fileName: 'sub/img1.jpg')],
);

List<BoundingBox> _boxes(PredictionPlan p, String id) => (p.labels[id] as BoundingBoxLabelModel).boxes;

void main() {
  group('YOLO 가져오기', () {
    test('ZIP 안의 labels/*.txt와 classes.txt로 상자를 만든다(파일 이름 줄기로 맞춤)', () {
      final zip = _zip({
        'classes.txt': 'person\ncar\n',
        'labels/img0.txt': '0 0.5 0.5 0.2 0.4\n1 0.25 0.25 0.1 0.1\n',
        'labels/img1.txt': '',
        'labels/missing.txt': '0 0.5 0.5 0.1 0.1',
        '__MACOSX/labels/._img0.txt': 'junk',
      });
      final plan = parsePredictionFiles(_project(LabelingMode.boundingBox), [('yolo.zip', zip)]);
      expect(plan.format, PredictionFormat.yolo);
      final boxes = _boxes(plan, 'd0');
      expect([for (final b in boxes) b.classLabel], ['person', 'car']);
      expect((boxes.first.x, boxes.first.y, boxes.first.w, boxes.first.h), (0.4, 0.3, 0.2, 0.4));
      expect(plan.labels.containsKey('d1'), isFalse); // 빈 파일 = 상자 없음
      expect(plan.unmatched, ['labels/missing.txt']);
    });

    test('data.yaml names(맵·목록)와 클래스 파일이 없으면 프로젝트 클래스 순서', () {
      final p = _project(LabelingMode.boundingBox, classes: const ['car', 'bus', 'truck']);
      final map = parsePredictionFiles(p, [('data.yaml', _b('path: .\nnames:\n  0: bus\n  1: truck\n')), ('img0.txt', _b('1 0.5 0.5 0.2 0.2'))]);
      expect(_boxes(map, 'd0').single.classLabel, 'truck');
      final inline = parsePredictionFiles(p, [('data.yaml', _b("names: ['bus', 'truck']")), ('img0.txt', _b('0 0.5 0.5 0.2 0.2'))]);
      expect(_boxes(inline, 'd0').single.classLabel, 'bus');
      final fallback = parsePredictionFiles(p, [('img0.txt', _b('2 0.5 0.5 0.2 0.2'))]);
      expect(_boxes(fallback, 'd0').single.classLabel, 'truck');
      // 프로젝트에 없는 클래스는 "새 클래스"로 모은다
      final unknown = parsePredictionFiles(p, [('classes.txt', _b('dragon')), ('img0.txt', _b('0 0.5 0.5 0.2 0.2'))]);
      expect(unknown.newClasses, ['dragon']);
      expect(unknown.usesNewClasses, {'d0'});
      expect(_boxes(unknown, 'd0').single.classLabel, 'dragon');
      expect(unknown.invalid, isEmpty);
    });

    test('YOLO-seg는 다각형, YOLO-pose는 키포인트로', () {
      final seg = parsePredictionFiles(_project(LabelingMode.polygon), [('img0.txt', _b('0 0.1 0.1 0.5 0.1 0.3 0.4'))]);
      final g = (seg.labels['d0'] as PolygonLabelModel).polygons.single;
      expect(g.classLabel, 'car');
      expect([for (final p in g.points) (p.x, p.y)], [(0.1, 0.1), (0.5, 0.1), (0.3, 0.4)]);

      final pose = parsePredictionFiles(_project(LabelingMode.keypoint, classes: const ['nose', 'tail']), [
        ('img0.txt', _b('0 0.5 0.5 0.4 0.4 0.4 0.4 2 0 0 0')),
      ]);
      final inst = (pose.labels['d0'] as KeypointLabelModel).instances.single;
      expect([for (final k in inst.points) (k.name, k.x, k.y)], [('nose', 0.4, 0.4)]);
    });
  });

  test('Pascal VOC XML: 픽셀 상자를 이미지 크기로 나눈다', () {
    const xml = '''<annotation><filename>img0.png</filename><size><width>200</width><height>100</height><depth>3</depth></size>
<object><name>car</name><bndbox><xmin>20</xmin><ymin>10</ymin><xmax>120</xmax><ymax>60</ymax></bndbox></object></annotation>''';
    final plan = parsePredictionFiles(_project(LabelingMode.boundingBox), [('Annotations/img0.xml', _b(xml))]);
    expect(plan.format, PredictionFormat.voc);
    final b = _boxes(plan, 'd0').single;
    expect((b.classLabel, b.x, b.y, b.w, b.h), ('car', 0.1, 0.1, 0.5, 0.5));
  });

  group('Label Studio 가져오기', () {
    test('상자(백분율)·업로드 접두사 붙은 이름, 취소한 주석은 건너뛰고 예측으로 대신', () {
      final tasks = [
        {
          'data': {'image': '/data/upload/3/1a2b3c4d-img0.png'},
          'annotations': [
            {
              'result': [
                {
                  'type': 'rectanglelabels',
                  'value': {
                    'x': 10,
                    'y': 20,
                    'width': 50,
                    'height': 40,
                    'rectanglelabels': ['person'],
                  },
                },
              ],
            },
          ],
        },
        {
          'data': {'image': 'img1.jpg'},
          'annotations': [
            {'was_cancelled': true, 'result': []},
          ],
          'predictions': [
            {
              'result': [
                {
                  'type': 'rectanglelabels',
                  'value': {
                    'x': 0,
                    'y': 0,
                    'width': 10,
                    'height': 10,
                    'rectanglelabels': ['car'],
                  },
                },
              ],
            },
          ],
        },
      ];
      final plan = parsePredictionFiles(_project(LabelingMode.boundingBox), [('export.json', _b(jsonEncode(tasks)))]);
      expect(plan.format, PredictionFormat.labelStudio);
      final b = _boxes(plan, 'd0').single;
      expect((b.classLabel, b.x, b.y, b.w, b.h), ('person', 0.1, 0.2, 0.5, 0.4));
      expect(_boxes(plan, 'd1').single.classLabel, 'car');
    });

    test('분류(choices)·텍스트 구간(labels)', () {
      final cls = parsePredictionFiles(_project(LabelingMode.singleClassification), [
        (
          'ls.json',
          _b(
            jsonEncode([
              {
                'data': {'image': 'img0.png'},
                'annotations': [
                  {
                    'result': [
                      {
                        'type': 'choices',
                        'value': {
                          'choices': ['car'],
                        },
                      },
                    ],
                  },
                ],
              },
            ]),
          ),
        ),
      ]);
      expect((cls.labels['d0'] as SingleClassificationLabelModel).label, 'car');

      final text = parsePredictionFiles(
        _project(
          LabelingMode.textSpan,
          classes: const ['PER'],
          data: const [DataInfo(id: 't0', fileName: 'a.txt')],
        ),
        [
          (
            'ls.json',
            _b(
              jsonEncode([
                {
                  'data': {'text': 'Kim went', 'file_name': 'a.txt'},
                  'annotations': [
                    {
                      'result': [
                        {
                          'type': 'labels',
                          'value': {
                            'start': 0,
                            'end': 3,
                            'text': 'Kim',
                            'labels': ['PER'],
                          },
                        },
                      ],
                    },
                  ],
                },
              ]),
            ),
          ),
        ],
      );
      final sp = (text.labels['t0'] as TextSpanLabelModel).spans.single;
      expect((sp.start, sp.end, sp.classLabel), (0, 3, 'PER'));
    });
  });

  test('여러 파일 중 하나가 틀리면 그 파일만 형식 오류로 남긴다', () {
    final plan = parsePredictionFiles(_project(LabelingMode.boundingBox), [('bad.json', _b('{oops')), ('img0.txt', _b('0 0.5 0.5 0.2 0.2'))]);
    expect(plan.labels.keys, ['d0']);
    expect(plan.invalid.single.$1, 'bad.json');
  });

  group('내보내기 → 가져오기 왕복', () {
    final png = encodeGrayPng(200, 100, Uint8List(200 * 100));
    final project = _project(LabelingMode.boundingBox);
    final labels = {
      'd0': BoundingBoxLabelModel(
        dataId: 'd0',
        labeledAt: _t,
        label: const [
          BoundingBox(classLabel: 'person', x: 0.1, y: 0.2, w: 0.5, h: 0.4),
          BoundingBox(classLabel: 'car', x: 0, y: 0, w: 0.25, h: 0.5),
        ],
      ),
    };
    LabelExporter exporter() => LabelExporter(project: project, labels: labels, readData: (d) async => d.id == 'd0' ? png : null, now: _t);
    void sameBoxes(PredictionPlan plan) {
      final got = _boxes(plan, 'd0');
      expect([for (final b in got) (b.classLabel, b.x, b.y, b.w, b.h)], [for (final b in labels['d0']!.boxes) (b.classLabel, b.x, b.y, b.w, b.h)]);
    }

    for (final f in [ExportFormat.vocXml, ExportFormat.yolo, ExportFormat.labelStudio]) {
      test('${f.name}: 내보낸 파일을 그대로 다시 가져오면 같은 상자', () async {
        final a = await exporter().build(ExportOptions(formats: {f}));
        sameBoxes(parsePredictionFiles(project, [(a.fileName, a.bytes)]));
      });
    }

    test('VOC XML 내용: 픽셀 좌표와 이미지 크기', () async {
      final a = await exporter().build(const ExportOptions(formats: {ExportFormat.vocXml}));
      expect(a.fileName, endsWith('_img0.xml')); // 이미지 하나면 ZIP 없이 XML 하나
      final xml = utf8.decode(a.bytes);
      expect(xml, contains('<filename>img0.png</filename>'));
      expect(xml, contains('<width>200</width>'));
      expect(xml, contains('<name>person</name>'));
      expect(xml, contains('<xmin>20</xmin>'));
      expect(xml, contains('<xmax>120</xmax>'));
    });

    test('Hugging Face: 이미지 + metadata.jsonl(objects.bbox 픽셀·category 번호)', () async {
      final a = await exporter().build(const ExportOptions(formats: {ExportFormat.huggingFace}));
      final files = {for (final x in ZipDecoder().decodeBytes(a.bytes).files) x.name: x.content};
      expect(files['data/img0.png'], png);
      final row = jsonDecode(utf8.decode(files['data/metadata.jsonl']!).trim());
      expect(row['file_name'], 'img0.png');
      expect(row['objects']['bbox'].first, [20, 20, 100, 40]);
      expect(row['objects']['category'], [1, 0]);
    });
  });

  group('텍스트 구간 내보내기', () {
    final project = _project(
      LabelingMode.textSpan,
      classes: const ['PER', 'LOC'],
      data: const [DataInfo(id: 't0', fileName: 'a.txt')],
    );
    const text = 'Kim Min went to New York.\nBye';
    final labels = {
      't0': TextSpanLabelModel(
        dataId: 't0',
        labeledAt: _t,
        label: const [
          EntitySpan(start: 0, end: 7, classLabel: 'PER'),
          EntitySpan(start: 16, end: 24, classLabel: 'LOC'),
        ],
      ),
    };
    LabelExporter exporter() => LabelExporter(project: project, labels: labels, readData: (_) async => _b(text), now: _t);

    test('CoNLL: 토큰마다 BIO 태그, 줄마다 빈 줄', () async {
      final a = await exporter().build(const ExportOptions(formats: {ExportFormat.conll}));
      expect(a.fileName, endsWith('.conll'));
      final lines = utf8.decode(a.bytes).split('\n');
      expect(lines.take(9), ['# a.txt', 'Kim\tB-PER', 'Min\tI-PER', 'went\tO', 'to\tO', 'New\tB-LOC', 'York\tI-LOC', '.\tO', '']);
      expect(lines[9], 'Bye\tO');
    });

    test('Hugging Face: tokens·ner_tags', () async {
      final a = await exporter().build(const ExportOptions(formats: {ExportFormat.huggingFace}));
      final files = {for (final x in ZipDecoder().decodeBytes(a.bytes).files) x.name: utf8.decode(x.content)};
      final row = jsonDecode(files['data.jsonl']!.trim());
      expect(row['tokens'].take(3), ['Kim', 'Min', 'went']);
      expect(row['ner_tags'].take(3), ['B-PER', 'I-PER', 'O']);
    });
  });

  test('적용: 확정 라벨로 가져오면 AI 제안 표시를 남기지 않는다', () async {
    final storage = InMemoryStorageHelper();
    final labels = LabelUseCases.from(LabelRepository(storageHelper: storage), ProjectRepository(storageHelper: storage, files: MemoryLocalFileStore()));
    final project = _project(LabelingMode.boundingBox).copyWith(review: ProjectReview.empty.set('d0', const ReviewMark(ReviewStatus.aiSuggested, 'old')));
    final plan = parsePredictionFiles(project, [('img0.txt', _b('0 0.5 0.5 0.2 0.2'))]);
    Map<String, ReviewMark?>? marked;
    final r = await applyPredictionPlan(
      project: project,
      plan: plan,
      labeledIds: const {},
      overwrite: false,
      labels: labels,
      markReview: (_, m) async => marked = m,
      source: 'img0.txt',
      asSuggestion: false,
    );
    expect(r.imported, 1);
    expect(marked, {'d0': null});
  });

  test('적용: 새 클래스는 먼저 프로젝트에 더하고, 더하지 않으면 그 항목만 건너뛴다', () async {
    final storage = InMemoryStorageHelper();
    final labels = LabelUseCases.from(LabelRepository(storageHelper: storage), ProjectRepository(storageHelper: storage, files: MemoryLocalFileStore()));
    final project = _project(LabelingMode.boundingBox);
    final plan = parsePredictionFiles(project, [
      ('classes.txt', _b('car\ntruck\nbus')),
      ('img0.txt', _b('0 0.5 0.5 0.2 0.2')),
      ('img1.txt', _b('1 0.5 0.5 0.2 0.2\n2 0.2 0.2 0.1 0.1')),
    ]);
    expect(plan.newClasses, ['truck', 'bus']);
    expect(plan.usesNewClasses, {'d1'});

    Future<PredictionImportResult> run(bool add, List<List<String>> added) => applyPredictionPlan(
      project: project,
      plan: plan,
      labeledIds: const {},
      overwrite: true,
      labels: labels,
      markReview: (_, __) async {},
      source: 'yolo',
      addNewClasses: add,
      addClasses: (c) async => added.add(c),
    );
    final none = <List<String>>[];
    final skip = await run(false, none);
    expect([skip.imported, skip.skippedNewClass], [1, 1]);
    expect(none, isEmpty);
    final added = <List<String>>[];
    final all = await run(true, added);
    expect([all.imported, all.skippedNewClass], [2, 0]);
    expect(added, [
      ['truck', 'bus'],
    ]);
  });

  test('화면용 확장자: 같은 형식의 다른 이름은 뺀다', () {
    expect(displayExtensionsOf(FileType.image), ['PNG', 'JPG', 'WEBP', 'BMP', 'GIF', 'AVIF', 'TIFF']);
    expect(displayExtensionsOf(FileType.series), ['CSV', 'TSV', 'JSONL']);
  });

  group('확장자', () {
    test('AVIF·TIFF는 이미지, TSV는 시계열', () {
      expect(FileTypeX.fromFilename('a.avif'), FileType.image);
      expect(FileTypeX.fromFilename('scan.TIFF'), FileType.image);
      expect(FileTypeX.fromFilename('s.tsv'), FileType.series);
      expect(LabelingMode.boundingBox.acceptedExtensions, containsAll(['avif', 'tif', 'tiff']));
      expect(LabelingMode.timeSeriesSpan.acceptedExtensions, contains('tsv'));
      expect(parseCsvToSeries('1\t2\t3\t4'), [1, 2, 3, 4], reason: '한 줄짜리 TSV는 줄 전체');
      expect(parseCsvToSeries('1\n2\n3'), [1, 2, 3]);
    });

    test('TIFF는 화면용 PNG로 바꾸고 크기를 읽는다', () {
      final tiff = Uint8List.fromList(img.encodeTiff(img.Image(width: 7, height: 3)));
      expect(isTiff(tiff), isTrue);
      expect(imageSizeOf(tiff), (7, 3));
      final png = displayableImageBytes(tiff);
      expect(png.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
      expect(imageSizeOf(png), (7, 3));
      final notTiff = _b('hello');
      expect(identical(displayableImageBytes(notTiff), notTiff), isTrue);
    });
  });

  group('ZIP으로 데이터 추가', () {
    test('expandZip: 숨김·__MACOSX·폴더를 빼고 경로 순', () {
      final entries = expandZip(_zip({'b/2.png': 'x', 'a.txt': 'y', '.DS_Store': 'z', '__MACOSX/a.txt': 'w', 'b/.hidden': 'v'}));
      expect([for (final e in entries) e.path], ['a.txt', 'b/2.png']);
      expect(() => expandZip(_b('not a zip')), throwsFormatException);
    });

    test('끌어다 놓은 ZIP을 풀어 라벨링 종류에 맞는 파일만 추가', () async {
      final c = ProviderContainer(
        overrides: [storageHelperProvider.overrideWithValue(InMemoryStorageHelper()), localFileStoreProvider.overrideWithValue(MemoryLocalFileStore())],
      );
      addTearDown(c.dispose);
      c.listen(projectEditorProvider(null), (_, __) {});
      final e = c.read(projectEditorProvider(null).notifier);
      final zip = _zip({'cats/1.png': 'a', 'cats/2.avif': 'b', 'notes.docx': 'c', 'series.tsv': '1\t2'});
      final added = await e.addDropped(
        DroppedItems(
          files: [DroppedFile(name: 'data.zip', bytes: zip)],
        ),
      );
      expect(added, 3);
      final infos = c.read(projectEditorProvider(null)).project.dataInfos;
      expect(infos.map((d) => d.fileName), ['cats/1.png', 'cats/2.avif', 'series.tsv']);
      expect(infos[1].base64Content, startsWith('data:image/avif;base64,'));
    });
  });
}

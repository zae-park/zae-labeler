// test/features/label/polygon_keypoint_test.dart
//
// 폴리곤·키포인트 모드: 모델 직렬화, VM 편집, 코덱(에이전트·자동 라벨), 내보내기, 예측 가져오기.
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/core/codec/label_codec.dart';
import 'package:zae_labeler/src/features/autolabel/data/claude_labeler.dart';
import 'package:zae_labeler/src/features/label/application/export/image_codec.dart';
import 'package:zae_labeler/src/features/label/application/export/label_exporter.dart';
import 'package:zae_labeler/src/infra/repositories/label_repository.dart';
import 'package:zae_labeler/src/features/label/application/label_use_cases.dart';
import 'package:zae_labeler/src/features/label/application/view_models/keypoint_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/labeling_data_manager.dart';
import 'package:zae_labeler/src/features/label/application/view_models/polygon_labeling_view_model.dart';
import 'package:zae_labeler/src/infra/repositories/project_repository.dart';
import 'package:zae_labeler/src/features/review/domain/prediction_import.dart';

import '../../support/in_memory_storage_helper.dart';

final _t = DateTime(2026, 1, 1);

Project _project(LabelingMode mode, List<String> classes) => Project(
  id: 'p',
  name: 'P',
  mode: mode,
  classes: classes,
  dataInfos: [for (var i = 0; i < 2; i++) DataInfo(id: 'd$i', fileName: 'img$i.png')],
);

const _tri = PolygonShape(classLabel: 'car', points: [NormPoint(0.1, 0.1), NormPoint(0.5, 0.1), NormPoint(0.1, 0.5)]);

void main() {
  group('모델', () {
    test('폴리곤: 저장·복원, 넓이·포함 판정, 점 3개 미만은 라벨 아님', () {
      final m = PolygonLabelModel(dataId: 'd', labeledAt: _t, label: const [_tri]);
      final back = LabelModelConverter.fromJson(LabelingMode.polygon, LabelModelConverter.wrap(m)) as PolygonLabelModel;
      expect(back.polygons.single.points, _tri.points);
      expect(back.isLabeled, isTrue);
      expect(_tri.area, closeTo(0.08, 1e-9));
      expect(_tri.contains(0.2, 0.2), isTrue);
      expect(_tri.contains(0.45, 0.45), isFalse);
      const line = PolygonShape(classLabel: 'car', points: [NormPoint(0, 0), NormPoint(1, 1)]);
      expect(PolygonLabelModel(dataId: 'd', labeledAt: _t, label: const [line]).isLabeled, isFalse);
      expect(LabelModelFactory.createNew(LabelingMode.polygon, dataId: 'x').isLabeled, isFalse);
    });

    test('키포인트: 저장·복원, 가려진 점 유지, 이름 → 좌표 맵 형식도 읽음', () {
      final inst = const KeypointInstance([Keypoint(name: 'nose', x: 0.5, y: 0.3), Keypoint(name: 'tail', x: 0.9, y: 0.6, visible: false)]);
      final m = KeypointLabelModel(dataId: 'd', labeledAt: _t, label: [inst]);
      final back = LabelModelConverter.fromJson(LabelingMode.keypoint, LabelModelConverter.wrap(m)) as KeypointLabelModel;
      expect(back.instances.single['tail']!.visible, isFalse);
      expect(back.instances.single['nose']!.x, 0.5);
      final fromMap = KeypointInstance.fromJson({
        'nose': [0.1, 0.2],
        'tail': [0.3, 0.4, 1],
      });
      expect(fromMap!['tail']!.visible, isFalse, reason: 'COCO v=1 → 가려짐');
      expect(fromMap['nose']!.visible, isTrue);
    });
  });

  group('폴리곤 VM', () {
    late InMemoryStorageHelper storage;
    late PolygonLabelingViewModel vm;

    setUp(() async {
      storage = InMemoryStorageHelper();
      final p = _project(LabelingMode.polygon, const ['car', 'person']);
      vm = PolygonLabelingViewModel(
        project: p,
        storageHelper: storage,
        labelUseCases: LabelUseCases.from(LabelRepository(storageHelper: storage), ProjectRepository(storageHelper: storage)),
        dataManager: LabelingDataManager(
          project: p,
          storageHelper: storage,
          initialDataList: [for (final d in p.dataInfos) UnifiedData(dataInfo: d, fileType: FileType.image, imageBase64: 'AA==')],
        ),
      );
      addTearDown(vm.dispose);
      await vm.initialize();
    });

    test('점 찍기 → 닫기 → 저장, 점 2개로는 닫히지 않음, 그리는 중 실행 취소는 마지막 점', () async {
      vm.addDraftPoint(0.1, 0.1);
      vm.addDraftPoint(0.5, 0.1);
      expect(await vm.finishDraft(), isFalse);
      vm.addDraftPoint(0.4, 0.4);
      vm.addDraftPoint(0.2, 0.5);
      await vm.undo();
      expect(vm.draft, hasLength(3));
      expect(await vm.finishDraft(), isTrue);
      expect(vm.isDrawing, isFalse);
      expect(vm.selectedPolygon, 0);
      final saved = storage.stored('p', 'd0') as PolygonLabelModel;
      expect(saved.polygons.single.classLabel, 'car');
      expect(saved.polygons.single.points, hasLength(3));
    });

    test('선택 다각형 클래스 바꾸기·꼭짓점 지우기·삭제·실행 취소', () async {
      for (final (x, y) in [(0.1, 0.1), (0.5, 0.1), (0.5, 0.5), (0.1, 0.5)]) {
        vm.addDraftPoint(x, y);
      }
      await vm.finishDraft();
      await vm.setSelectedClass('person');
      expect(vm.polygons.single.classLabel, 'person');
      expect(vm.polygonAt(0.3, 0.3), 0);
      expect(vm.polygonAt(0.9, 0.9), isNull);

      await vm.deleteVertex(0, 3);
      expect(vm.polygons.single.points, hasLength(3));
      await vm.deleteVertex(0, 0);
      expect(vm.polygons.single.points, hasLength(3), reason: '3개 밑으로는 못 지움');

      await vm.deleteSelected();
      expect(vm.polygons, isEmpty);
      await vm.undo();
      expect(vm.polygons, hasLength(1));
      await vm.redo();
      expect(vm.polygons, isEmpty);
    });
  });

  group('키포인트 VM', () {
    late InMemoryStorageHelper storage;
    late KeypointLabelingViewModel vm;

    setUp(() async {
      storage = InMemoryStorageHelper();
      final p = _project(LabelingMode.keypoint, const ['nose', 'left_eye', 'right_eye']);
      vm = KeypointLabelingViewModel(
        project: p,
        storageHelper: storage,
        labelUseCases: LabelUseCases.from(LabelRepository(storageHelper: storage), ProjectRepository(storageHelper: storage)),
        dataManager: LabelingDataManager(
          project: p,
          storageHelper: storage,
          initialDataList: [for (final d in p.dataInfos) UnifiedData(dataInfo: d, fileType: FileType.image, imageBase64: 'AA==')],
        ),
      );
      addTearDown(vm.dispose);
      await vm.initialize();
    });

    test('점을 찍으면 다음 이름으로 넘어가고, 새 객체를 따로 만든다', () async {
      expect(vm.selectedName, 'nose');
      await vm.placePoint(0.5, 0.3);
      expect(vm.selectedName, 'left_eye');
      await vm.placePoint(0.45, 0.25);
      await vm.placePoint(0.55, 0.25);
      expect(vm.instances.single.points, hasLength(3));

      vm.startNewInstance();
      expect(vm.selectedName, 'nose');
      await vm.placePoint(0.2, 0.2);
      expect(vm.instances, hasLength(2));
      final saved = storage.stored('p', 'd0') as KeypointLabelModel;
      expect(saved.instances.map((i) => i.points.length), [3, 1]);
    });

    test('옮기기·가려짐·지우기·실행 취소', () async {
      await vm.placePoint(0.5, 0.3);
      await vm.movePoint(0, 'nose', 0.6, 0.4);
      expect(vm.instances.single['nose']!.x, closeTo(0.6, 1e-9));
      await vm.toggleHidden(0, 'nose');
      expect(vm.instances.single['nose']!.visible, isFalse);
      await vm.deletePoint(0, 'nose');
      expect(vm.instances, isEmpty, reason: '점이 없는 객체는 사라짐');
      await vm.undo();
      expect(vm.instances.single['nose'], isNotNull);
    });
  });

  group('코덱', () {
    test('폴리곤: 점 3개 이상·클래스·0~1 범위 검사', () {
      final c = LabelCodec(_project(LabelingMode.polygon, const ['car']));
      final m = c.build('d0', {
        'polygons': [
          {
            'class': 'car',
            'points': [
              [0.1, 0.1],
              [0.5, 0.1],
              [0.3, 0.6],
            ],
          },
        ],
      });
      expect((m as PolygonLabelModel).polygons.single.points, hasLength(3));
      expect(LabelCodec.toAgent(m), {
        'polygons': [
          {
            'class': 'car',
            'points': [
              [0.1, 0.1],
              [0.5, 0.1],
              [0.3, 0.6],
            ],
          },
        ],
      });
      expect(
        () => c.build('d0', {
          'polygons': [
            {
              'class': 'car',
              'points': [
                [0.1, 0.1],
                [0.5, 0.1],
              ],
            },
          ],
        }),
        throwsA(isA<AgentToolError>()),
      );
      expect(
        () => c.build('d0', {
          'polygons': [
            {
              'class': 'bus',
              'points': [
                [0.1, 0.1],
                [0.5, 0.1],
                [0.3, 0.6],
              ],
            },
          ],
        }),
        throwsA(isA<AgentToolError>()),
      );
    });

    test('키포인트: 이름은 프로젝트 클래스여야 함', () {
      final c = LabelCodec(_project(LabelingMode.keypoint, const ['nose', 'tail']));
      final m = c.build('d0', {
        'instances': [
          {
            'points': [
              {'name': 'nose', 'x': 0.5, 'y': 0.3},
              {'name': 'tail', 'x': 0.9, 'y': 0.6, 'visible': false},
            ],
          },
        ],
      });
      expect((m as KeypointLabelModel).instances.single['tail']!.visible, isFalse);
      expect(
        () => c.build('d0', {
          'instances': [
            {
              'points': [
                {'name': 'ear', 'x': 0.5, 'y': 0.3},
              ],
            },
          ],
        }),
        throwsA(isA<AgentToolError>()),
      );
    });

    test('자동 라벨: 픽셀 좌표 → 비율, 점 3개 미만 다각형은 버림', () {
      final img = AutoLabelFile.image(name: 'a.png', bytes: Uint8List(1), mimeType: 'image/png', width: 200, height: 100);
      final poly = ClaudeLabeler.toCodecJson(
        _project(LabelingMode.polygon, const ['car']),
        {
          'polygons': [
            {
              'class': 'car',
              'points': [
                [20, 10],
                [100, 10],
                [300, 50],
              ],
            },
            {
              'class': 'car',
              'points': [
                [0, 0],
                [10, 10],
              ],
            },
          ],
        },
        [img],
      );
      expect(poly['polygons'], [
        {
          'class': 'car',
          'points': [
            [0.1, 0.1],
            [0.5, 0.1],
            [1.0, 0.5],
          ],
        },
      ]);
      final kp = ClaudeLabeler.toCodecJson(
        _project(LabelingMode.keypoint, const ['nose']),
        {
          'instances': [
            {
              'points': [
                {'name': 'nose', 'x': 100, 'y': 50, 'visible': false},
              ],
            },
          ],
        },
        [img],
      );
      expect(kp['instances'], [
        {
          'points': [
            {'name': 'nose', 'x': 0.5, 'y': 0.5, 'visible': false},
          ],
        },
      ]);
    });
  });

  group('내보내기', () {
    final png = encodeGrayPng(200, 100, Uint8List(200 * 100));
    Future<Map<String, String>> files(LabelExporter e, ExportFormat f) async {
      final a = await e.build(ExportOptions(formats: {f}));
      if (!a.fileName.endsWith('.zip')) return {a.fileName: utf8.decode(a.bytes)};
      return {for (final x in ZipDecoder().decodeBytes(a.bytes).files) x.name: utf8.decode(x.content)};
    }

    test('폴리곤: 형식 목록, COCO segmentation·bbox·area, YOLO-seg, CSV', () async {
      final p = _project(LabelingMode.polygon, const ['person', 'car']);
      final e = LabelExporter(
        project: p,
        labels: {
          'd0': PolygonLabelModel(dataId: 'd0', labeledAt: _t, label: const [_tri]),
        },
        readData: (d) async => d.id == 'd0' ? png : null,
      );
      expect(exportFormatsFor(LabelingMode.polygon), containsAll([ExportFormat.coco, ExportFormat.yolo, ExportFormat.csv]));
      expect(defaultExportFormat(LabelingMode.polygon), ExportFormat.coco);

      final coco = jsonDecode((await files(e, ExportFormat.coco)).values.single);
      final ann = (coco['annotations'] as List).single;
      expect(ann['category_id'], 2);
      expect(ann['segmentation'], [
        [20, 10, 100, 10, 20, 50],
      ]);
      expect(ann['bbox'], [20, 10, 80, 40]);
      expect(ann['area'], 1600);

      final yolo = await files(e, ExportFormat.yolo);
      expect(yolo['labels/img0.txt']!.trim(), '1 0.100000 0.100000 0.500000 0.100000 0.100000 0.500000');
      expect(yolo['classes.txt'], 'person\ncar\n');

      final csv = (await files(e, ExportFormat.csv)).values.single.trim().split('\r\n');
      expect(csv.first, 'file_name,class,points,image_width,image_height');
      expect(csv[1], 'img0.png,car,20 10;100 10;20 50,200,100');
    });

    test('키포인트: COCO keypoints(x, y, v), YOLO-pose, CSV 열', () async {
      final p = _project(LabelingMode.keypoint, const ['nose', 'tail', 'ear']);
      final e = LabelExporter(
        project: p,
        labels: {
          'd0': KeypointLabelModel(
            dataId: 'd0',
            labeledAt: _t,
            label: const [
              KeypointInstance([Keypoint(name: 'nose', x: 0.5, y: 0.2), Keypoint(name: 'tail', x: 0.9, y: 0.6, visible: false)]),
            ],
          ),
        },
        readData: (d) async => d.id == 'd0' ? png : null,
      );
      final coco = jsonDecode((await files(e, ExportFormat.coco)).values.single);
      expect(coco['categories'].single['keypoints'], ['nose', 'tail', 'ear']);
      final ann = (coco['annotations'] as List).single;
      expect(ann['keypoints'], [100, 20, 2, 180, 60, 1, 0, 0, 0]);
      expect(ann['num_keypoints'], 2);

      final yolo = await files(e, ExportFormat.yolo);
      expect(yolo['labels/img0.txt']!.trim(), '0 0.700000 0.400000 0.400000 0.400000 0.500000 0.200000 2 0.900000 0.600000 1 0 0 0');
      expect(yolo['keypoints.txt'], 'nose\ntail\near\n');

      final csv = (await files(e, ExportFormat.csv)).values.single.trim().split('\r\n');
      expect(csv.first, 'file_name,instance,nose_x,nose_y,nose_v,tail_x,tail_y,tail_v,ear_x,ear_y,ear_v,image_width,image_height');
    });
  });

  group('예측 가져오기', () {
    test('폴리곤: JSON 목록의 비율 좌표', () {
      final p = _project(LabelingMode.polygon, const ['car']);
      final plan = parsePredictions(
        p,
        'preds.json',
        jsonEncode([
          {
            'file': 'img0.png',
            'polygons': [
              {
                'class': 'car',
                'points': [
                  [0.1, 0.1],
                  [0.5, 0.1],
                  [0.3, 0.6],
                ],
              },
            ],
          },
        ]),
      );
      expect((plan.labels['d0'] as PolygonLabelModel).polygons.single.points, hasLength(3));
    });

    test('COCO keypoints → 이름별 점, v=0은 건너뛰고 v=1은 가려짐', () {
      final p = _project(LabelingMode.keypoint, const ['nose', 'tail']);
      final coco = {
        'images': [
          {'id': 1, 'file_name': 'img1.png', 'width': 200, 'height': 100},
        ],
        'categories': [
          {
            'id': 1,
            'name': 'object',
            'keypoints': ['nose', 'tail'],
          },
        ],
        'annotations': [
          {
            'id': 1,
            'image_id': 1,
            'category_id': 1,
            'keypoints': [100, 50, 1, 0, 0, 0],
          },
        ],
      };
      final plan = parsePredictions(p, 'coco.json', jsonEncode(coco));
      final inst = (plan.labels['d1'] as KeypointLabelModel).instances.single;
      expect(inst['nose']!.x, closeTo(0.5, 1e-9));
      expect(inst['nose']!.visible, isFalse);
      expect(inst['tail'], isNull);
    });

    test('COCO 다각형 segmentation → 비율 점', () {
      final p = _project(LabelingMode.polygon, const ['car']);
      final coco = {
        'images': [
          {'id': 7, 'file_name': 'img0.png', 'width': 200, 'height': 100},
        ],
        'categories': [
          {'id': 3, 'name': 'car'},
        ],
        'annotations': [
          {
            'id': 1,
            'image_id': 7,
            'category_id': 3,
            'segmentation': [
              [20, 10, 100, 10, 20, 50],
            ],
          },
        ],
      };
      final plan = parsePredictions(p, 'coco.json', jsonEncode(coco));
      expect((plan.labels['d0'] as PolygonLabelModel).polygons.single.points, [
        const NormPoint(0.1, 0.1),
        const NormPoint(0.5, 0.1),
        const NormPoint(0.1, 0.5),
      ]);
    });
  });
}

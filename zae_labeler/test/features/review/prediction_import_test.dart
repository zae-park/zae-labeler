// test/features/review/prediction_import_test.dart
//
// 예측 결과 가져오기: 형식(JSON·JSONL·CSV·COCO), 이름 맞추기, 검증, 적용 규칙.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/infra/repositories/label_repository.dart';
import 'package:zae_labeler/src/features/label/application/label_use_cases.dart';
import 'package:zae_labeler/src/infra/repositories/project_repository.dart';
import 'package:zae_labeler/src/features/review/domain/prediction_import.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

Project _project(LabelingMode mode, {ProjectReview review = ProjectReview.empty}) => Project(
  id: 'p',
  name: 'P',
  mode: mode,
  classes: const ['cat', 'dog'],
  dataInfos: const [
    DataInfo(id: 'd0', fileName: 'photos/cat_01.jpg', filePath: 'folder://f/cat_01.jpg'),
    DataInfo(id: 'd1', fileName: 'dog_01.jpg'),
    DataInfo(id: 'd2', fileName: 'Mixed.PNG'),
  ],
  review: review,
);

void main() {
  group('형식', () {
    test('JSON 목록: 파일 이름(경로·대소문자 무시)으로 맞추고, 못 찾은 것·형식 오류는 따로 세고, 없는 클래스는 새 클래스로 모은다', () {
      final plan = parsePredictions(
        _project(LabelingMode.singleClassification),
        'preds.json',
        jsonEncode([
          {'file': '/data/cat_01.jpg', 'class': 'cat'},
          {'image': 'DOG_01.JPG', 'label': 'dog'},
          {'file': 'mixed.png', 'label': 'bird'},
          {'file': 'missing.jpg', 'class': 'cat'},
          {'class': 'cat'},
        ]),
      );
      expect(plan.format, PredictionFormat.json);
      expect({for (final e in plan.labels.entries) e.key: (e.value as SingleClassificationLabelModel).label}, {'d0': 'cat', 'd1': 'dog', 'd2': 'bird'});
      expect(plan.unmatched, ['missing.jpg']);
      expect(plan.invalid.map((e) => e.$1), ['#5']);
      expect(plan.newClasses, ['bird']);
      expect(plan.usesNewClasses, {'d2'});
    });

    test('이름 → 라벨 맵과 {"predictions": [...]}', () {
      final p = _project(LabelingMode.singleClassification);
      expect(parsePredictions(p, 'a.json', '{"cat_01.jpg": "cat", "dog_01.jpg": {"class": "dog"}}').labels.keys, ['d0', 'd1']);
      expect(parsePredictions(p, 'a.json', '{"predictions": [{"item_id": "d2", "class": "cat"}]}').labels.keys, ['d2']);
    });

    test('JSONL과 다중 분류', () {
      final plan = parsePredictions(_project(LabelingMode.multiClassification), 'p.jsonl', '''
{"file": "cat_01.jpg", "labels": ["cat", "dog"]}

{"file": "dog_01.jpg", "classes": "dog"}
not json
''');
      expect(plan.format, PredictionFormat.jsonl);
      expect((plan.labels['d0'] as MultiClassificationLabelModel).label, {'cat', 'dog'});
      expect((plan.labels['d1'] as MultiClassificationLabelModel).label, {'dog'});
      expect(plan.invalid.single.$1, 'line 4');
    });

    test('CSV: 따옴표, 세미콜론으로 나눈 여러 클래스, BOM', () {
      final plan = parsePredictions(_project(LabelingMode.multiClassification), 'p.csv', '\uFEFFfile_name,classes\n"cat_01.jpg","cat;dog"\r\ndog_01.jpg,dog\n');
      expect((plan.labels['d0'] as MultiClassificationLabelModel).label, {'cat', 'dog'});
      expect(plan.labels.keys, ['d0', 'd1']);
      expect(parseCsv('a,"b ""q"", c"\n1,2'), [
        ['a', 'b "q", c'],
        ['1', '2'],
      ]);
    });

    test('CSV에 file 열이 없으면 알려 준다', () {
      expect(() => parsePredictions(_project(LabelingMode.singleClassification), 'p.csv', 'x,y\n1,2'), throwsA(isA<PredictionFormatException>()));
    });

    test('COCO: 픽셀 상자를 이미지 크기로 나누고, 상자 없는 이미지는 건너뛴다', () {
      final coco = {
        'images': [
          {'id': 1, 'file_name': 'cat_01.jpg', 'width': 200, 'height': 100},
          {'id': 2, 'file_name': 'dog_01.jpg', 'width': 100, 'height': 100},
        ],
        'categories': [
          {'id': 7, 'name': 'cat'},
        ],
        'annotations': [
          {
            'image_id': 1,
            'category_id': 7,
            'bbox': [20, 10, 100, 50],
          },
        ],
      };
      final plan = parsePredictions(_project(LabelingMode.boundingBox), 'coco.json', jsonEncode(coco));
      expect(plan.format, PredictionFormat.coco);
      final box = (plan.labels['d0'] as BoundingBoxLabelModel).boxes.single;
      expect([box.classLabel, box.x, box.y, box.w, box.h], ['cat', 0.1, 0.1, 0.5, 0.5]);
      expect(plan.labels.keys, ['d0']);
      expect(() => parsePredictions(_project(LabelingMode.singleClassification), 'coco.json', jsonEncode(coco)), throwsA(isA<PredictionFormatException>()));
    });

    test('바운딩 박스 CSV: 상자 한 줄씩, 파일별로 모은다', () {
      final plan = parsePredictions(
        _project(LabelingMode.boundingBox),
        'boxes.csv',
        'file,class,x,y,w,h\ncat_01.jpg,cat,0.1,0.1,0.2,0.2\ncat_01.jpg,dog,0.5,0.5,0.2,0.2\n',
      );
      expect((plan.labels['d0'] as BoundingBoxLabelModel).boxes.map((b) => b.classLabel), ['cat', 'dog']);
    });

    test('픽셀 좌표인데 이미지 크기가 없으면 그 예측만 거절', () {
      final plan = parsePredictions(
        _project(LabelingMode.boundingBox),
        'p.json',
        jsonEncode([
          {
            'file': 'cat_01.jpg',
            'boxes': [
              {
                'class': 'cat',
                'bbox': [10, 10, 50, 50],
              },
            ],
          },
        ]),
      );
      expect(plan.labels, isEmpty);
      expect(plan.invalid.single.$2, contains('width'));
    });

    test('교차 분류: source·target 이름으로 쌍을 찾는다(순서 무관)', () {
      final plan = parsePredictions(
        _project(LabelingMode.crossClassification),
        'p.json',
        jsonEncode([
          {'source': 'dog_01.jpg', 'target': 'cat_01.jpg', 'relation': 'cat'},
        ]),
      );
      final m = plan.labels.values.single as CrossClassificationLabelModel;
      expect([m.label?.sourceId, m.label?.targetId, m.label?.relation], ['d0', 'd1', 'cat']);
    });

    test('세그멘테이션은 받지 않는다', () {
      expect(() => parsePredictions(_project(LabelingMode.singleClassSegmentation), 'p.json', '[]'), throwsA(isA<PredictionFormatException>()));
    });
  });

  test('적용: 확인한 항목·이미 라벨 있는 항목은 건너뛰고(덮어쓰기 끔), 나머지는 AI 제안으로 표시', () async {
    final storage = InMemoryStorageHelper();
    final labels = LabelUseCases.from(LabelRepository(storageHelper: storage), ProjectRepository(storageHelper: storage, files: MemoryLocalFileStore()));
    final project = _project(LabelingMode.singleClassification, review: ProjectReview.empty.set('d0', const ReviewMark.approved()));
    final plan = parsePredictions(project, 'preds.json', '{"cat_01.jpg": "cat", "dog_01.jpg": "dog", "mixed.png": "cat"}');

    Map<String, ReviewMark?> marked = {};
    Future<PredictionImportResult> run(bool overwrite) => applyPredictionPlan(
      project: project,
      plan: plan,
      labeledIds: {'d1'},
      overwrite: overwrite,
      labels: labels,
      markReview: (_, m) async => marked = m,
      source: 'preds.json',
    );

    final r = await run(false);
    expect([r.imported, r.skippedExisting, r.skippedApproved], [1, 1, 1]);
    expect(marked, {'d2': const ReviewMark(ReviewStatus.aiSuggested, 'preds.json')});
    expect((await labels.loadAll('p')).map((m) => m.dataId), ['d2']);

    final r2 = await run(true);
    expect([r2.imported, r2.skippedExisting, r2.skippedApproved], [2, 0, 1]);
  });
}

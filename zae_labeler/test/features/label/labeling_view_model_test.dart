// test/features/label/labeling_view_model_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/infra/repositories/label_repository.dart';
import 'package:zae_labeler/src/features/label/application/label_use_cases.dart';
import 'package:zae_labeler/src/features/label/application/view_models/classification_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/labeling_data_manager.dart';
import 'package:zae_labeler/src/infra/repositories/project_repository.dart';
import 'package:zae_labeler/src/features/label/application/view_models/segmentation_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/domain/mask_tools.dart' show SmartPoint;

import '../../support/in_memory_storage_helper.dart';

UnifiedData _series(String id) => UnifiedData(
  dataInfo: DataInfo(id: id, fileName: '$id.csv'),
  fileType: FileType.series,
  seriesData: const [1, 2, 3],
);

Project _project(LabelingMode mode, {List<String> classes = const ['A', 'B'], int dataCount = 3}) => Project(
  id: 'p1',
  name: 'P',
  mode: mode,
  classes: classes,
  dataInfos: [for (int i = 0; i < dataCount; i++) DataInfo(id: 'd$i', fileName: 'd$i.csv')],
);

void main() {
  late InMemoryStorageHelper storage;
  late LabelUseCases useCases;

  setUp(() {
    storage = InMemoryStorageHelper();
    useCases = LabelUseCases.from(LabelRepository(storageHelper: storage), ProjectRepository(storageHelper: storage));
  });

  LabelingDataManager dataFor(Project p) =>
      LabelingDataManager(project: p, storageHelper: storage, initialDataList: [for (final d in p.dataInfos) _series(d.id)]);

  group('ClassificationLabelingViewModel (single)', () {
    late Project project;
    late ClassificationLabelingViewModel vm;

    setUp(() async {
      project = _project(LabelingMode.singleClassification);
      storage.seed(project.id, [SingleClassificationLabelModel(dataId: 'd1', label: 'B', labeledAt: DateTime(2025))]);
      vm = ClassificationLabelingViewModel(project: project, storageHelper: storage, labelUseCases: useCases, dataManager: dataFor(project));
      await vm.initialize();
    });

    tearDown(() => vm.dispose());

    test('초기화 시 라벨을 한 번만 일괄 로드하고 상태를 계산한다', () {
      expect(storage.loadAllCalls, 1);
      expect(storage.loadSingleCalls, 0);
      expect(vm.totalCount, 3);
      expect(vm.completeCount, 1);
      expect(vm.incompleteCount, 2);
      expect(vm.isRenderPending, isFalse);
      expect(vm.currentRenderable(), [1, 2, 3]);
    });

    test('toggleLabel은 1회만 저장하고 진행률을 증분 갱신한다', () async {
      await vm.toggleLabel('A');

      expect(storage.saveLabelCalls, 1);
      expect(storage.loadAllCalls, 1, reason: '라벨 변경 때마다 전체를 다시 읽지 않아야 함');
      expect(vm.isLabelSelected('A'), isTrue);
      expect(vm.completeCount, 2);
      expect(storage.stored(project.id, 'd0')?.label, 'A');
    });

    test('같은 라벨을 다시 토글하면 해제된다', () async {
      await vm.toggleLabel('A');
      await vm.toggleLabel('A');

      expect(vm.isLabelSelected('A'), isFalse);
      expect(vm.completeCount, 1);
      expect(storage.saveLabelCalls, 2);
    });

    test('단축키는 단일 분류에서 해제하지 않고 선택만 한다', () async {
      await vm.applyShortcut('A');
      await vm.applyShortcut('A');
      expect(vm.isLabelSelected('A'), isTrue);
    });

    test('이동하면 다음 데이터의 저장된 라벨이 보인다', () async {
      final notified = <int>[];
      vm.addListener(() => notified.add(vm.currentIndex));

      await vm.moveNext();

      expect(vm.currentIndex, 1);
      expect(vm.isLabelSelected('B'), isTrue);
      expect(notified, isNotEmpty);
      expect(vm.hasPrevious, isTrue);
    });
  });

  group('ClassificationLabelingViewModel (multi)', () {
    test('토글로 집합에 추가/제거한다', () async {
      final project = _project(LabelingMode.multiClassification);
      final vm = ClassificationLabelingViewModel(project: project, storageHelper: storage, labelUseCases: useCases, dataManager: dataFor(project));
      await vm.initialize();

      await vm.toggleLabel('A');
      await vm.toggleLabel('B');
      await vm.toggleLabel('A');

      expect(vm.isLabelSelected('A'), isFalse);
      expect(vm.isLabelSelected('B'), isTrue);
      expect(storage.stored(project.id, 'd0')?.label, {'B'});
      vm.dispose();
    });
  });

  group('CrossClassificationLabelingViewModel', () {
    test('저장된 relation을 복원하고 쌍 단위로 진행률을 계산한다 (초기화 TypeError 회귀)', () async {
      final project = _project(LabelingMode.crossClassification);
      storage.seed(project.id, [
        CrossClassificationLabelModel(
          dataId: 'd0_d2',
          label: const CrossDataPair(sourceId: 'd0', targetId: 'd2', relation: 'A'),
          labeledAt: DateTime(2025),
        ),
      ]);
      final vm = CrossClassificationLabelingViewModel(project: project, storageHelper: storage, labelUseCases: useCases, dataManager: dataFor(project));

      await vm.initialize();

      expect(vm.totalCount, 3, reason: '3C2 = 3 pairs');
      expect(vm.completeCount, 1);
      expect(storage.loadSingleCalls, 0, reason: '쌍마다 개별 로드하지 않아야 함');

      expect(vm.currentItemName, 'd0.csv ↔ d1.csv');
      await vm.moveNext();
      expect(vm.isLabelSelected('A'), isTrue);
      expect(vm.hasNext, isTrue);
      vm.dispose();
    });

    test('setRelation은 쌍 ID로 1회 저장하고, 같은 값 토글 시 해제한다', () async {
      final project = _project(LabelingMode.crossClassification, dataCount: 2);
      final vm = CrossClassificationLabelingViewModel(project: project, storageHelper: storage, labelUseCases: useCases, dataManager: dataFor(project));
      await vm.initialize();

      await vm.toggleLabel('B');
      final saved = storage.stored(project.id, 'd0_d1')?.label as CrossDataPair;
      expect(saved.relation, 'B');
      expect(vm.completeCount, 1);
      expect(storage.saveLabelCalls, 1);

      await vm.toggleLabel('B');
      expect(vm.completeCount, 0);
      expect(vm.hasNext, isFalse);
      vm.dispose();
    });
  });

  group('SegmentationLabelingViewModel', () {
    late Project project;
    late SegmentationLabelingViewModel vm;

    setUp(() async {
      project = _project(LabelingMode.multiClassSegmentation, classes: const ['road', 'car']);
      vm = SegmentationLabelingViewModel(project: project, storageHelper: storage, labelUseCases: useCases, dataManager: dataFor(project), gridSize: 4);
      await vm.initialize();
    });

    tearDown(() => vm.dispose());

    test('stroke는 드래그 중 저장하지 않고 endStroke에서 1회 저장한다', () async {
      vm.beginStroke();
      vm.paintCell(0, 0);
      vm.paintCell(1, 0);
      vm.paintCell(1, 0);
      expect(storage.saveLabelCalls, 0);
      expect(vm.pendingStroke, {(0, 0), (1, 0)});

      await vm.endStroke();

      expect(storage.saveLabelCalls, 1);
      expect(vm.pendingStroke, isEmpty);
      expect(vm.labelGrid[0][0], 1);
      expect(vm.labelGrid[0][1], 1);
      expect(vm.completeCount, 1);
    });

    test('AI 선택: 누른 점(칸 가운데, 0~1)을 넘기고 받은 영역을 한 번에 칠함, 지우개면 지움, 실패는 이유만', () async {
      expect(vm.smartAvailable, isFalse);
      await vm.smartAt(0, 0);
      expect(storage.saveLabelCalls, 0, reason: '모델이 없으면 아무것도 안 함');

      final calls = <List<SmartPoint>>[];
      vm.setSmartSegmenter((points, n) async {
        calls.add(points);
        return {(1, 1), (2, 1), (1, 2)};
      });
      expect(vm.smartAvailable, isTrue);
      vm.setTool(SegTool.smart);
      await vm.smartAt(1, 1);
      expect(calls.single, [(x: 0.375, y: 0.375, include: true)]);
      expect(storage.saveLabelCalls, 1);
      expect(vm.currentSegmentation.segments['road']!.indices, {(1, 1), (2, 1), (1, 2)});
      expect(vm.canUndo, isTrue);
      vm.finishSmart();

      vm.setErasing(true);
      vm.setSmartSegmenter((points, n) async => {(2, 1)});
      await vm.smartAt(2, 1);
      expect(vm.currentSegmentation.segments['road']!.indices, {(1, 1), (1, 2)});

      vm.setSmartSegmenter((points, n) async => throw StateError('offline'));
      vm.finishSmart();
      await vm.smartAt(0, 0);
      expect(vm.smartError, contains('offline'));
      expect(vm.smartBusy, isFalse);

      vm.setSmartSegmenter(null);
      expect(vm.tool, SegTool.brush, reason: '모델을 못 쓰게 되면 브러시로');
    });

    test('AI 선택 여러 점: 점을 더하면 같은 물체를 다시 칠하고(이전 결과는 바꿈), 실행 취소 한 번에 물체 전체가 되돌아감', () async {
      // 미리 칠해 둔 칸(3,3)은 AI 선택과 관계없이 남아야 합니다.
      vm.beginStroke();
      vm.paintCell(3, 3);
      await vm.endStroke();

      final calls = <List<SmartPoint>>[];
      // 포함 점이 2개 이상이면 넓은 영역, 제외 점이 있으면 (0,0)을 뺌
      vm.setSmartSegmenter((points, n) async {
        calls.add(points);
        final cells = <(int, int)>{(0, 0), (1, 0)};
        if (points.where((p) => p.include).length > 1) cells.addAll({(0, 1), (1, 1)});
        if (points.any((p) => !p.include)) cells.remove((0, 0));
        return cells;
      });
      vm.setTool(SegTool.smart);
      final undoBefore = vm.canUndo;

      await vm.smartAt(0, 0);
      expect(vm.smartActive, isTrue);
      expect(vm.currentSegmentation.segments['road']!.indices, {(3, 3), (0, 0), (1, 0)});

      await vm.smartAt(1, 1);
      expect(calls.last.length, 2);
      expect(vm.currentSegmentation.segments['road']!.indices, {(3, 3), (0, 0), (1, 0), (0, 1), (1, 1)});

      // Shift+클릭처럼 제외 점: 같은 물체에서 (0,0)이 빠짐(이전 결과를 바꿔 칠함)
      await vm.smartAt(0, 0, exclude: true);
      expect(calls.last.last.include, isFalse);
      expect(vm.currentSegmentation.segments['road']!.indices, {(3, 3), (1, 0), (0, 1), (1, 1)});
      expect(vm.smartPoints.length, 3);

      // 마지막 점 빼기 → 두 점 결과로
      await vm.smartUndoPoint();
      expect(vm.smartPoints.length, 2);
      expect(vm.currentSegmentation.segments['road']!.indices, {(3, 3), (0, 0), (1, 0), (0, 1), (1, 1)});

      // 실행 취소 한 번 → 이 물체 전체가 사라지고 미리 칠한 칸만 남음
      await vm.undo();
      expect(vm.smartActive, isFalse);
      expect(vm.currentSegmentation.segments['road']!.indices, {(3, 3)});
      expect(vm.canUndo, undoBefore);

      // 취소(Esc): 칠하기 전으로, 기록도 남지 않음
      await vm.smartAt(0, 0);
      await vm.cancelSmart();
      expect(vm.currentSegmentation.segments['road']!.indices, {(3, 3)});
      expect(vm.canUndo, undoBefore);

      // 완료(Enter) 뒤 다음 누름은 새 물체(첫 점은 늘 포함)
      vm.setSmartExclude(true);
      await vm.smartAt(0, 0);
      expect(calls.last.single.include, isTrue);
      vm.finishSmart();
      await vm.smartAt(1, 1);
      expect(calls.last.single.include, isTrue, reason: '새 물체의 첫 점');
      await vm.smartAt(0, 0);
      expect(calls.last.last.include, isFalse, reason: '빼기 모드라 두 번째 점은 제외');

      // 클래스를 바꾸면 물체가 확정되어 다음 누름은 새 물체
      vm.setSelectedClass('car');
      expect(vm.smartActive, isFalse);
    });

    test('다른 클래스로 칠해도 기존 클래스의 나머지 픽셀은 유지된다 (멀티클래스 덮어쓰기 회귀)', () async {
      vm.beginStroke();
      vm.paintCell(0, 0);
      vm.paintCell(1, 0);
      await vm.endStroke();

      vm.setSelectedClass('car');
      vm.beginStroke();
      vm.paintCell(1, 0);
      vm.paintCell(2, 2);
      await vm.endStroke();

      final seg = vm.currentSegmentation.segments;
      expect(seg['road']!.indices, {(0, 0)});
      expect(seg['car']!.indices, {(1, 0), (2, 2)});
      expect(vm.labelGrid[0][1], 2);
    });

    test('지우개와 초기화', () async {
      vm.beginStroke();
      vm.paintCell(0, 0);
      vm.paintCell(3, 3);
      await vm.endStroke();

      vm.setErasing(true);
      vm.beginStroke();
      vm.paintCell(0, 0);
      await vm.endStroke();
      expect(vm.currentSegmentation.segments['road']!.indices, {(3, 3)});

      await vm.clearLabels();
      expect(vm.currentSegmentation.isEmpty, isTrue);
      expect(vm.completeCount, 0);
    });

    test('그리드 밖 좌표는 무시한다', () {
      vm.beginStroke();
      vm.paintCell(-1, 0);
      vm.paintCell(4, 4);
      expect(vm.pendingStroke, isEmpty);
    });
  });

  test('dispose 이후 늦게 끝난 작업이 notify해도 예외가 나지 않는다', () async {
    final project = _project(LabelingMode.singleClassification);
    final vm = ClassificationLabelingViewModel(project: project, storageHelper: storage, labelUseCases: useCases, dataManager: dataFor(project));
    await vm.initialize();
    final pending = vm.toggleLabel('A');
    vm.dispose();
    await expectLater(pending, completes);
    expect(vm.isDisposed, isTrue);
  });
}

// test/features/label/labeling_navigation_test.dart
//
// 라벨링 화면 개편(2단계)에 필요한 VM 동작: 저장 상태, 항목별 상태, 다음 미완료, 자동 다음, 세그멘테이션 편집 도구.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/infra/repositories/label_repository.dart';
import 'package:zae_labeler/src/features/label/application/label_use_cases.dart';
import 'package:zae_labeler/src/features/label/domain/mask_tools.dart';
import 'package:zae_labeler/src/features/label/application/view_models/classification_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/labeling_data_manager.dart';
import 'package:zae_labeler/src/features/label/application/view_models/labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/segmentation_labeling_view_model.dart';
import 'package:zae_labeler/src/infra/repositories/project_repository.dart';

import '../../support/in_memory_storage_helper.dart';

UnifiedData _series(String id) => UnifiedData(
  dataInfo: DataInfo(id: id, fileName: '$id.csv'),
  fileType: FileType.series,
  seriesData: const [1, 2, 3],
);

Project _project(LabelingMode mode, {int dataCount = 4}) => Project(
  id: 'p1',
  name: 'P',
  mode: mode,
  classes: const ['A', 'B'],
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

  Future<ClassificationLabelingViewModel> classification(LabelingMode mode, {int dataCount = 4}) async {
    final p = _project(mode, dataCount: dataCount);
    final vm = ClassificationLabelingViewModel(project: p, storageHelper: storage, labelUseCases: useCases, dataManager: dataFor(p));
    addTearDown(vm.dispose);
    await vm.initialize();
    return vm;
  }

  SingleClassificationLabelModel single(String id, String label) => SingleClassificationLabelModel(dataId: id, label: label, labeledAt: DateTime(2025));

  group('저장 상태', () {
    test('저장 중 → 저장됨', () async {
      final vm = await classification(LabelingMode.singleClassification);
      expect(vm.saveState, SaveState.idle);

      final states = <SaveState>[];
      vm.addListener(() => states.add(vm.saveState));
      await vm.toggleLabel('A');

      expect(states, contains(SaveState.saving));
      expect(vm.saveState, SaveState.saved);
    });

    test('저장이 실패해도 예외를 던지지 않고 실패 상태로 남으며, 다시 시도할 수 있다', () async {
      final vm = await classification(LabelingMode.singleClassification);
      storage.failSaves = true;

      await vm.toggleLabel('A');
      expect(vm.saveState, SaveState.failed);
      expect(vm.isLabelSelected('A'), isTrue, reason: '화면의 선택은 유지');
      expect(storage.stored('p1', 'd0'), isNull);

      storage.failSaves = false;
      await vm.retrySave();
      expect(vm.saveState, SaveState.saved);
      expect(storage.stored('p1', 'd0')?.label, 'A');
    });
  });

  group('항목 상태와 다음 미완료', () {
    test('statusAt은 위치별 상태를, nextIncompleteIndex는 한 바퀴 돌며 다음 미완료를 찾는다', () async {
      storage.seed('p1', [single('d1', 'A'), single('d2', 'B')]);
      final vm = await classification(LabelingMode.singleClassification);

      expect([for (var i = 0; i < 4; i++) vm.statusAt(i)], [LabelStatus.incomplete, LabelStatus.complete, LabelStatus.complete, LabelStatus.incomplete]);
      expect(vm.nextIncompleteIndex(), 3);

      await vm.jumpTo(3);
      expect(vm.nextIncompleteIndex(), 0, reason: '끝에서 처음으로 돌아감');

      expect(await vm.moveToNextIncomplete(), isTrue);
      expect(vm.currentIndex, 0);
    });

    test('모두 완료면 이동하지 않고 false', () async {
      storage.seed('p1', [single('d0', 'A'), single('d1', 'A')]);
      final vm = await classification(LabelingMode.singleClassification, dataCount: 2);
      expect(vm.nextIncompleteIndex(), isNull);
      expect(await vm.moveToNextIncomplete(), isFalse);
      expect(vm.currentIndex, 0);
    });

    test('처음/마지막으로 이동', () async {
      final vm = await classification(LabelingMode.singleClassification);
      await vm.moveLast();
      expect(vm.currentIndex, 3);
      await vm.moveFirst();
      expect(vm.currentIndex, 0);
    });
  });

  group('자동 다음', () {
    test('단일 분류: 켜져 있으면 선택 후 다음 항목으로, 해제할 때는 이동하지 않는다', () async {
      final vm = await classification(LabelingMode.singleClassification)
        ..autoAdvance = true;

      await vm.applyShortcut('A');
      expect(vm.currentIndex, 1);
      expect(storage.stored('p1', 'd0')?.label, 'A');

      await vm.movePrevious();
      await vm.toggleLabel('A'); // 해제
      expect(vm.currentIndex, 0);
    });

    test('꺼져 있으면 이동하지 않는다', () async {
      final vm = await classification(LabelingMode.singleClassification);
      await vm.applyShortcut('A');
      expect(vm.currentIndex, 0);
    });

    test('다중 분류는 켜져 있어도 이동하지 않는다', () async {
      final vm = await classification(LabelingMode.multiClassification)
        ..autoAdvance = true;
      await vm.applyShortcut('A');
      expect(vm.currentIndex, 0);
    });

    test('교차 분류: 관계를 고르면 다음 쌍으로, statusAt은 쌍 단위', () async {
      final p = _project(LabelingMode.crossClassification, dataCount: 3);
      final vm = CrossClassificationLabelingViewModel(project: p, storageHelper: storage, labelUseCases: useCases, dataManager: dataFor(p))..autoAdvance = true;
      addTearDown(vm.dispose);
      await vm.initialize();
      expect(vm.totalCount, 3);

      await vm.setRelation('A');
      expect(vm.currentIndex, 1);
      expect(vm.statusAt(0), LabelStatus.complete);
      expect(vm.statusAt(1), LabelStatus.incomplete);
      expect(vm.nextIncompleteIndex(), 2);
    });
  });

  group('세그멘테이션 도구', () {
    late SegmentationLabelingViewModel vm;

    setUp(() async {
      final p = _project(LabelingMode.multiClassSegmentation, dataCount: 2);
      vm = SegmentationLabelingViewModel(project: p, storageHelper: storage, labelUseCases: useCases, dataManager: dataFor(p), gridSize: 8);
      addTearDown(vm.dispose);
      await vm.initialize();
    });

    Set<(int, int)> painted() => {
      for (var y = 0; y < vm.gridSize; y++)
        for (var x = 0; x < vm.gridSize; x++)
          if (vm.labelGrid[y][x] != SegmentationLabelingViewModel.emptyCell) (x, y),
    };

    test('브러시 크기만큼 정사각형으로 칠하고, 경계 밖은 무시한다', () async {
      vm.setBrushSize(3);
      vm.beginStroke();
      vm.paintCell(0, 0);
      await vm.endStroke();
      expect(painted(), {(0, 0), (1, 0), (0, 1), (1, 1)});

      vm.setBrushSize(99);
      expect(vm.brushSize, SegmentationLabelingViewModel.maxBrushSize);
    });

    test('실행 취소 / 다시 실행, 새 편집은 다시 실행 기록을 지운다', () async {
      vm.beginStroke();
      vm.paintCell(2, 2);
      await vm.endStroke();
      vm.beginStroke();
      vm.paintCell(5, 5);
      await vm.endStroke();
      expect(painted(), {(2, 2), (5, 5)});

      await vm.undo();
      expect(painted(), {(2, 2)});
      expect(vm.canRedo, isTrue);
      await vm.redo();
      expect(painted(), {(2, 2), (5, 5)});

      await vm.undo();
      vm.beginStroke();
      vm.paintCell(7, 7);
      await vm.endStroke();
      expect(vm.canRedo, isFalse);
      expect(storage.stored('p1', 'd0'), isNotNull, reason: '실행 취소도 저장된다');
    });

    test('초기화는 실행 취소할 수 있고, 다른 항목으로 가면 기록이 비워진다', () async {
      vm.beginStroke();
      vm.paintCell(1, 1);
      await vm.endStroke();

      await vm.clearLabels();
      expect(painted(), isEmpty);
      await vm.undo();
      expect(painted(), {(1, 1)});

      await vm.moveNext();
      expect(vm.canUndo, isFalse);
      expect(vm.canRedo, isFalse);
    });

    test('5 이상 브러시는 원형(모서리 제외)', () async {
      vm.setBrushSize(5);
      vm.beginStroke();
      vm.paintCell(3, 3);
      await vm.endStroke();
      final cells = painted();
      expect(cells, contains((3, 1)));
      expect(cells, contains((1, 3)));
      expect(cells, isNot(contains((1, 1))), reason: '모서리는 원 밖');
      expect(cells.length, 21);
    });

    test('paintTo는 이전 위치와 선으로 이어 칠한다(빠른 드래그에도 끊기지 않음)', () async {
      vm.beginStroke();
      vm.paintTo(0, 0);
      vm.paintTo(5, 5);
      await vm.endStroke();
      expect(painted(), {for (var i = 0; i <= 5; i++) (i, i)});

      vm.beginStroke();
      vm.paintTo(7, 0);
      await vm.endStroke();
      expect(painted(), contains((7, 0)));
      expect(painted(), isNot(contains((6, 4))), reason: '새 stroke는 이전 위치와 잇지 않는다');
    });

    test('해상도를 바꾸면 칠한 라벨을 옮기고, 실행 취소로 되돌린다', () async {
      vm.beginStroke();
      vm.paintCell(1, 1);
      await vm.endStroke();
      await vm.setGridSize(16);
      expect(vm.gridSize, 16);
      expect(painted(), {(2, 2), (3, 2), (2, 3), (3, 3)});
      expect(vm.currentSegmentation.gridSize, 16);

      await vm.undo();
      expect(vm.gridSize, 8);
      expect(painted(), {(1, 1)});

      // 빈 항목은 마지막으로 고른 해상도로 시작한다
      await vm.moveNext();
      expect(vm.gridSize, 16);
      vm.beginStroke();
      vm.paintCell(15, 15);
      await vm.endStroke();
      expect(vm.currentSegmentation.gridSize, 16);
    });

    test('채우기: 이미지가 없으면 칠한 외곽선 안쪽을 채운다, 지우개면 지운다', () async {
      // 8×8에 2..5 사각 고리
      vm.beginStroke();
      for (var i = 2; i <= 5; i++) {
        vm.paintCell(i, 2);
        vm.paintCell(i, 5);
        vm.paintCell(2, i);
        vm.paintCell(5, i);
      }
      await vm.endStroke();
      vm.setTool(SegTool.fill);
      await vm.fillAt(3, 3);
      expect(painted().length, 16);
      expect(vm.canUndo, isTrue);

      vm.setErasing(true);
      await vm.fillAt(3, 3);
      expect(painted(), isEmpty, reason: '같은 클래스로 이어진 영역 전체를 지움');
    });

    test('채우기: 이미지 색 기준(허용 범위)', () async {
      // 8×8, 왼쪽 3열만 검정
      final rgb = Uint8List(8 * 8 * 3);
      for (var y = 0; y < 8; y++) {
        for (var x = 0; x < 8; x++) {
          if (x >= 3) rgb.fillRange((y * 8 + x) * 3, (y * 8 + x) * 3 + 3, 255);
        }
      }
      vm.setGridImage(GridImage(8, rgb));
      await vm.fillAt(0, 0);
      expect(painted().length, 24);
      expect(painted().every((c) => c.$1 < 3), isTrue);

      // 해상도가 바뀌면 이전 샘플은 쓰지 않는다
      await vm.clearLabels();
      await vm.setGridSize(16);
      expect(vm.gridImage, isNull);
    });

    test('엣지 따기: 점 4개 → 첫 점 근처 클릭으로 닫고 안쪽 채움, 취소·되돌리기', () async {
      vm.setTool(SegTool.edge);
      await vm.edgeClick(1, 1);
      await vm.edgeClick(6, 1);
      expect(vm.edgePath.length, 6);
      vm.edgeHover(6, 4);
      expect(vm.edgePreview.last, (6, 4));
      await vm.edgeClick(6, 6);
      expect(vm.removeLastAnchor(), isTrue);
      expect(vm.edgeAnchors, [(1, 1), (6, 1)]);
      expect(vm.edgePath.length, 6);
      await vm.edgeClick(6, 6);
      await vm.edgeClick(1, 6);
      await vm.edgeClick(1, 1); // 첫 점 → 닫힘
      expect(vm.isTracing, isFalse);
      expect(painted().length, 36);

      await vm.edgeClick(0, 0);
      vm.cancelEdge();
      expect(vm.isTracing, isFalse);
      expect(painted().length, 36);
    });

    test('엣지 따기: 점이 3개 미만이면 닫지 않고, 도구를 바꾸면 취소된다', () async {
      vm.setTool(SegTool.edge);
      await vm.edgeClick(1, 1);
      await vm.edgeClick(5, 5);
      await vm.closeEdge();
      expect(painted(), isEmpty);
      vm.setTool(SegTool.brush);
      expect(vm.isTracing, isFalse);
    });

    test('마스크 불투명도는 범위 안으로 제한된다', () {
      vm.setMaskOpacity(5);
      expect(vm.maskOpacity, 1.0);
      vm.setMaskOpacity(0);
      expect(vm.maskOpacity, 0.1);
    });
  });
}

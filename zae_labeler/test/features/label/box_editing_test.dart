// test/features/label/box_editing_test.dart
//
// 상자 편집 손동작: 상자 안에서도 새로 그리기, 겹친 상자 차례로 고르기, 테두리로 크기 조절,
// 꼬리표, 돋보기, 상자로 확대, 트랙패드 확대.
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/label/application/label_use_cases.dart';
import 'package:zae_labeler/src/features/label/application/view_models/bounding_box_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/labeling_data_manager.dart';
import 'package:zae_labeler/src/features/label/presentation/widgets/bounding_box_canvas.dart';
import 'package:zae_labeler/src/features/label/presentation/widgets/zoom_pan_canvas.dart';
import 'package:zae_labeler/src/infra/repositories/label_repository.dart';
import 'package:zae_labeler/src/infra/repositories/project_repository.dart';

import '../../support/in_memory_storage_helper.dart';

const _w = 400.0, _h = 200.0;

Future<BoundingBoxLabelingViewModel> _vm() async {
  final storage = InMemoryStorageHelper();
  final p = Project(
    id: 'p',
    name: 'Det',
    mode: LabelingMode.boundingBox,
    classes: const ['car', 'person'],
    dataInfos: [DataInfo(id: 'd0', fileName: 'a.png')],
  );
  final vm = BoundingBoxLabelingViewModel(
    project: p,
    storageHelper: storage,
    labelUseCases: LabelUseCases.from(LabelRepository(storageHelper: storage), ProjectRepository(storageHelper: storage)),
    dataManager: LabelingDataManager(
      project: p,
      storageHelper: storage,
      initialDataList: [UnifiedData(dataInfo: p.dataInfos.first, fileType: FileType.image, imageBase64: 'AA==')],
    ),
  );
  await vm.initialize();
  return vm;
}

final _zoomKey = GlobalKey<ZoomPanCanvasState>();

Future<void> _pump(WidgetTester tester, BoundingBoxLabelingViewModel vm, {void Function(int, Offset)? onClassTag}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: _w,
            height: _h,
            child: ZoomPanCanvas(
              key: _zoomKey,
              child: ListenableBuilder(
                listenable: vm,
                builder: (_, _) => BoundingBoxCanvas(viewModel: vm, onClassTag: onClassTag),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Offset _at(double x, double y) => Offset(x * _w, y * _h);

void main() {
  testWidgets('다른 상자 안에서 끌어도 새 상자가 생기고(겹친 물체), 기존 상자는 그대로', (tester) async {
    final vm = await _vm();
    addTearDown(vm.dispose);
    await tester.runAsync(() => vm.addBox(0.1, 0.1, 0.9, 0.9));
    await _pump(tester, vm);
    await tester.runAsync(() async {
      await tester.dragFrom(_at(0.3, 0.3), _at(0.2, 0.3));
    });
    await tester.pumpAndSettle();
    expect(vm.boxes, hasLength(2));
    expect(vm.boxes[0].x, closeTo(0.1, 1e-9), reason: '기존 상자가 밀리지 않음');
    expect(vm.boxes[1].x, closeTo(0.3, 0.02));
    expect(vm.lastAddedBox, 1);
    expect(vm.selectedBox, isNull);
  });

  testWidgets('탭: 작은 상자 먼저, 같은 자리를 다시 누르면 겹친 상자를 차례로, 빈 곳은 선택 해제', (tester) async {
    final vm = await _vm();
    addTearDown(vm.dispose);
    await tester.runAsync(() async {
      await vm.addBox(0.0, 0.0, 0.9, 0.9);
      await vm.addBox(0.2, 0.2, 0.5, 0.5);
    });
    await _pump(tester, vm);
    await tester.tapAt(_at(0.3, 0.3));
    await tester.pump(const Duration(milliseconds: 400));
    expect(vm.selectedBox, 1, reason: '안쪽 작은 상자');
    await tester.tapAt(_at(0.3, 0.3));
    await tester.pump(const Duration(milliseconds: 400));
    expect(vm.selectedBox, 0, reason: '다시 누르면 겹친 큰 상자');
    await tester.tapAt(_at(0.3, 0.3));
    await tester.pump(const Duration(milliseconds: 400));
    expect(vm.selectedBox, 1);
    await tester.tapAt(_at(0.95, 0.95));
    await tester.pump(const Duration(milliseconds: 400));
    expect(vm.selectedBox, isNull);
  });

  testWidgets('선택한 상자: 테두리를 끌면 그 변만, 안쪽을 끌면 이동', (tester) async {
    final vm = await _vm();
    addTearDown(vm.dispose);
    await tester.runAsync(() => vm.addBox(0.2, 0.2, 0.6, 0.8));
    vm.selectBox(0);
    await _pump(tester, vm);
    // 오른쪽 변 중간(손잡이 아닌 곳)을 잡아 오른쪽으로
    await tester.runAsync(() async {
      await tester.dragFrom(_at(0.6, 0.35), const Offset(40, 0));
    });
    await tester.pumpAndSettle();
    final b = vm.boxes.single;
    expect(b.x, closeTo(0.2, 1e-6), reason: '왼쪽 변은 그대로');
    expect(b.right, closeTo(0.7, 0.01));
    expect(b.y, closeTo(0.2, 1e-6));
    expect(b.bottom, closeTo(0.8, 1e-6));
    // 아래 변 가운데 손잡이를 위로
    await tester.runAsync(() async {
      await tester.dragFrom(_at(0.45, 0.8), const Offset(0, -20));
    });
    await tester.pumpAndSettle();
    expect(vm.boxes.single.bottom, closeTo(0.7, 0.01));
    expect(vm.boxes.single.right, closeTo(0.7, 0.01));
    // 안쪽을 끌면 이동
    await tester.runAsync(() async {
      await tester.dragFrom(_at(0.45, 0.45), const Offset(-40, 0));
    });
    await tester.pumpAndSettle();
    expect(vm.boxes.single.x, closeTo(0.1, 0.01));
    expect(vm.boxes, hasLength(1));
  });

  testWidgets('방금 그린 상자의 꼬리표를 누르면 그 상자의 클래스 메뉴', (tester) async {
    final vm = await _vm();
    addTearDown(vm.dispose);
    await tester.runAsync(() => vm.addBox(0.2, 0.4, 0.6, 0.8));
    int? tagged;
    await _pump(tester, vm, onClassTag: (i, _) => tagged = i);
    expect(find.byKey(const Key('box-class-tag')), findsOneWidget);
    await tester.tap(find.byKey(const Key('box-class-tag')));
    await tester.pump();
    expect(tagged, 0);
    // 다음 상자를 그리기 시작하면 꼬리표는 새 상자로 옮겨감
    await tester.runAsync(() async {
      await tester.dragFrom(_at(0.7, 0.1), _at(0.2, 0.3));
    });
    await tester.pumpAndSettle();
    expect(vm.lastAddedBox, 1);
    expect(find.byKey(const Key('box-class-tag')), findsOneWidget);
  });

  testWidgets('터치로 그리는 동안 돋보기, 손을 떼면 닫힘. 마우스는 돋보기 없음', (tester) async {
    final vm = await _vm();
    addTearDown(vm.dispose);
    await _pump(tester, vm);
    final g = await tester.startGesture(_at(0.2, 0.6), kind: PointerDeviceKind.touch);
    await g.moveBy(const Offset(30, 10));
    await tester.pump();
    await g.moveBy(const Offset(30, 10));
    await tester.pump();
    expect(find.byKey(const Key('loupe')), findsOneWidget);
    await g.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('loupe')), findsNothing);

    final m = await tester.startGesture(_at(0.2, 0.2), kind: PointerDeviceKind.mouse);
    await m.moveBy(const Offset(30, 10));
    await tester.pump();
    await m.moveBy(const Offset(30, 10));
    await tester.pump();
    expect(find.byKey(const Key('loupe')), findsNothing);
    await m.up();
    await tester.pumpAndSettle();
  });

  testWidgets('다음 상자: 그 상자로 확대, 끝나면 맞춤으로', (tester) async {
    final vm = await _vm();
    addTearDown(vm.dispose);
    await tester.runAsync(() => vm.addBox(0.1, 0.1, 0.2, 0.2));
    await _pump(tester, vm);
    vm.selectNextBox();
    await tester.pump();
    await tester.pump();
    expect(_zoomKey.currentState!.scale, greaterThan(2));
    vm.selectNextBox();
    await tester.pump();
    await tester.pump();
    expect(_zoomKey.currentState!.scale, closeTo(1, 1e-6));
  });

  testWidgets('트랙패드: 핀치는 확대, 두 손가락 끌기는 상자를 그리지 않음', (tester) async {
    final vm = await _vm();
    addTearDown(vm.dispose);
    await _pump(tester, vm);
    final pad = TestPointer(7, PointerDeviceKind.trackpad);
    await tester.sendEventToBinding(pad.panZoomStart(_at(0.5, 0.5)));
    await tester.sendEventToBinding(pad.panZoomUpdate(_at(0.5, 0.5), pan: const Offset(30, 0), scale: 2));
    await tester.sendEventToBinding(pad.panZoomEnd());
    await tester.pumpAndSettle();
    expect(_zoomKey.currentState!.scale, closeTo(2, 0.01));
    expect(vm.boxes, isEmpty);
  });
}

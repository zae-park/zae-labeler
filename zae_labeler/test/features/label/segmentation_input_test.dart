// test/features/label/segmentation_input_test.dart
//
// 세그멘테이션 화면의 데스크톱·터치 조작:
//  휠 확대, Shift+휠 브러시 크기, 오른쪽 클릭 빠른 메뉴 / 터치 길게 누르기 빠른 메뉴, 두 손가락은 칠하지 않음,
//  터치 채우기는 손을 뗄 때 적용, 휴대폰 폭의 한 줄 이동 막대·설정 시트.
import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/label/application/export/image_codec.dart';
import 'package:zae_labeler/src/features/label/application/labeling_providers.dart';
import 'package:zae_labeler/src/features/label/presentation/pages/labeling_page.dart';
import 'package:zae_labeler/src/features/label/presentation/widgets/bounding_box_canvas.dart';
import 'package:zae_labeler/src/features/label/presentation/widgets/segmentation_grid.dart';
import 'package:zae_labeler/src/features/label/presentation/widgets/viewers/image_aligned_overlay.dart';
import 'package:zae_labeler/src/features/label/application/view_models/bounding_box_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/segmentation_labeling_view_model.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import 'package:zae_labeler/src/features/autolabel/application/local_models_provider.dart';
import 'package:zae_labeler/src/features/autolabel/presentation/smart_segment.dart' show resetSmartSegmentCache;

import '../autolabel/local_models_test.dart' show FakeLocalModelEngine;
import '../../support/in_memory_storage_helper.dart';

void main() {
  late Project project;
  late ProviderContainer container;

  Future<void> waitForCanvas(WidgetTester tester) async {
    bool ready() => find.byType(SegmentationGrid).evaluate().isNotEmpty || find.byType(BoundingBoxCanvas).evaluate().isNotEmpty;
    for (var i = 0; i < 100 && !ready(); i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }

  setUp(resetSmartSegmentCache);

  Future<Object> pumpMode(WidgetTester tester, LabelingMode mode, {Size size = const Size(1400, 1000), List overrides = const []}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'labeling_guide_seen': const ['box', 'item', 'mask', 'pair', 'point', 'polygon', 'textSpan', 'timeSpan'],
    });
    final prefs = await SharedPreferences.getInstance();
    final png = encodeGrayPng(100, 100, Uint8List(100 * 100));
    project = Project(
      id: 'p',
      name: 'Seg',
      mode: mode,
      classes: const ['road', 'car'],
      dataInfos: [for (var i = 0; i < 3; i++) DataInfo(id: 'd$i', fileName: 'img$i.png', base64Content: 'data:image/png;base64,${base64Encode(png)}')],
    );
    container = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(InMemoryStorageHelper()),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(prefs),
        ...overrides.cast(),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: LabelingPage(project: project),
        ),
      ),
    );
    // 이미지 디코딩은 실제 비동기(웹은 브라우저 디코더라 더 느림) → 편집 캔버스가 나올 때까지 기다립니다.
    await waitForCanvas(tester);
    expect(find.byType(ImageAlignedOverlay), findsOneWidget);
    return container.read(labelingViewModelProvider(project)).requireValue;
  }

  Future<SegmentationLabelingViewModel> pump(WidgetTester tester, {Size size = const Size(1400, 1000), List overrides = const []}) async =>
      (await pumpMode(tester, LabelingMode.multiClassSegmentation, size: size, overrides: overrides)) as SegmentationLabelingViewModel;

  bool anyPainted(SegmentationLabelingViewModel vm) => vm.labelGrid.any((r) => r.any((c) => c != SegmentationLabelingViewModel.emptyCell));

  testWidgets('AI 선택: 웹(모델 사용 가능)이 아니면 도구가 없음', (tester) async {
    // 브라우저에서 도는 테스트는 실제 엔진이 지원으로 잡히므로 지원 안 함을 직접 넣습니다.
    await pump(tester, overrides: [localModelEngineProvider.overrideWithValue(FakeLocalModelEngine()..isSupported = false)]);
    expect(find.text('AI select'), findsNothing);
  });

  testWidgets('AI 선택: 처음 누르면 모델을 받아 칠하고, Shift+클릭은 빼기 점, Enter는 다음 물체(A 단축키)', (tester) async {
    // 왼쪽 위 1/4 영역. 제외 점이 있으면 맨 윗줄을 뺍니다.
    final engine = FakeLocalModelEngine()
      ..mask = (n, points) {
        final m = Uint8List(n * n);
        final skipTop = points.any((p) => !p.$3);
        for (var y = skipTop ? 1 : 0; y < n ~/ 2; y++) {
          for (var x = 0; x < n ~/ 2; x++) {
            m[y * n + x] = 1;
          }
        }
        return m;
      };
    final vm = await pump(tester, overrides: [localModelEngineProvider.overrideWithValue(engine)]);
    await tester.pump();
    expect(vm.smartAvailable, isTrue);
    expect(find.text('AI select'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.pump();
    expect(vm.tool, SegTool.smart);
    expect(find.byKey(const Key('seg-smart-options')), findsOneWidget);
    expect(find.textContaining('SlimSAM'), findsOneWidget, reason: '받은 모델이 없으면 가벼운 모델');
    expect(find.textContaining('WebGPU'), findsNothing, reason: 'WebGPU를 못 쓰면 CPU 안내');

    Future<void> settle() async {
      for (var i = 0; i < 40 && vm.smartBusy || i == 0; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
    }

    final rect = tester.getRect(find.byType(SegmentationGrid));
    await tester.tapAt(rect.topLeft + Offset(rect.width * 0.25, rect.height * 0.25));
    await settle();
    expect(engine.loaded, ['slimsam'], reason: '처음 쓸 때 받음');
    final (key, points, n) = engine.segmentCalls.single;
    expect(key, startsWith('p/0#'));
    expect(points.single.$1, closeTo(0.25, 0.05));
    expect(points.single.$2, closeTo(0.25, 0.05));
    expect(points.single.$3, isTrue);
    expect(vm.currentSegmentation.segments['road']!.indices.length, (n ~/ 2) * (n ~/ 2));
    expect(find.byKey(const Key('seg-smart-done')), findsOneWidget);

    // Shift+클릭 → 제외 점을 더해 같은 물체를 다시 칠함(맨 윗줄 빠짐)
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.tapAt(rect.topLeft + Offset(rect.width * 0.1, rect.height * 0.01), kind: PointerDeviceKind.mouse);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await settle();
    expect(engine.segmentCalls.last.$2.map((p) => p.$3), [true, false]);
    expect(vm.currentSegmentation.segments['road']!.indices.length, (n ~/ 2 - 1) * (n ~/ 2));
    expect(vm.smartPoints.length, 2);

    // Enter → 이 물체 확정, 칠한 것은 그대로
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(vm.smartActive, isFalse);
    expect(find.byKey(const Key('seg-smart-done')), findsNothing);
    expect(vm.currentSegmentation.segments['road']!.indices.length, (n ~/ 2 - 1) * (n ~/ 2));
    expect(vm.smartError, isNull);
  });

  testWidgets('AI 선택: 터치는 빼기 버튼으로 제외 점, Esc(취소 버튼)는 물체를 칠하기 전으로', (tester) async {
    final engine = FakeLocalModelEngine()..mask = (n, points) => Uint8List(n * n)..fillRange(0, n * (points.every((p) => p.$3) ? 2 : 1), 1);
    final vm = await pump(tester, overrides: [localModelEngineProvider.overrideWithValue(engine)]);
    await tester.pump();
    vm.setTool(SegTool.smart);
    await tester.pump();
    Future<void> settle() async {
      for (var i = 0; i < 40 && vm.smartBusy || i == 0; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
    }

    final rect = tester.getRect(find.byType(SegmentationGrid));
    final g = await tester.startGesture(rect.center, kind: PointerDeviceKind.touch);
    await g.up();
    await settle();
    final n = vm.gridSize;
    expect(vm.currentSegmentation.segments['road']!.indices.length, 2 * n);

    await tester.tap(find.text('Subtract'));
    await tester.pump();
    expect(vm.smartExclude, isTrue);
    final g2 = await tester.startGesture(rect.center, kind: PointerDeviceKind.touch);
    await g2.up();
    await settle();
    expect(engine.segmentCalls.last.$2.map((p) => p.$3), [true, false]);
    expect(vm.currentSegmentation.segments['road']!.indices.length, n);

    await tester.tap(find.byKey(const Key('seg-smart-cancel')));
    await settle();
    expect(vm.currentSegmentation.segments, isEmpty);
    expect(vm.canUndo, isFalse);
  });

  testWidgets('데스크톱: 휠은 확대(배율 표시 → 누르면 원래대로), Shift+휠은 브러시 크기, 오른쪽 클릭은 빠른 메뉴', (tester) async {
    final vm = await pump(tester);
    final center = tester.getCenter(find.byType(SegmentationGrid));

    await tester.sendEventToBinding(PointerScrollEvent(position: center, scrollDelta: const Offset(0, -300)));
    await tester.pump();
    expect(find.byKey(const Key('zoom-reset')), findsOneWidget);
    await tester.tap(find.byKey(const Key('zoom-reset')));
    await tester.pump();
    expect(find.byKey(const Key('zoom-reset')), findsNothing);

    final before = vm.brushSize;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendEventToBinding(PointerScrollEvent(position: center, scrollDelta: const Offset(0, -100)));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(vm.brushSize, before + 1);
    expect(find.byKey(const Key('zoom-reset')), findsNothing, reason: 'Shift+휠은 확대하지 않음');

    // 오른쪽 클릭 → 빠른 메뉴, 채우기 고르면 닫히고 도구가 바뀜. 칠해지지 않음.
    final g = await tester.startGesture(center, kind: PointerDeviceKind.mouse, buttons: kSecondaryMouseButton);
    await g.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('seg-quick-menu')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quick-tool-fill')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('seg-quick-menu')), findsNothing);
    expect(vm.tool, SegTool.fill);
    expect(anyPainted(vm), isFalse);
  });

  testWidgets('터치: 길게 누르면 칠하지 않고 빠른 메뉴, 한 손가락 드래그는 칠함', (tester) async {
    final vm = await pump(tester, size: const Size(400, 860));
    final rect = tester.getRect(find.byType(SegmentationGrid));

    final g = await tester.startGesture(rect.center, kind: PointerDeviceKind.touch);
    await tester.pump(const Duration(milliseconds: 600));
    await g.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('seg-quick-menu')), findsOneWidget);
    expect(anyPainted(vm), isFalse, reason: '길게 누른 자리는 칠하지 않음');
    await tester.tap(find.byKey(const ValueKey('quick-class-1')));
    await tester.pumpAndSettle();
    expect(vm.selectedClass, 'car');

    final d = await tester.startGesture(rect.center, kind: PointerDeviceKind.touch);
    await d.moveBy(const Offset(40, 0));
    await d.up();
    await tester.pump();
    expect(anyPainted(vm), isTrue);
  });

  testWidgets('터치: 두 손가락은 확대·이동만 하고 칠하지 않음', (tester) async {
    final vm = await pump(tester, size: const Size(400, 860));
    final c = tester.getRect(find.byType(SegmentationGrid)).center;

    final a = await tester.startGesture(c - const Offset(20, 0), kind: PointerDeviceKind.touch, pointer: 1);
    final b = await tester.startGesture(c + const Offset(20, 0), kind: PointerDeviceKind.touch, pointer: 2);
    for (var i = 0; i < 5; i++) {
      await a.moveBy(const Offset(-10, 0));
      await b.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(anyPainted(vm), isFalse);
    expect(find.byKey(const Key('zoom-reset')), findsOneWidget, reason: '벌리면 확대');
  });

  testWidgets('터치 채우기는 손을 뗄 때 적용(움직이면 취소)', (tester) async {
    final vm = await pump(tester, size: const Size(400, 860));
    vm.setFillByColor(false);
    vm.setTool(SegTool.fill);
    await tester.pump();
    final c = tester.getRect(find.byType(SegmentationGrid)).center;

    final moved = await tester.startGesture(c, kind: PointerDeviceKind.touch);
    await moved.moveBy(const Offset(60, 0));
    await moved.up();
    await tester.pump();
    expect(anyPainted(vm), isFalse, reason: '끌면 채우지 않음');

    final tap = await tester.startGesture(c, kind: PointerDeviceKind.touch);
    expect(anyPainted(vm), isFalse, reason: '누르는 순간에는 아직');
    await tap.up();
    await tester.pump();
    expect(anyPainted(vm), isTrue);
  });

  testWidgets('휴대폰 폭: 한 줄 이동 막대(가운데를 누르면 항목 시트), 설정 시트', (tester) async {
    final vm = await pump(tester, size: const Size(400, 860));
    expect(find.byKey(const Key('compact-progress')), findsOneWidget);
    expect(find.byKey(const ValueKey('strip-0')), findsNothing, reason: '항목 목록은 시트 안으로');

    await tester.tap(find.byKey(const Key('compact-progress')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('item-row-2')));
    await tester.pump(const Duration(milliseconds: 400)); // 시트 닫힘 + 이동(로딩 표시는 계속 움직여 settle하지 않음)
    expect(vm.currentIndex, 2);
    await waitForCanvas(tester);

    await tester.tap(find.byKey(const Key('seg-settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('seg-resolution')), findsOneWidget);
  });

  testWidgets('바운딩 박스: 두 손가락으로 벌리면 확대만 하고 상자를 만들지 않음, 한 손가락 드래그는 상자', (tester) async {
    final vm = await pumpMode(tester, LabelingMode.boundingBox, size: const Size(400, 860)) as BoundingBoxLabelingViewModel;
    final c = tester.getRect(find.byType(BoundingBoxCanvas)).center;

    final a = await tester.startGesture(c - const Offset(10, 10), kind: PointerDeviceKind.touch, pointer: 1);
    final b = await tester.startGesture(c + const Offset(10, 10), kind: PointerDeviceKind.touch, pointer: 2);
    for (var i = 0; i < 6; i++) {
      await a.moveBy(const Offset(-8, -8));
      await b.moveBy(const Offset(8, 8));
      await tester.pump();
    }
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(vm.boxes, isEmpty);
    expect(find.byKey(const Key('zoom-reset')), findsOneWidget);

    final d = await tester.startGesture(c - const Offset(30, 30), kind: PointerDeviceKind.touch);
    for (var i = 0; i < 6; i++) {
      await d.moveBy(const Offset(10, 10));
      await tester.pump();
    }
    await d.up();
    await tester.pumpAndSettle();
    expect(vm.boxes, hasLength(1));
  });
}

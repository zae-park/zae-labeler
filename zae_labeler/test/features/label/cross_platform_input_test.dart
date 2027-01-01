// test/features/label/cross_platform_input_test.dart
//
// 세그멘테이션 밖의 라벨링 모드도 데스크톱(마우스·키보드)과 터치 양쪽에서 쓸 수 있는지:
//  박스·다각형·키포인트: 오른쪽 클릭 / 길게 누르기 빠른 메뉴, 터치는 넉넉한 손잡이 판정
//  휴대폰 폭: 객체 목록은 아래 시트로
//  분류: 휠 확대, 터치 좌우 밀기로 이전/다음
//  텍스트 구간: 선택 메뉴에서 바로 클래스 붙이기
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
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
import 'package:zae_labeler/src/features/label/presentation/widgets/keypoint_canvas.dart';
import 'package:zae_labeler/src/features/label/presentation/widgets/polygon_canvas.dart';
import 'package:zae_labeler/src/features/label/presentation/widgets/zoom_pan_canvas.dart';
import 'package:zae_labeler/src/features/label/application/view_models/bounding_box_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/classification_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/keypoint_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/polygon_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/text_span_labeling_view_model.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

const _desktop = Size(1400, 1000);
const _phone = Size(400, 860);

void main() {
  late ProviderContainer container;

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(finder, findsWidgets);
  }

  Future<T> pumpMode<T extends LabelingViewModel>(
    WidgetTester tester,
    LabelingMode mode,
    Finder ready, {
    Size size = _desktop,
    List<String> classes = const ['road', 'car'],
    List<DataInfo>? data,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'labeling_guide_seen': const ['box', 'item', 'mask', 'pair', 'point', 'polygon', 'textSpan', 'timeSpan'],
    });
    final prefs = await SharedPreferences.getInstance();
    final png = encodeGrayPng(100, 100, Uint8List(100 * 100));
    final project = Project(
      id: 'p',
      name: 'P',
      mode: mode,
      classes: classes,
      dataInfos: data ?? [for (var i = 0; i < 3; i++) DataInfo(id: 'd$i', fileName: 'img$i.png', base64Content: 'data:image/png;base64,${base64Encode(png)}')],
    );
    container = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(InMemoryStorageHelper()),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(prefs),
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
    await waitFor(tester, ready);
    return container.read(labelingViewModelProvider(project)).requireValue as T;
  }

  Future<void> rightClick(WidgetTester tester, Offset at) async {
    final g = await tester.startGesture(at, kind: PointerDeviceKind.mouse, buttons: kSecondaryMouseButton);
    await g.up();
    await tester.pumpAndSettle();
  }

  Future<void> longPress(WidgetTester tester, Offset at) async {
    final g = await tester.startGesture(at, kind: PointerDeviceKind.touch);
    await tester.pump(const Duration(milliseconds: 700));
    await g.up();
    await tester.pumpAndSettle();
  }

  Finder menu() => find.byKey(const Key('label-quick-menu'));

  group('박스', () {
    testWidgets('오른쪽 클릭: 누른 상자를 고르고 메뉴에서 클래스 바꾸기·지우기, 그리지 않음', (tester) async {
      final vm = await pumpMode<BoundingBoxLabelingViewModel>(tester, LabelingMode.boundingBox, find.byType(BoundingBoxCanvas));
      await vm.addBox(0.2, 0.2, 0.6, 0.6);
      vm.selectBox(null);
      await tester.pump();
      final rect = tester.getRect(find.byType(BoundingBoxCanvas));
      final inside = rect.topLeft + Offset(rect.width * 0.4, rect.height * 0.4);

      await rightClick(tester, inside);
      expect(menu(), findsOneWidget);
      expect(vm.selectedBox, 0, reason: '누른 상자가 골라짐');
      await tester.tap(find.byKey(const ValueKey('quick-chip-1')));
      await tester.pumpAndSettle();
      expect(menu(), findsNothing);
      expect(vm.boxes.single.classLabel, 'car');

      await rightClick(tester, inside);
      await tester.tap(find.byKey(const ValueKey('quick-delete')));
      await tester.pumpAndSettle();
      expect(vm.boxes, isEmpty);
    });

    testWidgets('터치: 길게 누르면 메뉴, 모서리는 손가락 크기만큼 떨어져도 잡힘', (tester) async {
      final vm = await pumpMode<BoundingBoxLabelingViewModel>(tester, LabelingMode.boundingBox, find.byType(BoundingBoxCanvas), size: _phone);
      await vm.addBox(0.2, 0.2, 0.6, 0.6);
      await tester.pump();
      final rect = tester.getRect(find.byType(BoundingBoxCanvas));
      final corner = rect.topLeft + Offset(rect.width * 0.6, rect.height * 0.6);

      await longPress(tester, rect.topLeft + Offset(rect.width * 0.4, rect.height * 0.4));
      expect(menu(), findsOneWidget);
      expect(find.byKey(const ValueKey('quick-undo')), findsOneWidget);
      await tester.tapAt(const Offset(5, 5)); // 바깥을 눌러 닫기
      await tester.pumpAndSettle();
      expect(menu(), findsNothing);

      vm.selectBox(0);
      await tester.pump();
      // 모서리에서 18px 떨어진 곳(마우스 판정 12px 밖)을 손가락으로 끌면 크기 조절
      final g = await tester.startGesture(corner + const Offset(13, 13), kind: PointerDeviceKind.touch);
      await g.moveBy(const Offset(20, 0));
      await g.moveBy(const Offset(20, 0));
      await g.up();
      await tester.pumpAndSettle();
      expect(vm.boxes, hasLength(1), reason: '새 상자를 그리지 않고 기존 상자를 고침');
      expect(vm.boxes.single.right, greaterThan(0.6));
    });

    testWidgets('휴대폰: 상자 목록은 아래 시트로 열고 거기서 지울 수 있음', (tester) async {
      final vm = await pumpMode<BoundingBoxLabelingViewModel>(tester, LabelingMode.boundingBox, find.byType(BoundingBoxCanvas), size: _phone);
      await vm.addBox(0.1, 0.1, 0.3, 0.3);
      await tester.pump();
      expect(find.byKey(const ValueKey('box-0')), findsNothing, reason: '좁은 화면 패널에는 목록을 싣지 않음');
      await tester.tap(find.byKey(const Key('object-list-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('object-list-sheet')), findsOneWidget);
      expect(find.byKey(const ValueKey('box-0')), findsOneWidget);
      await tester.tap(find.descendant(of: find.byKey(const ValueKey('box-0')), matching: find.byIcon(LucideIcons.x)));
      await tester.pumpAndSettle();
      expect(vm.boxes, isEmpty);
    });
  });

  testWidgets('다각형: 그리는 중 길게 누르면 닫기·마지막 점 지우기·취소 메뉴', (tester) async {
    final vm = await pumpMode<PolygonLabelingViewModel>(tester, LabelingMode.polygon, find.byType(PolygonCanvas), size: _phone);
    vm
      ..addDraftPoint(0.1, 0.1)
      ..addDraftPoint(0.5, 0.1)
      ..addDraftPoint(0.5, 0.5)
      ..addDraftPoint(0.3, 0.6);
    await tester.pump();
    final rect = tester.getRect(find.byType(PolygonCanvas));

    await longPress(tester, rect.topLeft + Offset(rect.width * 0.8, rect.height * 0.8));
    expect(menu(), findsOneWidget);
    expect(vm.draft, hasLength(4), reason: '길게 누른 자리에 점을 찍지 않음');
    await tester.tap(find.byKey(const ValueKey('quick-remove-last')));
    await tester.pumpAndSettle();
    expect(vm.draft, hasLength(3));

    await rightClick(tester, rect.topLeft + Offset(rect.width * 0.8, rect.height * 0.8));
    await tester.tap(find.byKey(const ValueKey('quick-finish')));
    await tester.pumpAndSettle();
    expect(vm.polygons, hasLength(1));
    expect(vm.isDrawing, isFalse);
  });

  testWidgets('키포인트: 오른쪽 클릭으로 점을 고르고 가려짐 표시·지우기', (tester) async {
    final vm = await pumpMode<KeypointLabelingViewModel>(tester, LabelingMode.keypoint, find.byType(KeypointCanvas), classes: const ['nose', 'eye']);
    await vm.placePoint(0.3, 0.3);
    await vm.placePoint(0.7, 0.7);
    await tester.pump();
    final rect = tester.getRect(find.byType(KeypointCanvas));

    await rightClick(tester, rect.topLeft + Offset(rect.width * 0.3, rect.height * 0.3));
    expect(menu(), findsOneWidget);
    expect(vm.selectedName, 'nose');
    await tester.tap(find.byKey(const ValueKey('quick-hidden')));
    await tester.pumpAndSettle();
    expect(vm.current['nose']!.visible, isFalse);

    await rightClick(tester, rect.topLeft + Offset(rect.width * 0.7, rect.height * 0.7));
    expect(vm.selectedName, 'eye');
    await tester.tap(find.byKey(const ValueKey('quick-delete')));
    await tester.pumpAndSettle();
    expect(vm.current['eye'], isNull);
  });

  group('분류', () {
    testWidgets('터치: 좌우로 밀면 다음/이전 항목, 짧게 밀면 그대로', (tester) async {
      final vm = await pumpMode<LabelingViewModel>(tester, LabelingMode.singleClassification, find.byType(ZoomPanCanvas), size: _phone);
      final center = tester.getCenter(find.byType(ZoomPanCanvas));
      expect(find.byKey(const Key('viewer-input-hint')), findsOneWidget);

      Future<void> swipe(double dx) async {
        final g = await tester.startGesture(center, kind: PointerDeviceKind.touch);
        await g.moveBy(Offset(dx / 2, 0));
        await g.moveBy(Offset(dx / 2, 0));
        await g.up();
        await tester.pumpAndSettle();
      }

      await swipe(-120);
      expect(vm.currentIndex, 1);
      await swipe(-20);
      expect(vm.currentIndex, 1, reason: '짧은 이동은 무시');
      await swipe(120);
      expect(vm.currentIndex, 0);
    });

    testWidgets('데스크톱: 휠로 확대하면 밀어도 넘어가지 않고 이동만', (tester) async {
      final vm = await pumpMode<LabelingViewModel>(tester, LabelingMode.singleClassification, find.byType(ZoomPanCanvas));
      final center = tester.getCenter(find.byType(ZoomPanCanvas));
      await tester.sendEventToBinding(PointerScrollEvent(position: center, scrollDelta: const Offset(0, -300)));
      await tester.pump();
      expect(find.byKey(const Key('zoom-reset')), findsOneWidget);

      final g = await tester.startGesture(center, kind: PointerDeviceKind.touch);
      await g.moveBy(const Offset(-80, 0));
      await g.moveBy(const Offset(-80, 0));
      await g.up();
      await tester.pumpAndSettle();
      expect(vm.currentIndex, 0, reason: '확대 중 한 손가락은 이동');
    });

    testWidgets('터치: 미는 동안 화면이 손가락을 따라오고, 넘기면 원통이 돌며 옆 항목이 가운데로', (tester) async {
      final vm = await pumpMode<LabelingViewModel>(tester, LabelingMode.singleClassification, find.byType(ZoomPanCanvas), size: _phone);
      final center = tester.getCenter(find.byType(ZoomPanCanvas));
      double slide() => tester.widget<AnimatedSlide>(find.descendant(of: find.byType(ZoomPanCanvas).first, matching: find.byType(AnimatedSlide))).offset.dx;

      final g = await tester.startGesture(center, kind: PointerDeviceKind.touch);
      await g.moveBy(const Offset(-50, 0));
      await g.moveBy(const Offset(-50, 0));
      await tester.pump();
      expect(slide(), lessThan(0), reason: '손가락을 따라 왼쪽으로 움직임');
      final startLeft = tester.getRect(find.byKey(const ValueKey('carousel-1'))).left;
      await g.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // 원통이 돌듯 다음 항목 카드가 가운데로 미끄러져 옴(옆 항목도 함께 보임)
      final midLeft = tester.getRect(find.byKey(const ValueKey('carousel-1'))).left;
      expect(midLeft, lessThan(startLeft));
      expect(find.byKey(const ValueKey('carousel-0')), findsOneWidget);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(const ValueKey('carousel-1'))).left, lessThan(midLeft));
      expect(vm.currentIndex, 1);
      expect(find.byType(ZoomPanCanvas), findsOneWidget);
      expect(slide(), 0);

      // 덜 밀면 제자리로 돌아감
      final h = await tester.startGesture(center, kind: PointerDeviceKind.touch);
      await h.moveBy(const Offset(30, 0));
      await tester.pump();
      expect(slide(), greaterThan(0));
      await h.up();
      await tester.pumpAndSettle();
      expect(slide(), 0);
      expect(vm.currentIndex, 1);
    });

    testWidgets('마우스·트랙패드: 끌기나 가로 스크롤로는 넘기지도 확대하지도 않음(맥 두 손가락 뒤로 가기와 겹치지 않게)', (tester) async {
      final vm = await pumpMode<LabelingViewModel>(tester, LabelingMode.singleClassification, find.byType(ZoomPanCanvas));
      final center = tester.getCenter(find.byType(ZoomPanCanvas));

      final g = await tester.startGesture(center, kind: PointerDeviceKind.mouse);
      await g.moveBy(const Offset(-100, 0));
      await g.moveBy(const Offset(-100, 0));
      await g.up();
      await tester.pumpAndSettle();
      expect(vm.currentIndex, 0);

      await tester.sendEventToBinding(PointerScrollEvent(position: center, kind: PointerDeviceKind.trackpad, scrollDelta: const Offset(-200, 0)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('zoom-reset')), findsNothing, reason: '가로 스크롤은 확대가 아님');
      expect(vm.currentIndex, 0);
    });

    testWidgets('원통형 넘김: 옆 항목 카드에 붙은 라벨이 보이고, 옆 카드를 누르면 그 항목으로', (tester) async {
      final vm = await pumpMode<ClassificationLabelingViewModel>(tester, LabelingMode.singleClassification, find.byType(ZoomPanCanvas), size: _phone);
      expect(find.byKey(const ValueKey('item-carousel')), findsOneWidget);
      String caption(int i) =>
          tester.widgetList<Text>(find.descendant(of: find.byKey(ValueKey('carousel-caption-$i')), matching: find.byType(Text))).map((t) => t.data).join(' ');
      expect(caption(1), contains('Not labeled'));

      unawaited(vm.toggleLabel('car'));
      await tester.pumpAndSettle();
      // 자동 다음이 켜져 있으면 이미 넘어가 있어도, 왼쪽 카드에 앞 항목 라벨이 남아 보임
      expect(caption(0), contains('car'));

      final next = vm.currentIndex + 1;
      // 옆 카드는 화면 가장자리에 일부만 보이므로 보이는 쪽을 누름
      final cur = tester.getRect(find.byKey(ValueKey('carousel-${vm.currentIndex}')));
      final carousel = tester.getRect(find.byKey(const ValueKey('item-carousel')));
      await tester.tapAt(Offset((cur.right + carousel.right) / 2, cur.center.dy));
      await tester.pumpAndSettle();
      expect(vm.currentIndex, next, reason: '옆 카드를 누르면 그 항목으로');
    });

    testWidgets('버튼으로 넘겨도 같은 전환을 씀', (tester) async {
      final vm = await pumpMode<LabelingViewModel>(tester, LabelingMode.singleClassification, find.byType(ZoomPanCanvas));
      final startLeft = tester.getRect(find.byKey(const ValueKey('carousel-1'))).left;
      vm.moveNext();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final midLeft = tester.getRect(find.byKey(const ValueKey('carousel-1'))).left;
      expect(midLeft, lessThan(startLeft), reason: '버튼으로 넘겨도 원통이 돌며 바뀜');
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(const ValueKey('carousel-1'))).left, lessThan(midLeft));
      expect(find.byType(ZoomPanCanvas), findsOneWidget);
    });
  });

  testWidgets('텍스트 구간: 단어를 길게 눌러 고르면 선택 메뉴에 클래스 붙이기가 나옴', (tester) async {
    const doc = 'Alice met Bob in Seoul.';
    final vm = await pumpMode<TextSpanLabelingViewModel>(
      tester,
      LabelingMode.textSpan,
      find.byKey(const Key('text-span-body')),
      size: _phone,
      classes: const ['PER', 'LOC'],
      data: [DataInfo(id: 'd0', fileName: 'a.txt', base64Content: base64Encode(utf8.encode(doc)))],
    );
    final body = tester.getRect(find.byKey(const Key('text-span-body')));
    await tester.longPressAt(body.topLeft + const Offset(12, 12));
    await tester.pumpAndSettle();
    expect(find.text('Tag as PER'), findsOneWidget);
    await tester.tap(find.text('Tag as PER'));
    await tester.pumpAndSettle();
    expect(vm.spans, hasLength(1));
    expect(vm.spans.single.classLabel, 'PER');
    expect(vm.spans.single.text, 'Alice');
    // 웹 테스트 호스트는 브라우저 메뉴 끄기(플랫폼 채널)에 답하지 않아 앱 선택 메뉴가 뜨지 않습니다 → 실제 웹은 e2e로 확인.
  }, skip: kIsWeb);
}

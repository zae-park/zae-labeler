// test/features/label/bounding_box_test.dart
//
// 바운딩 박스 모드: 모델 직렬화, VM 편집(그리기·이동·클래스 변경·삭제·실행 취소), 상태, 내보내기(COCO·YOLO·CSV), 화면 그리기.
import 'dart:convert';

import 'package:archive/archive.dart';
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
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/label/application/export/image_codec.dart';
import 'package:zae_labeler/src/features/label/application/export/label_exporter.dart';
import 'package:zae_labeler/src/features/label/application/labeling_providers.dart';
import 'package:zae_labeler/src/infra/repositories/label_repository.dart';
import 'package:zae_labeler/src/features/label/presentation/pages/labeling_page.dart';
import 'package:zae_labeler/src/features/label/presentation/widgets/bounding_box_canvas.dart';
import 'package:zae_labeler/src/features/label/application/label_use_cases.dart';
import 'package:zae_labeler/src/features/label/application/view_models/bounding_box_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/labeling_data_manager.dart';
import 'package:zae_labeler/src/infra/repositories/project_repository.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

final _t = DateTime(2026, 1, 1);

Project _project({List<String> classes = const ['car', 'person'], int items = 2}) => Project(
  id: 'p',
  name: 'Det',
  mode: LabelingMode.boundingBox,
  classes: classes,
  dataInfos: [for (var i = 0; i < items; i++) DataInfo(id: 'd$i', fileName: 'img$i.png')],
);

void main() {
  group('모델', () {
    test('비율 좌표로 저장·복원, 꼭짓점 순서 무관, 0~1로 자름', () {
      final b = BoundingBox.fromCorners('car', 0.8, 0.9, 0.2, -0.1);
      expect((b.x, b.y, b.right, b.bottom), (0.2, 0.0, 0.8, 0.9));
      final m = BoundingBoxLabelModel(dataId: 'd', labeledAt: _t, label: [b]);
      final back = LabelModelConverter.fromJson(LabelingMode.boundingBox, LabelModelConverter.wrap(m)) as BoundingBoxLabelModel;
      expect(back.boxes.single, b);
      expect(back.isLabeled, isTrue);
      expect(LabelModelFactory.createNew(LabelingMode.boundingBox, dataId: 'x').isLabeled, isFalse);
    });

    test('이동은 이미지 밖으로 나가지 않는다', () {
      const b = BoundingBox(classLabel: 'c', x: 0.7, y: 0.7, w: 0.2, h: 0.2);
      final m = b.movedBy(0.5, -1);
      expect((m.x, m.y), (0.8, 0.0));
    });

    test('상태: 상자가 있으면 완료, 프로젝트에 없는 클래스가 섞이면 경고', () {
      final uc = LabelUseCases.from(LabelRepository(storageHelper: InMemoryStorageHelper()), ProjectRepository(storageHelper: InMemoryStorageHelper()));
      final p = _project();
      BoundingBoxLabelModel m(String c) => BoundingBoxLabelModel(
        dataId: 'd',
        labeledAt: _t,
        label: [BoundingBox(classLabel: c, x: 0, y: 0, w: .1, h: .1)],
      );
      expect(uc.statusOf(p, m('car')), LabelStatus.complete);
      expect(uc.statusOf(p, m('truck')), LabelStatus.warning);
      expect(uc.statusOf(p, BoundingBoxLabelModel(dataId: 'd', labeledAt: _t, label: const [])), LabelStatus.incomplete);
    });
  });

  group('VM', () {
    late InMemoryStorageHelper storage;
    late BoundingBoxLabelingViewModel vm;

    setUp(() async {
      storage = InMemoryStorageHelper();
      final p = _project();
      vm = BoundingBoxLabelingViewModel(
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

    test('그리기 → 저장, 너무 작은 상자는 무시, 새 상자는 선택하지 않고 꼬리표만', () async {
      expect(vm.selectedClass, 'car');
      expect(await vm.addBox(0.1, 0.1, 0.4, 0.5), isTrue);
      expect(await vm.addBox(0.5, 0.5, 0.501, 0.9), isFalse);
      expect(vm.boxes, hasLength(1));
      expect(vm.selectedBox, isNull, reason: '클래스 칩이 방금 그린 상자를 바꾸지 않게');
      expect(vm.lastAddedBox, 0);
      expect((storage.stored('p', 'd0') as BoundingBoxLabelModel).boxes.single.classLabel, 'car');
    });

    test('선택한 상자의 클래스 바꾸기·옮기기·지우기·실행 취소', () async {
      await vm.addBox(0.1, 0.1, 0.4, 0.5);
      vm.selectBox(0);
      await vm.setSelectedClass('person');
      expect(vm.boxes.single.classLabel, 'person', reason: '선택한 상자도 바뀜');

      await vm.updateBox(0, vm.boxes.single.movedBy(0.1, 0));
      expect(vm.boxes.single.x, closeTo(0.2, 1e-9));

      expect(vm.boxAt(0.3, 0.3), 0);
      expect(vm.boxAt(0.95, 0.95), isNull);

      await vm.deleteSelected();
      expect(vm.boxes, isEmpty);
      await vm.undo();
      expect(vm.boxes, hasLength(1));
      await vm.redo();
      expect(vm.boxes, isEmpty);
    });

    test('겹친 상자: 작은 상자부터 고르고, 다음 상자로 차례로 돌며 끝에서 선택을 푼다', () async {
      await vm.addBox(0.0, 0.0, 0.9, 0.9); // 큰 상자(나중에 그려도)
      await vm.addBox(0.2, 0.2, 0.4, 0.4); // 안쪽 작은 상자
      await vm.addBox(0.1, 0.1, 0.5, 0.5); // 중간
      expect(vm.boxesAt(0.3, 0.3), [1, 2, 0]);
      expect(vm.boxAt(0.3, 0.3), 1);

      final tick = vm.focusTick;
      expect(vm.selectNextBox(), isTrue);
      expect(vm.selectedBox, 0);
      expect(vm.focusTarget, 0);
      expect(vm.focusTick, tick + 1, reason: '화면에 확대 요청');
      vm.selectNextBox();
      vm.selectNextBox();
      expect(vm.selectedBox, 2);
      expect(vm.selectNextBox(), isFalse, reason: '끝을 지나면 선택을 풀고 맞춤으로');
      expect(vm.selectedBox, isNull);
      expect(vm.focusTarget, isNull);
      expect(vm.selectNextBox(backwards: true), isTrue);
      expect(vm.selectedBox, 2);
    });

    test('꼬리표로 클래스 바꾸기: 선택 없이 그 상자만, 다음 상자 클래스도 따라감', () async {
      await vm.addBox(0.1, 0.1, 0.4, 0.5);
      await vm.setBoxClass(0, 'person');
      expect(vm.boxes.single.classLabel, 'person');
      expect(vm.selectedBox, isNull);
      expect(vm.selectedClass, 'person', reason: '마지막에 쓴 클래스로 다음 상자를 그림');
      vm.dismissLastAdded();
      expect(vm.lastAddedBox, isNull);
      // 선택이 없을 때 칩은 다음에 그릴 클래스만 바꿈
      await vm.setSelectedClass('car');
      expect(vm.boxes.single.classLabel, 'person');
    });

    test('복제·미세 이동', () async {
      await vm.addBox(0.1, 0.1, 0.3, 0.3);
      vm.selectBox(0);
      await vm.duplicateSelected();
      expect(vm.boxes, hasLength(2));
      expect(vm.selectedBox, 1);
      expect(vm.boxes[1].x, closeTo(0.12, 1e-9));
      await vm.nudgeSelected(0.001, -0.01);
      expect(vm.boxes[1].x, closeTo(0.121, 1e-6));
      expect(vm.boxes[1].y, closeTo(0.11, 1e-6));
      await vm.undo();
      expect(vm.boxes[1].x, closeTo(0.12, 1e-9));
    });

    test('다른 항목으로 가면 선택과 기록이 비워진다', () async {
      await vm.addBox(0.1, 0.1, 0.4, 0.5);
      await vm.moveNext();
      expect(vm.selectedBox, isNull);
      expect(vm.canUndo, isFalse);
      expect(vm.boxes, isEmpty);
    });
  });

  group('내보내기', () {
    final png = encodeGrayPng(200, 100, Uint8List(200 * 100));
    final labels = <String, LabelModel>{
      'd0': BoundingBoxLabelModel(
        dataId: 'd0',
        labeledAt: _t,
        label: const [
          BoundingBox(classLabel: 'person', x: 0.1, y: 0.2, w: 0.5, h: 0.4),
          BoundingBox(classLabel: 'car', x: 0, y: 0, w: 0.25, h: 0.5),
        ],
      ),
    };
    LabelExporter exporter() => LabelExporter(project: _project(), labels: labels, readData: (d) async => d.id == 'd0' ? png : null);

    test('형식 목록: COCO·YOLO·VOC·Label Studio·HF·CSV·JSONL·앱 JSON, 기본은 COCO', () {
      expect(exportFormatsFor(LabelingMode.boundingBox).toSet(), {
        ExportFormat.appJson,
        ExportFormat.csv,
        ExportFormat.jsonl,
        ExportFormat.coco,
        ExportFormat.yolo,
        ExportFormat.vocXml,
        ExportFormat.labelStudio,
        ExportFormat.huggingFace,
      });
      expect(defaultExportFormat(LabelingMode.boundingBox), ExportFormat.coco);
    });

    test('COCO: 픽셀 bbox·area, 카테고리는 프로젝트 클래스 순서', () async {
      final doc = jsonDecode(utf8.decode((await exporter().build(const ExportOptions(formats: {ExportFormat.coco}))).bytes));
      expect(doc['images'].single, {'id': 1, 'file_name': 'img0.png', 'width': 200, 'height': 100});
      expect([for (final c in doc['categories']) c['name']], ['car', 'person']);
      final person = (doc['annotations'] as List).firstWhere((a) => a['category_id'] == 2);
      expect(person['bbox'], [20, 20, 100, 40]);
      expect(person['area'], 4000);
    });

    test('YOLO: 이미지마다 txt(클래스번호 cx cy w h) + classes.txt', () async {
      final a = await exporter().build(const ExportOptions(formats: {ExportFormat.yolo}));
      final files = {for (final f in ZipDecoder().decodeBytes(a.bytes).files) f.name: utf8.decode(f.content)};
      expect(files['classes.txt'], 'car\nperson\n');
      expect(files['labels/img0.txt']!.trim().split('\n'), ['1 0.350000 0.400000 0.500000 0.400000', '0 0.125000 0.250000 0.250000 0.500000']);
    });

    test('CSV: 상자마다 한 줄, 픽셀 좌표와 이미지 크기', () async {
      final a = await exporter().build(const ExportOptions(formats: {ExportFormat.csv}));
      final rows = utf8.decode(a.bytes.sublist(3)).trim().split('\r\n');
      expect(rows.first, 'file_name,class,x_min,y_min,x_max,y_max,image_width,image_height');
      expect(rows[1], 'img0.png,person,20,20,120,60,200,100');
    });
  });

  testWidgets('화면: 이미지 위를 끌면 상자가 생기고, Delete로 지운다', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'labeling_guide_seen': const ['box', 'item', 'mask', 'pair', 'point', 'polygon', 'textSpan', 'timeSpan'],
    });
    final prefs = await SharedPreferences.getInstance();
    final png = encodeGrayPng(200, 100, Uint8List(200 * 100));
    final project = Project(
      id: 'p',
      name: 'Det',
      mode: LabelingMode.boundingBox,
      classes: const ['car'],
      dataInfos: [DataInfo(id: 'd0', fileName: 'wide.png', base64Content: 'data:image/png;base64,${base64Encode(png)}')],
    );
    final storage = InMemoryStorageHelper();
    final c = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(storage),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: LabelingPage(project: project),
        ),
      ),
    );
    for (var i = 0; i < 10 && find.byType(BoundingBoxCanvas).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    final area = tester.getRect(find.byType(BoundingBoxCanvas));
    expect(area.width / area.height, closeTo(2, 0.01), reason: '캔버스 = 이미지 영역');

    await tester.dragFrom(area.topLeft + Offset(area.width * .1, area.height * .1), Offset(area.width * .4, area.height * .5));
    await tester.pumpAndSettle();
    final vm = c.read(labelingViewModelProvider(project)).requireValue as BoundingBoxLabelingViewModel;
    expect(vm.boxes, hasLength(1));
    expect(vm.boxes.single.x, closeTo(0.1, 0.02));
    expect(vm.boxes.single.w, closeTo(0.4, 0.03));
    expect(find.text('car'), findsWidgets);
    expect(find.byKey(const Key('box-class-tag')), findsOneWidget, reason: '방금 그린 상자에 클래스 꼬리표');

    // 탭해서 고른 뒤 Delete
    await tester.tapAt(area.topLeft + Offset(area.width * .3, area.height * .3));
    await tester.pumpAndSettle();
    expect(vm.selectedBox, 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pumpAndSettle();
    expect(vm.boxes, isEmpty);
  });
}

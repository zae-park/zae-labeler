// test/features/label/mark_tags_test.dart
//
// 표시별 태그(속성): 하위 호환 JSON, 모델·프로젝트 저장, VM 켜고 끄기, 내보내기 열, 코덱, 화면.
import 'dart:convert';

import 'package:archive/archive.dart';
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
import 'package:zae_labeler/src/core/models/label/label_taxonomy.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/core/codec/label_codec.dart';
import 'package:zae_labeler/src/features/label/application/export/label_exporter.dart';
import 'package:zae_labeler/src/features/label/application/labeling_providers.dart';
import 'package:zae_labeler/src/infra/repositories/label_repository.dart';
import 'package:zae_labeler/src/features/label/presentation/pages/labeling_page.dart';
import 'package:zae_labeler/src/features/label/application/label_use_cases.dart';
import 'package:zae_labeler/src/features/label/application/view_models/bounding_box_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/labeling_data_manager.dart';
import 'package:zae_labeler/src/features/label/application/view_models/time_span_labeling_view_model.dart';
import 'package:zae_labeler/src/infra/repositories/project_repository.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

final _t = DateTime(2026, 1, 1);

Project _boxProject({List<String> tags = const ['occluded', 'truncated']}) => Project(
  id: 'p',
  name: 'P',
  mode: LabelingMode.boundingBox,
  classes: const ['car', 'person'],
  tags: tags,
  dataInfos: const [DataInfo(id: 'd0', fileName: 'a.png')],
);

void main() {
  group('하위 호환', () {
    test('태그 없는 기존 JSON은 그대로 읽고, 태그가 없으면 다시 쓸 때도 같은 JSON', () {
      const oldBox = {'class': 'car', 'x': 0.1, 'y': 0.2, 'w': 0.3, 'h': 0.4};
      expect(BoundingBox.fromJson(oldBox)!.tags, isEmpty);
      expect(BoundingBox.fromJson(oldBox)!.toJson(), oldBox);

      final oldPoly = {
        'class': 'car',
        'points': [
          [0.1, 0.1],
          [0.5, 0.1],
          [0.3, 0.5],
        ],
      };
      expect(PolygonShape.fromJson(oldPoly)!.toJson(), PolygonShape.fromJson(oldPoly)!.toJson()..remove('tags'));
      expect(PolygonShape.fromJson(oldPoly)!.toJson().containsKey('tags'), isFalse);

      const oldSpan = {'start': 0, 'end': 5, 'class': 'PER', 'text': 'Alice'};
      expect(EntitySpan.fromJson(oldSpan)!.toJson(), oldSpan);
      const oldTime = {'start': 0, 'end': 5, 'class': 'a'};
      expect(TimeSpan.fromJson(oldTime)!.toJson(), oldTime);

      final oldProject = {
        'id': 'p',
        'name': 'P',
        'mode': 'boundingBox',
        'classes': ['car'],
        'dataInfos': [],
      };
      final p = Project.fromJson(oldProject);
      expect(p.tags, isEmpty);
      expect(p.toJson(includeLabels: false), oldProject);
    });

    test('태그 저장·복원, 문자열만·중복 제거', () {
      final b = BoundingBox.fromJson({
        'class': 'car',
        'x': 0.1,
        'y': 0.2,
        'w': 0.3,
        'h': 0.4,
        'tags': ['occluded', 'occluded', 3, '', 'truncated'],
      })!;
      expect(b.tags, ['occluded', 'truncated']);
      expect(BoundingBox.fromJson(b.toJson()), b);
      expect(b == b.copyWith(tags: const ['occluded']), isFalse, reason: '태그가 다르면 다른 표시');
      expect(b.movedBy(0.1, 0).tags, b.tags, reason: '옮겨도 태그 유지');

      final m = TimeSpanLabelModel(
        dataId: 'd',
        labeledAt: _t,
        label: const [
          TimeSpan(start: 0, end: 3, classLabel: 'a', tags: ['uncertain']),
        ],
      );
      expect(TimeSpanLabelModel.fromPayloadJson(dataId: 'd', labeledAt: _t, payload: m.toPayloadJson()).spans, m.spans);

      final p = _boxProject();
      expect(Project.fromJson(p.toJson()).tags, ['occluded', 'truncated']);
      expect(toggleTag(const ['a'], 'b'), ['a', 'b']);
      expect(toggleTag(const ['a', 'b'], 'a'), ['b']);
    });

    test('태그를 붙일 수 있는 모드', () {
      expect(
        [
          for (final m in LabelingMode.values)
            if (m.taxonomy.attributes) m,
        ],
        [LabelingMode.boundingBox, LabelingMode.polygon, LabelingMode.textSpan, LabelingMode.timeSeriesSpan],
      );
    });
  });

  group('VM', () {
    test('상자: 고른 상자에만 태그를 켜고 끔, 프로젝트에 없는 태그는 무시, 실행 취소', () async {
      final storage = InMemoryStorageHelper();
      final p = _boxProject();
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
      addTearDown(vm.dispose);
      await vm.initialize();
      expect(vm.selectedMarkTags, isNull);
      await vm.addBox(0.1, 0.1, 0.4, 0.5);
      expect(vm.selectedMarkTags, isNull, reason: '새 상자는 선택하지 않음');
      vm.selectBox(0);
      expect(vm.selectedMarkTags, isEmpty);
      await vm.toggleSelectedTag('occluded');
      await vm.toggleSelectedTag('nope');
      expect(vm.boxes.single.tags, ['occluded']);
      final saved = await LabelRepository(storageHelper: storage).loadLabel(projectId: 'p', dataId: 'd0', dataPath: '', mode: LabelingMode.boundingBox);
      expect((saved as BoundingBoxLabelModel).boxes.single.tags, ['occluded']);
      await vm.toggleSelectedTag('occluded');
      expect(vm.boxes.single.tags, isEmpty);
      await vm.undo();
      expect(vm.boxes.single.tags, ['occluded']);
    });
  });

  group('내보내기·코덱', () {
    Future<String> csvOf(Project p, Map<String, LabelModel> labels) async {
      final a = await LabelExporter(project: p, labels: labels, readData: (_) async => null).build(const ExportOptions(formats: {ExportFormat.csv}));
      if (!a.fileName.endsWith('.zip')) return utf8.decode(a.bytes);
      return utf8.decode(ZipDecoder().decodeBytes(a.bytes).files.firstWhere((f) => f.name.endsWith('labels.csv')).content);
    }

    final labels = {
      'd0': BoundingBoxLabelModel(
        dataId: 'd0',
        labeledAt: _t,
        label: const [
          BoundingBox(classLabel: 'car', x: 0.1, y: 0.1, w: 0.2, h: 0.2, tags: ['occluded', 'truncated']),
        ],
      ),
    };

    test('CSV: 태그가 있는 프로젝트만 tags 열', () async {
      final tagged = const LineSplitter().convert(await csvOf(_boxProject(), labels));
      expect(tagged.first, endsWith(',tags'));
      expect(tagged[1], endsWith(',occluded;truncated'));
      final plain = const LineSplitter().convert(await csvOf(_boxProject(tags: const []), labels));
      expect(plain.first, 'file_name,class,x_min,y_min,x_max,y_max,image_width,image_height');
    });

    test('COCO: attributes.tags', () async {
      final a = await LabelExporter(
        project: _boxProject(),
        labels: labels,
        readData: (_) async => null,
      ).build(const ExportOptions(formats: {ExportFormat.coco}));
      final text = a.fileName.endsWith('.zip')
          ? utf8.decode(ZipDecoder().decodeBytes(a.bytes).files.firstWhere((f) => f.name.endsWith('.json')).content)
          : utf8.decode(a.bytes);
      final ann = ((jsonDecode(text) as Map)['annotations'] as List).single as Map;
      expect(ann['attributes'], {
        'tags': ['occluded', 'truncated'],
      });
    });

    test('코덱: 태그 받기, 모르는 태그는 오류', () {
      final codec = LabelCodec(_boxProject());
      final m = codec.build('d0', {
        'boxes': [
          {
            'class': 'car',
            'x': 0.1,
            'y': 0.1,
            'w': 0.2,
            'h': 0.2,
            'tags': ['truncated'],
          },
        ],
      });
      expect((m as BoundingBoxLabelModel).boxes.single.tags, ['truncated']);
      expect(
        () => codec.build('d0', {
          'boxes': [
            {
              'class': 'car',
              'x': 0.1,
              'y': 0.1,
              'w': 0.2,
              'h': 0.2,
              'tags': ['other'],
            },
          ],
        }),
        throwsA(isA<AgentToolError>()),
      );
    });
  });

  testWidgets('화면: 구간을 고르면 태그 칩이 켜지고, 누르면 붙음', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(InMemoryStorageHelper()),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);
    final project = Project(
      id: 'p',
      name: 'P',
      mode: LabelingMode.timeSeriesSpan,
      classes: const ['a', 'b'],
      tags: const ['uncertain'],
      dataInfos: [DataInfo(id: 'd0', fileName: 'a.csv', base64Content: 'data:text/csv;base64,${base64Encode(utf8.encode('1\n2\n3\n4\n5\n6\n7\n8'))}')],
    );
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
    await tester.pumpAndSettle();
    final vm = container.read(labelingViewModelProvider(project)).requireValue as TimeSpanLabelingViewModel;
    final chip = find.byKey(const ValueKey('mark-tag-uncertain'));
    expect(chip, findsOneWidget);
    expect(tester.widget<FilterChip>(chip).onSelected, isNull, reason: '고른 구간이 없으면 꺼짐');

    await vm.addSpan(1, 3);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(vm.spans.single.tags, ['uncertain']);
    expect(tester.widget<FilterChip>(chip).selected, isTrue);
  });
}

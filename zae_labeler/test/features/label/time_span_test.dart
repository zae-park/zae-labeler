// test/features/label/time_span_test.dart
//
// 시계열 구간 모드: 모델, VM 편집, 코덱(에이전트), 내보내기, 예측 가져오기, 화면에서 끌어 구간 만들기.
import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/label/label_taxonomy.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/core/codec/label_codec.dart';
import 'package:zae_labeler/src/features/autolabel/data/claude_labeler.dart';
import 'package:zae_labeler/src/features/label/application/export/label_exporter.dart';
import 'package:zae_labeler/src/features/label/application/labeling_providers.dart';
import 'package:zae_labeler/src/infra/repositories/label_repository.dart';
import 'package:zae_labeler/src/features/label/presentation/pages/labeling_page.dart';
import 'package:zae_labeler/src/features/label/presentation/pages/sub_pages/time_span_labeling_page.dart';
import 'package:zae_labeler/src/features/label/application/label_use_cases.dart';
import 'package:zae_labeler/src/features/label/application/view_models/labeling_data_manager.dart';
import 'package:zae_labeler/src/features/label/application/view_models/time_span_labeling_view_model.dart';
import 'package:zae_labeler/src/infra/repositories/project_repository.dart';
import 'package:zae_labeler/src/features/review/domain/prediction_import.dart';
import 'package:zae_labeler/src/features/review/domain/project_stats.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

final _t = DateTime(2026, 1, 1);
final _csv = [for (var i = 0; i < 100; i++) '${i % 10}'].join('\n');

Project _project({String csv = ''}) => Project(
  id: 'p',
  name: 'P',
  mode: LabelingMode.timeSeriesSpan,
  classes: const ['normal', 'anomaly'],
  dataInfos: [
    DataInfo(id: 'd0', fileName: 'a.csv', base64Content: 'data:text/csv;base64,${base64Encode(utf8.encode(csv.isEmpty ? _csv : csv))}'),
    DataInfo(id: 'd1', fileName: 'b.csv', base64Content: 'data:text/csv;base64,${base64Encode(utf8.encode('1\n2\n3'))}'),
  ],
);

void main() {
  group('모델', () {
    test('저장·복원, "label" 키도 읽고, 잘못된 구간은 버림', () {
      final m = TimeSpanLabelModel(
        dataId: 'd0',
        labeledAt: _t,
        label: const [TimeSpan(start: 3, end: 8, classLabel: 'anomaly')],
      );
      expect(m.toPayloadJson(), {
        'spans': [
          {'start': 3, 'end': 8, 'class': 'anomaly'},
        ],
      });
      final back = TimeSpanLabelModel.fromPayloadJson(
        dataId: 'd0',
        labeledAt: _t,
        payload: {
          'spans': [
            {'start': 20, 'end': 30, 'label': 'normal'},
            {'start': 3, 'end': 8, 'class': 'anomaly'},
            {'start': 5, 'end': 5, 'class': 'x'},
            'junk',
          ],
        },
      );
      expect(back.spans, const [TimeSpan(start: 3, end: 8, classLabel: 'anomaly'), TimeSpan(start: 20, end: 30, classLabel: 'normal')]);
      expect(back.isLabeled, isTrue);
      expect(
        LabelModelConverter.fromJson(LabelingMode.timeSeriesSpan, {
          'data_id': 'd0',
          'labeled_at': _t.toIso8601String(),
          'label_data': m.toPayloadJson(),
        }).toPayloadJson(),
        m.toPayloadJson(),
      );
      expect(LabelModelFactory.createNew(LabelingMode.timeSeriesSpan, dataId: 'd0'), isA<TimeSpanLabelModel>());
    });

    test('putTimeSpan: 정렬, 겹치면 새 구간이 이김', () {
      var s = putTimeSpan(const [], const TimeSpan(start: 10, end: 20, classLabel: 'a'));
      s = putTimeSpan(s, const TimeSpan(start: 0, end: 5, classLabel: 'b'));
      expect(s.map((e) => e.start), [0, 10]);
      s = putTimeSpan(s, const TimeSpan(start: 15, end: 25, classLabel: 'c'));
      expect(s, const [TimeSpan(start: 0, end: 5, classLabel: 'b'), TimeSpan(start: 15, end: 25, classLabel: 'c')]);
    });

    test('텍소노미·통계', () {
      expect(LabelingMode.timeSeriesSpan.taxonomy.toJson(), {'target': 'span', 'shape': 'timeRange', 'classes': 'multi_class'});
      final m = TimeSpanLabelModel(
        dataId: 'd0',
        labeledAt: _t,
        label: const [
          TimeSpan(start: 0, end: 2, classLabel: 'a'),
          TimeSpan(start: 4, end: 6, classLabel: 'a'),
        ],
      );
      expect(classCountsOf(m), {'a': 2});
      expect(autoLabelSupportsMode(LabelingMode.timeSeriesSpan), isFalse);
      expect(agentSupportsMode(LabelingMode.timeSeriesSpan), isTrue);
    });
  });

  group('VM', () {
    late InMemoryStorageHelper storage;
    late TimeSpanLabelingViewModel vm;

    setUp(() async {
      storage = InMemoryStorageHelper();
      final p = _project();
      vm = TimeSpanLabelingViewModel(
        project: p,
        storageHelper: storage,
        labelUseCases: LabelUseCases.from(LabelRepository(storageHelper: storage), ProjectRepository(storageHelper: storage)),
        dataManager: LabelingDataManager(
          project: p,
          storageHelper: storage,
          initialDataList: [
            UnifiedData.fromSeries(info: p.dataInfos[0], values: [for (var i = 0; i < 100; i++) (i % 10).toDouble()]),
            UnifiedData.fromText(info: p.dataInfos[1], text: 'not a series'),
          ],
        ),
      );
      addTearDown(vm.dispose);
      await vm.initialize();
    });

    test('끌기(역방향도) → 구간, 겹치면 교체, 저장됨', () async {
      expect(vm.hasSeries, isTrue);
      expect(vm.selectedClass, 'normal');
      await vm.addSpan(30, 10);
      expect(vm.spans, const [TimeSpan(start: 10, end: 31, classLabel: 'normal')]);
      expect(vm.selectedSpan, 0);

      vm.selectSpan(null);
      await vm.pickClass('anomaly');
      await vm.addSpan(25, 200); // 끝은 길이 안으로
      expect(vm.spans, const [TimeSpan(start: 25, end: 100, classLabel: 'anomaly')]);

      final saved = await LabelRepository(storageHelper: storage).loadLabel(projectId: 'p', dataId: 'd0', dataPath: '', mode: LabelingMode.timeSeriesSpan);
      expect((saved as TimeSpanLabelModel).spans, vm.spans);
    });

    test('고른 구간의 클래스 바꾸기·지우기·실행 취소/다시 실행', () async {
      await vm.addSpan(0, 9);
      await vm.addSpan(20, 29);
      vm.selectSpan(vm.spanAt(5));
      expect(vm.selectedSpan, 0);
      await vm.pickClass('anomaly');
      expect(vm.spans.first.classLabel, 'anomaly');
      expect(await vm.deleteSelectedSpan(), isTrue);
      expect(vm.spans.single.start, 20);
      await vm.undo();
      expect(vm.spans.length, 2);
      await vm.redo();
      expect(vm.spans.length, 1);
      await vm.clearSpans();
      expect(vm.spans, isEmpty);
    });

    test('시계열이 아닌 항목', () async {
      await vm.moveNext();
      expect(vm.hasSeries, isFalse);
      expect(await vm.addSpan(0, 1), isFalse);
    });
  });

  group('코덱', () {
    final codec = LabelCodec(_project());
    test('start/end 샘플 번호, 오류', () {
      final m = codec.build('d0', {
        'spans': [
          {'class': 'anomaly', 'start': 5, 'end': 9},
        ],
      });
      expect((m as TimeSpanLabelModel).spans.single, const TimeSpan(start: 5, end: 9, classLabel: 'anomaly'));
      expect(
        () => codec.build('d0', {
          'spans': [
            {'class': 'anomaly', 'start': 9, 'end': 5},
          ],
        }),
        throwsA(isA<AgentToolError>()),
      );
      expect(
        () => codec.build('d0', {
          'spans': [
            {'class': 'other', 'start': 1, 'end': 5},
          ],
        }),
        throwsA(isA<AgentToolError>()),
      );
    });
  });

  group('내보내기', () {
    Future<Map<String, String>> files(LabelExporter e, ExportFormat f) async {
      final a = await e.build(ExportOptions(formats: {f}));
      if (!a.fileName.endsWith('.zip')) return {a.fileName: utf8.decode(a.bytes)};
      return {for (final x in ZipDecoder().decodeBytes(a.bytes).files) x.name: utf8.decode(x.content)};
    }

    LabelExporter exporter() => LabelExporter(
      project: _project(),
      labels: {
        'd0': TimeSpanLabelModel(
          dataId: 'd0',
          labeledAt: _t,
          label: const [
            TimeSpan(start: 0, end: 5, classLabel: 'normal'),
            TimeSpan(start: 40, end: 60, classLabel: 'anomaly'),
          ],
        ),
      },
      readData: (d) async => null,
    );

    test('형식 목록: JSONL 기본, COCO 없음', () {
      expect(defaultExportFormat(LabelingMode.timeSeriesSpan), ExportFormat.jsonl);
      expect(exportFormatsFor(LabelingMode.timeSeriesSpan), containsAll([ExportFormat.jsonl, ExportFormat.csv, ExportFormat.appJson]));
      expect(exportFormatsFor(LabelingMode.timeSeriesSpan), isNot(contains(ExportFormat.coco)));
    });

    test('JSONL / CSV / 앱 JSON(task 포함)', () async {
      final jsonl = (await files(exporter(), ExportFormat.jsonl)).entries.firstWhere((e) => e.key.endsWith('labels.jsonl')).value;
      final row = jsonDecode(const LineSplitter().convert(jsonl).first) as Map<String, dynamic>;
      expect(row['file_name'], 'a.csv');
      expect(row['label'], [
        [0, 5, 'normal'],
        [40, 60, 'anomaly'],
      ]);
      final csv = (await files(exporter(), ExportFormat.csv)).entries.firstWhere((e) => e.key.endsWith('labels.csv')).value;
      final lines = const LineSplitter().convert(csv);
      expect(lines.first, 'file_name,start,end,class');
      expect(lines, containsAll(['a.csv,0,5,normal', 'a.csv,40,60,anomaly']));
      final app = (await files(exporter(), ExportFormat.appJson)).entries.firstWhere((e) => e.key.endsWith('labels.json')).value;
      expect((jsonDecode(app) as Map)['project']['task'], {'target': 'span', 'shape': 'timeRange', 'classes': 'multi_class'});
    });
  });

  group('예측 가져오기', () {
    test('[start, end, label]와 {label, onset, offset}', () {
      final plan = parsePredictions(
        _project(),
        'preds.json',
        jsonEncode([
          {
            'file': 'a.csv',
            'spans': [
              [0, 5, 'anomaly'],
            ],
          },
          {
            'file': 'b.csv',
            'events': [
              {'label': 'normal', 'onset': 0, 'offset': 2},
            ],
          },
        ]),
      );
      expect(plan.invalid, isEmpty);
      expect((plan.labels['d0'] as TimeSpanLabelModel).spans.single, const TimeSpan(start: 0, end: 5, classLabel: 'anomaly'));
      expect((plan.labels['d1'] as TimeSpanLabelModel).spans.single, const TimeSpan(start: 0, end: 2, classLabel: 'normal'));
    });
  });

  group('화면', () {
    testWidgets('그래프를 끌면 구간이 생기고, 누르면 골라지고, Delete로 지움', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = InMemoryStorageHelper();
      final container = ProviderContainer(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);
      final project = _project();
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
      expect(vm.hasSeries, isTrue);
      expect(find.text('No ranges yet'), findsOneWidget);

      final chart = find.byKey(const Key('time-span-chart'));
      final box = tester.getRect(chart);
      await tester.timedDragFrom(Offset(box.left + box.width * 0.2, box.center.dy), Offset(box.width * 0.3, 0), const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(vm.spans.length, 1);
      final s = vm.spans.single;
      expect(s.classLabel, 'normal');
      expect(s.start, inInclusiveRange(18, 22));
      expect(s.end, inInclusiveRange(48, 52));
      expect(find.text('1 range'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('time-class-1')));
      await tester.pumpAndSettle();
      expect(vm.spans.single.classLabel, 'anomaly', reason: '고른 구간의 클래스를 바꿈');

      await tester.tapAt(Offset(box.left + box.width * 0.9, box.center.dy));
      await tester.pumpAndSettle();
      expect(vm.selectedSpan, isNull);
      await tester.tapAt(Offset(box.left + box.width * 0.35, box.center.dy));
      await tester.pumpAndSettle();
      expect(vm.selectedSpan, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      expect(vm.spans, isEmpty);
    });

    Future<(TimeSpanLabelingViewModel, Finder)> pumpPage(WidgetTester tester, {String csv = ''}) async {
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
      final project = _project(csv: csv);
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
      return (container.read(labelingViewModelProvider(project)).requireValue as TimeSpanLabelingViewModel, find.byKey(const Key('time-span-chart')));
    }

    testWidgets('휠로 커서 위치를 고정한 채 확대하고, 확대한 화면에서 끈 구간은 보이는 범위 기준', (tester) async {
      final (vm, chart) = await pumpPage(tester);
      final state = tester.state<TimeSpanChartState>(find.byType(TimeSpanChart));
      expect(state.zoomed, isFalse);
      expect(find.byKey(const Key('time-overview')), findsNothing);

      final box = tester.getRect(chart);
      final focal = Offset(box.left + box.width * 0.5, box.center.dy);
      // 커서 아래 샘플(50)이 그대로 남도록 확대
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      pointer.hover(focal);
      for (var i = 0; i < 3; i++) {
        await tester.sendEventToBinding(pointer.scroll(const Offset(0, -300)));
      }
      await tester.pumpAndSettle();
      expect(state.zoomed, isTrue);
      expect(state.viewLength, lessThan(60));
      final mid = state.viewStart + state.viewLength / 2;
      expect(mid, closeTo(50, 1), reason: '커서 위치 고정');
      expect(find.byKey(const Key('time-overview')), findsOneWidget);

      // 확대한 상태에서 왼쪽 1/4 → 3/4를 끌면 보이는 범위의 그 위치로 구간이 생김
      final box2 = tester.getRect(chart);
      final a = state.viewStart + state.viewLength * 0.25, b = state.viewStart + state.viewLength * 0.75;
      await tester.timedDragFrom(Offset(box2.left + box2.width * 0.25, box2.center.dy), Offset(box2.width * 0.5, 0), const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(vm.spans.single.start, closeTo(a, 2));
      expect(vm.spans.single.end, closeTo(b, 2));

      // 가로 스크롤은 이동(확대 정도는 그대로)
      final len = state.viewLength, start = state.viewStart;
      await tester.sendEventToBinding(pointer.scroll(const Offset(200, 0)));
      await tester.pumpAndSettle();
      expect(state.viewLength, len);
      expect(state.viewStart, greaterThan(start));

      // 전체 띠를 누르면 그 위치로, 전체 보기 단추로 처음 상태
      final ov = tester.getRect(find.byKey(const Key('time-overview')));
      await tester.tapAt(Offset(ov.left + ov.width * 0.3, ov.center.dy));
      await tester.pumpAndSettle();
      expect(state.viewStart + state.viewLength / 2, closeTo(30, 1.5));
      await tester.tap(find.byKey(const Key('time-zoom-fit')));
      await tester.pumpAndSettle();
      expect(state.zoomed, isFalse);
      expect(find.byKey(const Key('time-overview')), findsNothing);
    });

    testWidgets('CSV 형식 알림: 한 열이면 없고, 여러 열·건너뛴 칸이면 어느 열을 그렸는지 알림', (tester) async {
      await pumpPage(tester);
      expect(find.byKey(const Key('series-format-notice')), findsNothing);

      final rows = [for (var i = 0; i < 50; i++) '$i,${i % 7},${i % 3}'];
      rows[10] = '10,oops,1';
      final (vm, _) = await pumpPage(tester, csv: 'time,temp,hum\n${rows.join('\n')}');
      expect(vm.series.length, 49);
      expect(find.byKey(const Key('series-format-notice')), findsOneWidget);
      expect(find.textContaining("Using the 'temp' column of 3"), findsOneWidget);
      expect(find.textContaining('1 empty or non-numeric cells skipped'), findsOneWidget);
    });

    testWidgets('단추로 확대·축소, 최대 확대는 20개 샘플', (tester) async {
      await pumpPage(tester);
      final state = tester.state<TimeSpanChartState>(find.byType(TimeSpanChart));
      for (var i = 0; i < 6; i++) {
        await tester.tap(find.byKey(const Key('time-zoom-in')));
        await tester.pumpAndSettle();
      }
      expect(state.viewLength, TimeSpanChart.minVisibleSamples);
      await tester.tap(find.byKey(const Key('time-zoom-out')));
      await tester.pumpAndSettle();
      expect(state.viewLength, 40);
    });

    testWidgets('두 손가락 터치는 구간을 만들지 않고 확대·이동', (tester) async {
      final (vm, chart) = await pumpPage(tester);
      final state = tester.state<TimeSpanChartState>(find.byType(TimeSpanChart));
      final box = tester.getRect(chart);
      final c = box.center;
      final g1 = await tester.startGesture(c - const Offset(40, 0), kind: PointerDeviceKind.touch, pointer: 11);
      final g2 = await tester.startGesture(c + const Offset(40, 0), kind: PointerDeviceKind.touch, pointer: 12);
      for (var i = 1; i <= 10; i++) {
        await g1.moveTo(c - Offset(40.0 + i * 16, 0));
        await g2.moveTo(c + Offset(40.0 + i * 16, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g1.up();
      await g2.up();
      await tester.pumpAndSettle();
      expect(vm.spans, isEmpty, reason: '오므리기·벌리기로 구간이 생기면 안 됨');
      expect(state.zoomed, isTrue);
      expect(state.viewLength, closeTo(100 * 80 / 400, 3), reason: '손가락 간격 80 → 400px: 5배 확대');
    });
  });
}

// test/features/project/project_editor_page_test.dart
//
// 프로젝트 생성·편집 화면(4단계 개편): 단계 진행, 모드 카드, 클래스 일괄 입력·순서, 데이터 정리, 모드 변경 경고.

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
import 'package:zae_labeler/src/features/project/presentation/pages/configuration_page.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

import 'package:zae_labeler/src/infra/pickers/data_info_picker_interface.dart';
import 'package:zae_labeler/src/features/project/application/project_editor_provider.dart';

final _p1 = _build();
Project _existing() => _p1;

Project _build() => Project(
  id: 'p1',
  name: 'Old',
  mode: LabelingMode.singleClassification,
  classes: const ['a', 'b', 'c'],
  dataInfos: const [
    DataInfo(id: 'd1', fileName: 'x.png', base64Content: 'data:image/png;base64,AA=='),
    DataInfo(id: 'd2', fileName: 'y.csv', base64Content: 'data:text/csv;base64,AA=='),
  ],
);

void main() {
  late InMemoryStorageHelper storage;
  late MemoryLocalFileStore files;

  setUp(() {
    storage = InMemoryStorageHelper();
    files = MemoryLocalFileStore();
    ProjectEditorNotifier.renameDebounce = Duration.zero;
  });
  tearDown(() => ProjectEditorNotifier.renameDebounce = const Duration(milliseconds: 400));

  group('ProjectEditorNotifier', () {
    late ProviderContainer c;
    setUp(() {
      c = ProviderContainer(overrides: [storageHelperProvider.overrideWithValue(storage), localFileStoreProvider.overrideWithValue(files)]);
      addTearDown(c.dispose);
    });

    ProjectEditorNotifier editorFor(Project? p) {
      c.listen(projectEditorProvider(p), (_, __) {});
      return c.read(projectEditorProvider(p).notifier);
    }

    test('addClasses: 쉼표·줄바꿈으로 여러 개, 이미 있는 이름(대소문자 무시)은 건너뜀', () async {
      final e = editorFor(_existing());
      await e.addClasses('d, A ,e\nf,, d');
      expect(c.read(projectEditorProvider(_existing())).project.classes, ['a', 'b', 'c', 'd', 'e', 'f']);
    });

    test('addTags/removeTag: 쉼표로 여러 개, 중복(대소문자 무시) 건너뜀, 저장됨', () async {
      final p = _existing().copyWith(mode: LabelingMode.boundingBox);
      final e = editorFor(p);
      await e.addTags('occluded, Truncated\nOCCLUDED,,');
      expect(c.read(projectEditorProvider(p)).project.tags, ['occluded', 'Truncated']);
      await e.removeTag('occluded');
      expect(c.read(projectEditorProvider(p)).project.tags, ['Truncated']);
      expect((await storage.loadProjectList()).single.tags, ['Truncated']);
    });

    test('reorderClass: 최종 위치(onReorderItem 규칙)로 이동하고 저장', () async {
      final e = editorFor(_existing());
      await e.reorderClass(0, 2); // a를 맨 뒤로
      expect(c.read(projectEditorProvider(_existing())).project.classes, ['b', 'c', 'a']);
      await e.reorderClass(2, 0);
      expect(c.read(projectEditorProvider(_existing())).project.classes, ['a', 'b', 'c']);
      expect(storage.saveProjectCalls, greaterThan(0));
    });

    test('relinkFiles: 같은 이름 파일을 이 기기에 연결(웹은 같은 id로 보관, 데스크톱은 경로 교체)', () async {
      final p = _existing().copyWith(
        dataInfos: const [
          DataInfo(id: 'd1', fileName: 'x.png', filePath: '/home/alice/x.png'),
          DataInfo(id: 'd2', fileName: 'y.csv', filePath: '/home/alice/y.csv'),
          DataInfo(id: 'd3', fileName: 'z.png', filePath: 'https://x.com/z.png'),
        ],
      );
      storage.projects = [p];
      c = ProviderContainer(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(files),
          dataInfoPickerProvider.overrideWithValue(
            _Picker([
              const DataInfo(id: 'n1', fileName: 'X.PNG', base64Content: 'data:image/png;base64,AQID'),
              const DataInfo(id: 'n2', fileName: 'y.csv', filePath: '/home/bob/data/y.csv'),
              const DataInfo(id: 'n3', fileName: 'z.png', base64Content: 'data:image/png;base64,AQID'),
            ]),
          ),
        ],
      );
      addTearDown(c.dispose);
      final e = editorFor(p);
      expect(await e.relinkFiles(), 2, reason: 'URL 데이터(z.png)는 대상이 아님');
      expect(await files.get('d1'), [1, 2, 3]);
      final infos = c.read(projectEditorProvider(p)).project.dataInfos;
      expect(infos.map((d) => d.id), ['d1', 'd2', 'd3']);
      expect(infos[1].filePath, '/home/bob/data/y.csv');
    });

    test('라벨링 종류에 맞지 않는 형식은 넣지 않고, 바꾼 뒤 남은 것은 한 번에 뺄 수 있다', () async {
      final p = _existing().copyWith(mode: LabelingMode.keypoint, dataInfos: const []);
      final e = editorFor(p);
      await e.addDataInfos(const [
        DataInfo(id: 'a', fileName: 'a.png', base64Content: 'data:image/png;base64,AA=='),
        DataInfo(id: 'b', fileName: 'b.md', base64Content: 'data:text/markdown;base64,AA=='),
        DataInfo(id: 'c', fileName: 'c.txt', base64Content: 'data:text/plain;base64,AA=='),
      ]);
      var st = c.read(projectEditorProvider(p));
      expect(st.project.dataInfos.map((d) => d.id), ['a']);
      expect(st.skippedByFormat, 2);

      // 분류 프로젝트(모든 형식)에서 키포인트로 바꾸면 이미지가 아닌 것이 남음
      final q = _existing();
      final e2 = editorFor(q);
      await e2.setLabelingMode(LabelingMode.keypoint);
      st = c.read(projectEditorProvider(q));
      expect(st.incompatibleData.map((d) => d.fileName), ['y.csv']);
      expect(await e2.removeIncompatibleData(), 1);
      expect(c.read(projectEditorProvider(q)).project.dataInfos.map((d) => d.fileName), ['x.png']);
    });

    test('clearDataInfos: 데이터와 기기 파일을 모두 지움', () async {
      await files.put('d1', Uint8List(1));
      await files.put('d2', Uint8List(1));
      final e = editorFor(_existing());
      expect(await e.clearDataInfos(), isTrue);
      expect(c.read(projectEditorProvider(_existing())).project.dataInfos, isEmpty);
      expect(files.data, isEmpty);
    });

    test('savedLabelCount: 기존 프로젝트는 저장된 라벨 수, 새 프로젝트는 0', () async {
      storage.seed('p1', [SingleClassificationLabelModel(dataId: 'd1', label: 'a', labeledAt: DateTime(2025))]);
      expect(await editorFor(_existing()).savedLabelCount(), 1);
      expect(await editorFor(null).savedLabelCount(), 0);
    });

    test('검증 오류 문구에서 앞의 기호를 뗀다', () async {
      final e = editorFor(_existing());
      await e.removeClass(0);
      await e.removeClass(0);
      expect(await e.removeClass(0), isFalse, reason: '클래스가 비면 검증 실패');
      final error = c.read(projectEditorProvider(_existing())).error!;
      expect(error.startsWith('❌'), isFalse);
      expect(error, isNotEmpty);
    });
  });

  group('화면', () {
    Future<ProviderContainer> pump(WidgetTester tester, Project? project) async {
      tester.view.physicalSize = const Size(1200, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(files),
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
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ConfigureProjectPage(project: project))),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return c;
    }

    testWidgets('사용법(?) 버튼이 새 프로젝트 안내를 연다', (tester) async {
      await pump(tester, null);
      await tester.tap(find.byKey(const Key('guide-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('guide-dialog')), findsOneWidget);
      // 첫 장은 한눈에 보는 흐름 그림
      expect(find.text('The project at a glance'), findsWidgets);
      expect(find.byKey(const ValueKey('guide-scene-project-overview')), findsOneWidget);
      await tester.tap(find.byKey(const Key('guide-next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Name and labeling type'), findsOneWidget);
    });

    testWidgets('새 프로젝트: 이름·모드 → 데이터 → 클래스(Enter·붙여넣기) → 만들기', (tester) async {
      await pump(tester, null);
      expect(find.text('Create New Project'), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('project-name')), 'Birds');
      // 1단계: 무엇에 붙이나(기본 = 항목 분류), 2단계: 클래스 방식
      expect(find.text('What do you label?'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('kind-item')));
      await tester.pumpAndSettle();
      expect(find.text('Exactly one class per label.'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('cardinality-multiLabel')));
      await tester.pumpAndSettle();
      expect(find.text('Any number of classes at once.'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('data-drop-zone')), findsOneWidget);

      // 데이터 없이 다음: 한 번 묻고, "데이터 넣기"면 그대로 머묾
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
      expect(find.text('Continue without data?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('config-add-data')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('data-drop-zone')), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('config-skip-data')));
      await tester.pumpAndSettle();
      expect(find.text('Add data first and we\'ll suggest classes from folder and file names.'), findsOneWidget);

      // 클래스는 비어서 시작: 예시만 보이고, 비어 있으면 만들 수 없음
      expect(find.byKey(const Key('no-classes')), findsOneWidget);
      expect(find.text('e.g. ${LabelingMode.multiClassification.defaultClasses.join(', ')}'), findsOneWidget);
      expect(find.byKey(const Key('config-need-class')), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const Key('config-create'))).onPressed, isNull);
      await tester.enterText(find.byKey(const ValueKey('class-input')), 'crow');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('class-input')), 'owl, hawk');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('hawk'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Create project'));
      await tester.pumpAndSettle();
      expect(find.byType(ConfigureProjectPage), findsNothing);
      final saved = storage.projects.single;
      expect(saved.name, 'Birds');
      expect(saved.mode, LabelingMode.multiClassification);
      // 예시 클래스를 미리 채우지 않습니다.
      expect(saved.classes, ['crow', 'owl', 'hawk']);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('기존 프로젝트: 한 화면에 세 영역, 데이터 요약, 라벨이 있으면 모드 변경 전에 경고', (tester) async {
      storage.projects = [_existing()];
      storage.seed('p1', [SingleClassificationLabelModel(dataId: 'd1', label: 'a', labeledAt: DateTime(2025))]);
      await pump(tester, _existing());

      expect(find.text('Edit Project'), findsOneWidget);
      expect(find.text('Images 1'), findsOneWidget);
      expect(find.text('Time series 1'), findsOneWidget);

      // 수정 화면: 지금 모드만 보이고, 눌러야 다른 모드가 펼쳐짐
      expect(find.text('Compare pairs'), findsNothing);
      await tester.tap(find.byKey(const Key('mode-toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Compare pairs'));
      await tester.pumpAndSettle();
      expect(find.text('1 saved labels will be deleted. This can\'t be undone.'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(storage.stored('p1', 'd1'), isNotNull, reason: '취소하면 그대로');

      await tester.tap(find.text('Compare pairs'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Change mode'));
      await tester.pumpAndSettle();
      expect(storage.stored('p1', 'd1'), isNull);
      expect(storage.projects.single.mode, LabelingMode.crossClassification);
      expect(find.text('Classify each item'), findsNothing, reason: '바꾼 뒤에는 다시 접힘');
    });

    testWidgets('클래스 이름 바꾸기: 라벨 속 이름도 같이, 라벨 붙은 클래스 지우기는 확인 후', (tester) async {
      storage.projects = [_existing()];
      storage.seed('p1', [SingleClassificationLabelModel(dataId: 'd1', label: 'a', labeledAt: DateTime(2025))]);
      await pump(tester, _existing());

      await tester.tap(find.byKey(const ValueKey('class-rename-0')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('class-rename-field')), 'b');
      await tester.pump();
      expect(tester.widget<FilledButton>(find.byKey(const ValueKey('class-rename-save'))).onPressed, isNull, reason: '이미 있는 이름은 막음');
      await tester.enterText(find.byKey(const ValueKey('class-rename-field')), 'apple');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('class-rename-save')));
      await tester.pumpAndSettle();
      expect(storage.projects.single.classes, ['apple', 'b', 'c']);
      expect((storage.stored('p1', 'd1') as SingleClassificationLabelModel).label, 'apple');
      expect(find.text('Also renamed it in 1 labels.'), findsOneWidget);

      // 라벨이 붙은 클래스: 묻고, 취소하면 그대로
      await tester.tap(find.byKey(const ValueKey('class-delete-0')));
      await tester.pumpAndSettle();
      expect(find.text('Delete class "apple"?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(storage.projects.single.classes, ['apple', 'b', 'c']);

      // 라벨이 없는 클래스는 바로 지움
      await tester.tap(find.byKey(const ValueKey('class-delete-2')));
      await tester.pumpAndSettle();
      expect(storage.projects.single.classes, ['apple', 'b']);

      await tester.tap(find.byKey(const ValueKey('class-delete-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('class-delete-confirm')));
      await tester.pumpAndSettle();
      expect(storage.projects.single.classes, ['b']);
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('데이터 폴더 이름에서 클래스 후보: 하나씩 추가 · 모두 쓰기', (tester) async {
      final p = _existing().copyWith(
        classes: const ['cat'],
        dataInfos: const [
          DataInfo(id: 'd1', fileName: 'pets/cat/1.png', filePath: 'folder://f/cat/1.png'),
          DataInfo(id: 'd2', fileName: 'pets/dog/2.png', filePath: 'folder://f/dog/2.png'),
          DataInfo(id: 'd3', fileName: 'pets/bird/3.png', filePath: 'folder://f/bird/3.png'),
        ],
      );
      storage.projects = [p];
      await pump(tester, p);
      expect(find.text('Classes found in folder names'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('class-suggest-dog')));
      await tester.tap(find.byKey(const ValueKey('class-suggest-dog')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('class-dog')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('class-suggest-all')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('class-bird')), findsOneWidget);
      expect(find.byKey(const ValueKey('class-suggest-all')), findsNothing, reason: '다 넣으면 버튼이 사라짐');
    });

    testWidgets('Ctrl+Enter: 새 프로젝트는 다음 단계로, 수정은 저장', (tester) async {
      Future<void> ctrlEnter() async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
      }

      await pump(tester, null);
      await tester.tap(find.byKey(const ValueKey('project-name'))); // 입력 칸에 있어도 동작
      await ctrlEnter();
      expect(find.byKey(const ValueKey('data-drop-zone')), findsOneWidget, reason: '데이터 단계로');
      await ctrlEnter();
      await tester.tap(find.byKey(const Key('config-skip-data')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('class-input')), findsOneWidget, reason: '클래스 단계로');
    });

    testWidgets('새 프로젝트: 이름을 비워 두면 언어에 맞는 기본 이름, 예시로 채우기', (tester) async {
      await pump(tester, null);
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('config-skip-data')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('use-example-classes')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('no-classes')), findsNothing);
      await tester.tap(find.byKey(const Key('config-create')));
      await tester.pumpAndSettle();
      final saved = storage.projects.single;
      expect(saved.name, 'New project');
      expect(saved.classes, LabelingMode.singleClassification.defaultClasses);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('수정 화면 Ctrl+Enter: 저장하고 닫힘', (tester) async {
      storage.projects = [_existing()];
      await pump(tester, _existing());
      await tester.enterText(find.byKey(const ValueKey('project-name')), 'Renamed');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.byType(ConfigureProjectPage), findsNothing);
      expect(storage.projects.single.name, 'Renamed');
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('클래스가 많으면 앞의 8개만 보이고 모두 보기로 펼친다', (tester) async {
      final many = _existing().copyWith(classes: [for (var i = 0; i < 14; i++) 'k$i']);
      storage.projects = [many];
      await pump(tester, many);
      expect(find.byKey(const ValueKey('class-k7')), findsOneWidget);
      expect(find.byKey(const ValueKey('class-k8')), findsNothing);
      await tester.ensureVisible(find.byKey(const ValueKey('classes-toggle')));
      await tester.tap(find.byKey(const ValueKey('classes-toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('class-k13')), findsOneWidget);
    });

    testWidgets('기존 프로젝트: 데이터 모두 삭제는 확인 후', (tester) async {
      storage.projects = [_existing()];
      await pump(tester, _existing());
      await tester.tap(find.widgetWithText(TextButton, 'Remove all'));
      await tester.pumpAndSettle();
      expect(find.text('Remove all 2 items from this project?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Remove all'));
      await tester.pumpAndSettle();
      expect(storage.projects.single.dataInfos, isEmpty);
    });
  });
}

class _Picker implements DataInfoPicker {
  _Picker(this.infos);
  final List<DataInfo> infos;

  @override
  Future<List<DataInfo>> pick({List<String>? extensions}) async => infos;
}

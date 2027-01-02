// test/features/project/quick_start_test.dart
//
// 데이터 연결을 쉽게: 폴더 하나로 바로 시작, 이름 자동 채우기, 넣은 뒤 클래스 후보 안내.
import 'dart:typed_data';

import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/project/application/project_editor_provider.dart';
import 'package:zae_labeler/src/features/project/presentation/pages/configuration_page.dart';
import 'package:zae_labeler/src/features/project/presentation/quick_start.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';

import '../../support/fake_folder_access.dart';
import '../../support/in_memory_storage_helper.dart';

final _px = Uint8List.fromList([1, 2, 3]);

void main() {
  late InMemoryStorageHelper storage;
  late MemoryLocalFileStore files;
  late FakeFolderAccess folders;

  setUp(() {
    storage = InMemoryStorageHelper();
    files = MemoryLocalFileStore();
    folders = FakeFolderAccess();
    ProjectEditorNotifier.renameDebounce = Duration.zero;
  });
  tearDown(() => ProjectEditorNotifier.renameDebounce = const Duration(milliseconds: 400));

  group('이름 자동 채우기', () {
    late ProviderContainer c;
    setUp(() {
      c = ProviderContainer(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(files),
          folderAccessProvider.overrideWithValue(folders),
        ],
      );
      addTearDown(c.dispose);
    });

    ProjectEditorNotifier editorFor(Project? p) {
      c.listen(projectEditorProvider(p), (_, __) {});
      return c.read(projectEditorProvider(p).notifier);
    }

    test('새 프로젝트 이름이 비어 있으면 연결한 폴더 이름으로 채운다', () async {
      folders.nextPick = ('pets', {'cat/1.png': _px, 'dog/2.png': _px});
      final e = editorFor(null);
      expect(await e.linkFolder(), 2);
      expect(c.read(projectEditorProvider(null)).project.name, 'pets');
    });

    test('이미 이름을 적었으면 바꾸지 않는다', () async {
      folders.nextPick = ('pets', {'a.png': _px});
      final e = editorFor(null);
      e.setName('My set');
      await e.flushPendingName();
      await e.linkFolder();
      expect(c.read(projectEditorProvider(null)).project.name, 'My set');
    });

    test('기존 프로젝트를 고칠 때는 이름을 건드리지 않는다', () async {
      final p = Project(id: 'p', name: '', mode: LabelingMode.singleClassification, classes: const ['a']);
      storage.projects = [p];
      folders.nextPick = ('pets', {'a.png': _px});
      final e = editorFor(p);
      await e.linkFolder();
      expect(c.read(projectEditorProvider(p)).project.name, '');
    });

    test('데스크톱에서 고른 파일이 한 폴더 안에 있으면 그 폴더 이름으로', () async {
      final e = editorFor(null);
      final added = await e.addPickedFiles([
        DataInfo.create(fileName: 'a.png', filePath: '/home/me/shapes/a.png', mimeType: 'image/png'),
        DataInfo.create(fileName: 'b.png', filePath: '/home/me/shapes/b.png', mimeType: 'image/png'),
      ]);
      expect(added, 2);
      expect(c.read(projectEditorProvider(null)).project.name, 'shapes');
    });
  });

  group('화면', () {
    Future<ProviderContainer> pump(WidgetTester tester, {QuickStartSeed? seed}) async {
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({
        'first_steps': ['tip:project'],
      });
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(files),
          sharedPreferencesProvider.overrideWithValue(prefs),
          folderAccessProvider.overrideWithValue(folders),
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
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ConfigureProjectPage(project: null, seed: seed))),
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

    testWidgets('폴더로 바로 시작: 데이터·이름·하위 폴더 클래스를 채우고 마지막 단계에서 만든다', (tester) async {
      folders.nextPick = ('pets', {'cat/1.png': _px, 'cat/2.png': _px, 'dog/3.png': _px});
      final folder = (await folders.pickFolder())!;
      await pump(tester, seed: FolderSeed(folder));

      expect(find.byKey(const Key('quick-start-summary')), findsOneWidget);
      expect(find.textContaining('Added 3 items and 2 classes'), findsOneWidget);
      expect(find.byKey(const Key('config-create')), findsOneWidget, reason: '마지막(클래스) 단계');

      await tester.tap(find.byKey(const Key('config-create')));
      await tester.pumpAndSettle();
      final saved = storage.projects.single;
      expect(saved.name, 'pets');
      expect(saved.classes, ['cat', 'dog']);
      expect(saved.dataInfos, hasLength(3));
      await tester.pump(const Duration(seconds: 10)); // 알림이 닫히기를 기다림
    });

    testWidgets('바로 시작에 넣을 파일이 없으면 데이터 단계에 남는다', (tester) async {
      folders.nextPick = ('docs', {'a.docx': _px});
      final folder = (await folders.pickFolder())!;
      await pump(tester, seed: FolderSeed(folder));
      expect(find.byKey(const Key('quick-start-summary')), findsNothing);
      expect(find.byKey(const ValueKey('data-drop-zone')), findsOneWidget);
      await tester.pump(const Duration(seconds: 10)); // "0개 추가" 알림이 닫히기를 기다림
    });

    testWidgets('데이터 단계: 넣은 뒤 폴더 이름의 클래스 후보를 알려 주고 바로 넣을 수 있다', (tester) async {
      final c = await pump(tester);
      await tester.tap(find.byKey(const Key('config-next')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('data-drop-zone')), findsOneWidget);
      expect(find.byKey(const ValueKey('data-class-hint')), findsNothing);

      folders.nextPick = ('pets', {'cat/1.png': _px, 'dog/2.png': _px});
      await c.read(projectEditorProvider(null).notifier).linkFolder();
      await tester.pumpAndSettle();
      expect(find.text('Found 2 class ideas in the folder names.'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('data-use-classes')));
      await tester.pumpAndSettle();
      expect(c.read(projectEditorProvider(null)).project.classes, ['cat', 'dog']);
      expect(find.byKey(const ValueKey('data-use-classes')), findsNothing);
      expect(find.textContaining('2 classes from the names are set'), findsOneWidget);
    });
  });
}

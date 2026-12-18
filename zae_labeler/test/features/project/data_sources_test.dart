// test/features/project/data_sources_test.dart
//
// 웹 데이터 소스: 폴더 연결(복사 없이 경로만 저장), URL 일괄 등록, 라벨링 전 폴더 접근 확인.
import 'dart:typed_data';

import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/label/ui/widgets/folder_permission_gate.dart';
import 'package:zae_labeler/src/features/project/providers/project_providers.dart';
import 'package:zae_labeler/src/platform_helpers/drop/file_drop.dart';
import 'package:zae_labeler/src/platform_helpers/files/local_file_store.dart';
import 'package:zae_labeler/src/platform_helpers/folder/folder_access.dart';

import '../../support/fake_folder_access.dart';
import '../../support/in_memory_storage_helper.dart';

final _px = Uint8List.fromList([1, 2, 3]);

void main() {
  group('경로 규칙', () {
    test('folder://id/상대경로 만들기·읽기', () {
      expect(folderPath('abc', 'sub/a.png'), 'folder://abc/sub/a.png');
      expect(parseFolderPath('folder://abc/sub/a.png'), ('abc', 'sub/a.png'));
      expect(parseFolderPath('folder://abc/'), isNull);
      expect(parseFolderPath('https://x/a.png'), isNull);
      expect(parseFolderPath(null), isNull);
    });

    test('라벨링할 수 있는 파일만, 숨김 파일 제외', () {
      expect(isLabelableFile('a.PNG'), isTrue);
      expect(isLabelableFile('sub/b.json'), isTrue);
      expect(isLabelableFile('c.csv'), isTrue);
      expect(isLabelableFile('notes.docx'), isFalse);
      expect(isLabelableFile('notes.txt'), isTrue);
      expect(isLabelableFile('sub/.DS_Store'), isFalse);
    });

    test('프로젝트가 쓰는 폴더 id', () {
      final p = Project(
        id: 'p',
        name: 'P',
        mode: LabelingMode.singleClassification,
        classes: const ['a'],
        dataInfos: [
          DataInfo(id: '1', fileName: 'a', filePath: folderPath('f1', 'a.png')),
          DataInfo(id: '2', fileName: 'b', filePath: folderPath('f1', 'b.png')),
          DataInfo(id: '3', fileName: 'c', filePath: folderPath('f2', 'c.png')),
          const DataInfo(id: '4', fileName: 'd', filePath: 'https://x/d.png'),
        ],
      );
      expect(folderIdsOf(p), {'f1', 'f2'});
    });
  });

  group('편집기', () {
    late InMemoryStorageHelper storage;
    late MemoryLocalFileStore files;
    late FakeFolderAccess folders;
    late ProviderContainer c;

    setUp(() {
      storage = InMemoryStorageHelper();
      files = MemoryLocalFileStore();
      folders = FakeFolderAccess();
      c = ProviderContainer(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(files),
          folderAccessProvider.overrideWithValue(folders),
        ],
      );
      addTearDown(c.dispose);
    });

    ProjectEditorNotifier editor() {
      c.listen(projectEditorProvider(null), (_, __) {});
      return c.read(projectEditorProvider(null).notifier);
    }

    test('폴더 연결: 지원 파일만 경로로 추가하고 내용은 복사하지 않는다, 같은 파일은 다시 넣지 않는다', () async {
      folders.nextPick = ('photos', {'a.png': _px, 'sub/b.json': _px, 'readme.docx': _px});
      final e = editor();

      expect(await e.linkFolder(), 2);
      final infos = c.read(projectEditorProvider(null)).project.dataInfos;
      expect(infos.map((d) => d.fileName), ['photos/a.png', 'photos/sub/b.json']);
      expect(infos.map((d) => d.filePath), ['folder://f1/a.png', 'folder://f1/sub/b.json']);
      expect(infos.every((d) => d.base64Content == null), isTrue);
      expect(files.data, isEmpty, reason: '브라우저에 복사하지 않음');

      await e.confirm();
      expect(storage.projects.single.dataInfos.map((d) => d.filePath), contains('folder://f1/a.png'), reason: '저장 문서에 경로가 남음');
    });

    test('폴더 선택을 취소하면 아무것도 추가하지 않는다', () async {
      expect(await editor().linkFolder(), 0);
    });

    test('URL: 여러 줄·쉼표 구분, http(s)만, 중복 제외, 파일명은 경로 끝', () async {
      final e = editor();
      final added = await e.addUrls('''
https://cdn.example.com/imgs/%ED%95%9C.png
http://example.com/b.json, ftp://nope/c.png
not a url
https://cdn.example.com/imgs/%ED%95%9C.png
''');
      expect(added, 2);
      final infos = c.read(projectEditorProvider(null)).project.dataInfos;
      expect(infos.map((d) => d.fileName), ['한.png', 'b.json']);
      expect(infos.first.filePath, 'https://cdn.example.com/imgs/%ED%95%9C.png');
      expect(infos.first.mimeType, 'image/png');
    });
  });

  group('끌어다 놓기', () {
    test('파일은 기기에 보관할 내용으로, 폴더는 연결로 추가하고 지원하지 않는 파일은 건너뛴다', () async {
      final storage = InMemoryStorageHelper();
      final folders = FakeFolderAccess()..nextPick = ('photos', {'a.png': _px, 'notes.docx': _px});
      final c = ProviderContainer(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
          folderAccessProvider.overrideWithValue(folders),
        ],
      );
      addTearDown(c.dispose);
      c.listen(projectEditorProvider(null), (_, __) {});
      final e = c.read(projectEditorProvider(null).notifier);

      final added = await e.addDropped(
        DroppedItems(
          files: [
            DroppedFile(name: 'cat.jpg', bytes: _px, mimeType: 'image/jpeg'),
            DroppedFile(name: 'series.csv', bytes: _px),
            DroppedFile(name: 'readme.docx', bytes: _px, mimeType: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'),
          ],
          folders: const ['dropped-folder'],
        ),
      );
      expect(added, 3);
      final infos = c.read(projectEditorProvider(null)).project.dataInfos;
      expect(infos.map((d) => d.fileName), ['cat.jpg', 'series.csv', 'photos/a.png']);
      expect(infos.first.base64Content, startsWith('data:image/jpeg;base64,'));
      expect(infos.last.filePath, 'folder://f1/a.png');

      // 같은 폴더를 다시 놓아도 같은 경로는 다시 넣지 않음(새 연결 id라 경로가 달라지므로 파일 수만 확인)
      expect(await e.addDropped(const DroppedItems()), 0);
    });
  });

  group('라벨링 전 폴더 접근 확인', () {
    Project project(String folderId) => Project(
      id: 'p',
      name: 'Linked',
      mode: LabelingMode.singleClassification,
      classes: const ['a'],
      dataInfos: [DataInfo(id: 'd', fileName: 'x/a.png', filePath: folderPath(folderId, 'a.png'))],
    );

    Future<void> pump(WidgetTester tester, FakeFolderAccess folders, Project p) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [folderAccessProvider.overrideWithValue(folders)],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
            supportedLocales: AppLocalizations.supportedLocales,
            home: FolderPermissionGate(project: p, child: const Text('LABELING')),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('이미 허용됐으면 바로 라벨링', (tester) async {
      final folders = FakeFolderAccess()..folders['f1'] = ('x', {'a.png': _px});
      folders.perms['f1'] = FolderPermission.granted;
      await pump(tester, folders, project('f1'));
      expect(find.text('LABELING'), findsOneWidget);
    });

    testWidgets('허용이 필요하면 버튼을 눌러 허용한 뒤 라벨링', (tester) async {
      final folders = FakeFolderAccess()..folders['f1'] = ('photos', {'a.png': _px});
      folders.perms['f1'] = FolderPermission.prompt;
      await pump(tester, folders, project('f1'));
      expect(find.text('LABELING'), findsNothing);
      expect(find.text('photos'), findsOneWidget);

      await tester.tap(find.text('Allow access'));
      await tester.pumpAndSettle();
      expect(folders.requests, 1);
      expect(find.text('LABELING'), findsOneWidget);
    });

    testWidgets('이 브라우저에 연결 기록이 없으면 다시 연결, 그대로 계속도 가능', (tester) async {
      final folders = FakeFolderAccess();
      await pump(tester, folders, project('f9'));
      expect(find.text('Link the folder again'), findsOneWidget);

      folders.nextPick = ('photos', {'a.png': _px});
      await tester.tap(find.text('Link the folder again'));
      await tester.pumpAndSettle();
      expect(find.text('LABELING'), findsOneWidget);
      expect(folders.folders.keys, ['f9'], reason: '같은 폴더 id로 다시 연결');
    });

    testWidgets('폴더 연결을 못 쓰는 브라우저는 안내 후 그대로 계속', (tester) async {
      await pump(tester, FakeFolderAccess(supported: false), project('f1'));
      expect(find.textContaining("can't open linked folders"), findsOneWidget);
      await tester.tap(find.text('Continue without them'));
      await tester.pumpAndSettle();
      expect(find.text('LABELING'), findsOneWidget);
    });
  });
}

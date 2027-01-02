// test/features/project/project_list_page_test.dart
//
// 홈(프로젝트 목록) 개편: 빈 상태, 검색·정렬, 카드 정보, 계정 메뉴.
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter/gestures.dart' show kSecondaryButton;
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
import 'package:zae_labeler/src/features/activity/domain/activity_event.dart';
import 'package:zae_labeler/src/features/activity/application/activity_providers.dart';
import 'package:zae_labeler/src/features/auth/application/auth_provider.dart';
import 'package:zae_labeler/src/features/project/presentation/pages/configuration_page.dart';
import 'package:zae_labeler/src/features/project/presentation/pages/project_list_page.dart';
import 'package:zae_labeler/src/features/project/presentation/widgets/project_tile.dart';
import 'package:zae_labeler/src/features/settings/presentation/settings_page.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import 'package:zae_labeler/src/features/cloud/data/data_drive.dart';
import 'package:zae_labeler/src/features/cloud/presentation/drive_backup_sheet.dart';

import 'package:zae_labeler/src/features/autolabel/application/auto_label_provider.dart';
import 'package:zae_labeler/src/features/autolabel/application/local_models_provider.dart';
import 'package:zae_labeler/src/features/autolabel/data/claude_labeler.dart';
import 'package:zae_labeler/src/features/autolabel/domain/open_models.dart';

import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:zae_labeler/src/infra/pickers/data_info_picker_interface.dart';

import '../autolabel/local_models_test.dart' show FakeLocalModelEngine;
import '../../support/fake_data_drive.dart';
import '../../support/fake_auth.dart';
import '../../support/in_memory_storage_helper.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

Project _p(String id, String name, {int data = 2, List<String> classes = const ['a', 'b']}) => Project(
  id: id,
  name: name,
  mode: LabelingMode.singleClassification,
  classes: classes,
  dataInfos: [for (var i = 0; i < data; i++) DataInfo(id: '$id-d$i', fileName: 'f$i.png')],
);

void main() {
  late InMemoryStorageHelper storage;
  late FakeAuth auth;

  Future<void> pump(
    WidgetTester tester, {
    List<Project> projects = const [],
    FakeAuth? fakeAuth,
    Size size = const Size(1400, 900),
    bool drive = false,
    void Function(InMemoryStorageHelper)? seed,
    List overrides = const [],
    List<String> firstSteps = const ['dismissed', 'tip:project', 'tip:review'],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'first_steps': firstSteps});
    final prefs = await SharedPreferences.getInstance();
    storage = InMemoryStorageHelper()..projects = [...projects];
    seed?.call(storage);
    auth = fakeAuth ?? FakeAuth();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
          sharedPreferencesProvider.overrideWithValue(prefs),
          authProvider.overrideWith(() => auth),
          dataDriveProvider.overrideWithValue(FakeDataDrive(FakeDriveCloud(), 'me@example.com', available: drive)),
          ...overrides.cast(),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ProjectListPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('빈 상태: 새 프로젝트와 가져오기 버튼을 보여주고, 새 프로젝트는 편집 화면을 연다', (tester) async {
    await pump(tester);
    expect(find.text('No projects yet'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Import Project'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'New project'));
    await tester.pumpAndSettle();
    expect(find.byType(ConfigureProjectPage), findsOneWidget);
  });

  testWidgets('첫 걸음: 프로젝트가 있으면 목록 위 카드에 다음 단계(라벨)만 해 보기 버튼, 닫으면 사라지고 기억한다', (tester) async {
    await pump(tester, projects: [_p('p1', 'Cats')], firstSteps: const []);
    expect(find.byKey(const Key('first-steps')), findsOneWidget);
    expect(find.text('Getting started'), findsOneWidget);
    // 만들기는 이미 함, 다음은 라벨
    expect(find.byKey(const Key('first-step-go-1')), findsOneWidget);
    expect(find.byKey(const Key('first-step-go-0')), findsNothing);
    expect(find.byKey(const Key('first-step-go-2')), findsNothing);

    await tester.tap(find.byKey(const Key('first-steps-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('first-steps')), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('first_steps'), contains('dismissed'));
  });

  testWidgets('첫 걸음: 검수·내보내기를 해 봤으면 표시되고, 도움말은 닫은 카드를 다시 보이게 할 수 있다', (tester) async {
    await pump(tester, projects: [_p('p1', 'Cats')], firstSteps: const ['dismissed', 'review', 'export']);
    expect(find.byKey(const Key('first-steps')), findsNothing);

    await tester.tap(find.byKey(const Key('rail-guide')));
    await tester.pumpAndSettle();
    expect(find.text('Getting started'), findsOneWidget);
    // 라벨만 남음
    expect(find.byKey(const Key('first-step-go-1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('first-steps-reopen')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('first-steps-reopen')), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Close'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('first-steps')), findsOneWidget);
  });

  testWidgets('새 프로젝트 화면: 처음 한 번 안내 띠, 닫으면 다시 안 보임', (tester) async {
    await pump(tester, firstSteps: const []);
    await tester.tap(find.widgetWithText(OutlinedButton, 'New project'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('project-first-tip')), findsOneWidget);
    await tester.tap(find.byKey(const Key('guide-banner-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('project-first-tip')), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('first_steps'), contains('tip:project'));
  });

  testWidgets('빈 상태: 예제로 체험하기는 도형 9장짜리 분류 프로젝트를 만든다', (tester) async {
    await pump(tester);
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('project-try-sample')));
      // 그림 그리기(toImage)는 실제 비동기라 runAsync 안에서 기다립니다.
      for (var i = 0; i < 50 && storage.projects.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pumpAndSettle();
    final saved = storage.projects.single;
    expect(saved.name, 'Sample: shapes');
    expect(saved.classes, ['circle', 'square', 'triangle']);
    expect(saved.dataInfos, hasLength(9));
    expect(find.byType(ProjectTile), findsOneWidget);
  });

  testWidgets('카드: 데이터가 없으면 라벨링 대신 데이터 추가로 안내한다', (tester) async {
    await pump(tester, projects: [_p('p0', '', data: 0)]);
    expect(
      find.descendant(of: find.byType(ProjectTile), matching: find.text('New project')),
      findsOneWidget,
      reason: '이름이 비면 기본 이름',
    );
    expect(find.byKey(const Key('project-no-data')), findsOneWidget);
    expect(find.text('Labeling'), findsNothing);
    await tester.tap(find.byKey(const Key('project-add-data')));
    await tester.pumpAndSettle();
    expect(find.byType(ConfigureProjectPage), findsOneWidget);
  });

  testWidgets('카드: 모드·데이터 수·클래스 미리보기·진행률', (tester) async {
    storage = InMemoryStorageHelper();
    await pump(
      tester,
      projects: [
        _p('p1', 'Cats', data: 3, classes: const ['c1', 'c2', 'c3', 'c4', 'c5', 'c6']),
      ],
    );
    expect(find.text('Classify each item (pick one)'), findsOneWidget);
    expect(find.text('3 items, 6 classes'), findsOneWidget);
    expect(find.text('c4'), findsOneWidget);
    expect(find.text('c5'), findsNothing);
    expect(find.text('+2'), findsOneWidget);
    expect(find.text('Labeled 0 / 3'), findsOneWidget);
  });

  testWidgets('검색과 이름순 정렬', (tester) async {
    await pump(tester, projects: [_p('p1', 'Zebra'), _p('p2', 'apple'), _p('p3', 'Mango')]);
    List<String> names() => tester.widgetList<ProjectTile>(find.byType(ProjectTile)).map((t) => t.project.name).toList();
    expect(names(), ['Zebra', 'apple', 'Mango']);

    await tester.tap(find.byTooltip('Sort'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Name').last);
    await tester.pumpAndSettle();
    expect(names(), ['apple', 'Mango', 'Zebra']);

    await tester.enterText(find.byKey(const ValueKey('project-search')), 'an');
    await tester.pumpAndSettle();
    expect(names(), ['Mango']);

    await tester.enterText(find.byKey(const ValueKey('project-search')), 'xyz');
    await tester.pumpAndSettle();
    expect(find.text('No projects match "xyz".'), findsOneWidget);
  });

  testWidgets('검색: 파일 이름·클래스 이름·작업자 이름으로도 찾고, 맞은 곳을 카드에 알려 준다', (tester) async {
    await pump(
      tester,
      projects: [
        _p('p1', 'Animals', classes: const ['cat', 'dog']),
        Project(
          id: 'p2',
          name: 'Street',
          mode: LabelingMode.boundingBox,
          classes: const ['car', 'person'],
          dataInfos: const [
            DataInfo(id: 'x1', fileName: 'scene_cat_01.jpg'),
            DataInfo(id: 'x2', fileName: 'road.jpg'),
          ],
        ),
        _p('p3', 'Docs', classes: const ['PER', 'ORG']),
      ],
    );
    List<String> names() => tester.widgetList<ProjectTile>(find.byType(ProjectTile)).map((t) => t.project.name).toList();
    final container = ProviderScope.containerOf(tester.element(find.byType(ProjectListPage)));
    await container
        .read(activityLogProvider)
        .record(
          'p3',
          ActivityEvent.create(
            actor: const ActivityActor(id: 'u1', name: 'Alice Kim'),
            type: ActivityType.labeled,
            itemId: 'p3-d0',
          ),
        );

    // 클래스 'cat'(Animals) + 파일 이름 scene_cat_01.jpg(Street)
    await tester.enterText(find.byKey(const ValueKey('project-search')), 'cat');
    await tester.pumpAndSettle();
    expect(names(), ['Animals', 'Street']);
    expect(find.text('Class: cat'), findsOneWidget);
    expect(find.text('File: scene_cat_01.jpg'), findsOneWidget);

    // 작업자 이름
    await tester.enterText(find.byKey(const ValueKey('project-search')), 'alice');
    await tester.pumpAndSettle();
    expect(names(), ['Docs']);
    expect(find.text('Worked on by Alice Kim'), findsOneWidget);

    // 이름이 맞으면 따로 알리지 않음
    await tester.enterText(find.byKey(const ValueKey('project-search')), 'stre');
    await tester.pumpAndSettle();
    expect(names(), ['Street']);
    expect(find.byKey(const Key('project-match-hint')), findsNothing);
  });

  testWidgets('휴대폰 폭: 제목이 보이고 가져오기 등은 더보기 메뉴로(정렬은 머리말에만), 빈 화면에는 떠 있는 버튼 없음', (tester) async {
    await pump(tester, size: const Size(390, 844));
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Projects')), findsOneWidget);
    expect(find.byIcon(LucideIcons.refreshCw), findsNothing);

    await pump(tester, projects: [_p('p1', 'B'), _p('p2', 'A')], size: const Size(390, 844));
    expect(find.byType(FloatingActionButton), findsOneWidget);
    await tester.tap(find.byKey(const Key('project-list-more')));
    await tester.pumpAndSettle();
    expect(find.text('Import Project'), findsOneWidget);
    expect(find.text('Name'), findsNothing, reason: '정렬은 검색 옆 버튼과 중복이라 메뉴에서 뺌');
    await tester.tapAt(const Offset(5, 800));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Sort'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Name').last);
    await tester.pumpAndSettle();
    final a = tester.getTopLeft(find.widgetWithText(ProjectTile, 'A'));
    final b = tester.getTopLeft(find.widgetWithText(ProjectTile, 'B'));
    expect(a.dy, lessThan(b.dy), reason: '머리말 정렬 버튼의 이름순');
  });

  testWidgets('카드 더 보기: 휴대폰은 아래 시트(묶음·설명), 길게 눌러도 열림', (tester) async {
    await pump(tester, projects: [_p('p1', 'A')], size: const Size(390, 844));
    await tester.tap(find.byKey(const Key('project-more')));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    for (final a in ['edit', 'collab', 'activity', 'askAi', 'files', 'delete']) {
      expect(find.byKey(ValueKey('project-action-$a')), findsOneWidget, reason: a);
    }
    expect(find.byKey(const ValueKey('project-action-export')), findsNothing, reason: '파일 묶음은 접혀 있음');
    expect(find.text('Share'), findsNothing, reason: '동작하지 않던 공유 항목은 뺌');
    await tester.tap(find.byKey(const ValueKey('project-action-files')));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget, reason: '묶음은 그 자리에서 펼침');
    expect(find.byKey(const ValueKey('project-action-export')), findsOneWidget);
    expect(find.byKey(const ValueKey('project-action-download')), findsOneWidget);
    expect(find.byKey(const ValueKey('project-action-drive')), findsNothing, reason: 'Drive는 웹에서만');
    expect(find.text('COCO, YOLO and other training formats'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('project-action-edit')));
    await tester.pumpAndSettle();
    expect(find.byType(ConfigureProjectPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.longPress(find.widgetWithText(ProjectTile, 'A'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('웹(Drive 설정됨)에서는 카드 메뉴에 Google Drive 보관이 있고 보관 시트를 연다', (tester) async {
    await pump(tester, projects: [_p('p1', 'A')], size: const Size(390, 844), drive: true);
    await tester.tap(find.byKey(const Key('project-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('project-action-files')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('project-action-drive')));
    await tester.pumpAndSettle();
    expect(find.byType(DriveBackupSheet), findsOneWidget);
    expect(find.byKey(const Key('drive-backup-connect')), findsOneWidget);
  });

  testWidgets('카드 메뉴에서 AI에게 묻기를 연다(키가 없으면 키 입력부터)', (tester) async {
    await pump(tester, projects: [_p('p1', 'A')], size: const Size(390, 844));
    await tester.tap(find.byKey(const Key('project-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('project-action-askAi')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ask-ai-key')), findsOneWidget);
  });

  testWidgets('가장 좁은 휴대폰(320px): 목록·수정·검수 화면이 넘치지 않는다', (tester) async {
    await pump(tester, projects: [_p('p1', 'A long project name for a small phone', data: 3)], size: const Size(320, 640));
    await tester.tap(find.byKey(const Key('project-review')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('review-more')), findsOneWidget, reason: '좁은 화면 검수 앱바는 이름 있는 메뉴로');
    await tester.tap(find.byKey(const Key('review-more')));
    await tester.pumpAndSettle();
    expect(find.text('Activity'), findsWidgets);
    await tester.tapAt(const Offset(5, 600));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('project-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('project-action-edit')));
    await tester.pumpAndSettle();
    expect(find.byType(ConfigureProjectPage), findsOneWidget);
  });

  testWidgets('카드 더 보기: 넓은 화면은 메뉴, 오른쪽 클릭으로도 열림 / 검수 버튼은 카드에 바로', (tester) async {
    await pump(tester, projects: [_p('p1', 'A')]);
    expect(find.byKey(const Key('project-review')), findsOneWidget);

    await tester.tap(find.byKey(const Key('project-more')));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Export labels'), findsNothing, reason: '파일 항목은 > 묶음 안');
    await tester.tap(find.text('Export & backup'));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsNothing, reason: '하위 메뉴로 바뀜');
    expect(find.text('Export labels'), findsOneWidget);
    expect(find.text('Download project file'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('project-more')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsNothing);

    await tester.tap(find.widgetWithText(ProjectTile, 'A'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
  });

  testWidgets('좁은 화면은 한 줄에 하나씩', (tester) async {
    await pump(tester, projects: [_p('p1', 'A'), _p('p2', 'B')], size: const Size(500, 900));
    final a = tester.getTopLeft(find.widgetWithText(ProjectTile, 'A'));
    final b = tester.getTopLeft(find.widgetWithText(ProjectTile, 'B'));
    expect(a.dx, b.dx);
    expect(b.dy, greaterThan(a.dy));
  });

  testWidgets('로그아웃 상태: 앱바의 로그인 버튼 → 로그인 대화상자로 로그인', (tester) async {
    await pump(tester, projects: [_p('p1', 'A')]);
    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Not signed in'), findsOneWidget);
    expect(find.byKey(const Key('account-settings')), findsOneWidget, reason: '로그인 전에도 설정은 계정 메뉴에');
    await tester.tapAt(const Offset(5, 500)); // 메뉴 닫기
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('appbar-sign-in')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(auth.googleCalls, 1);

    expect(find.byKey(const Key('appbar-sign-in')), findsNothing, reason: '로그인 후에는 버튼이 사라짐');
    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Zae Park'), findsOneWidget);
    expect(find.text('zae@example.com'), findsOneWidget);
  });

  testWidgets('계정 메뉴: 로그아웃은 확인 후 실행, 설정 화면 열기', (tester) async {
    await pump(tester, projects: [_p('p1', 'A')], fakeAuth: FakeAuth(FakeUser()));
    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('account-my-page')), findsOneWidget, reason: '마이페이지·설정·로그아웃은 계정 메뉴에');
    expect(find.byKey(const Key('account-feedback')), findsNothing, reason: '넓은 화면: 의견은 사이드 메뉴에');
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(auth.signOutCalls, 1);

    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-settings')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('사이드 메뉴: 넓은 화면에만, 가이드·의견을 연다 / 좁은 화면은 계정 메뉴에', (tester) async {
    await pump(tester, projects: [_p('p1', 'A')]);
    expect(find.byType(NavigationRail), findsOneWidget);
    for (final k in ['rail-projects', 'rail-guide', 'rail-feedback']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    expect(find.byKey(const Key('rail-admin')), findsNothing, reason: '운영자만');
    expect(find.byKey(const Key('rail-my-page')), findsNothing, reason: '마이페이지는 계정 메뉴에');
    await tester.tap(find.byKey(const Key('rail-guide')));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget, reason: '시작 안내');
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rail-feedback')));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget, reason: '의견 보내기');
  });

  testWidgets('좁은 화면(900px)에는 사이드 메뉴가 없고 계정 메뉴에 설정이 있다', (tester) async {
    await pump(tester, projects: [_p('p1', 'A')], fakeAuth: FakeAuth(FakeUser()), size: const Size(900, 900));
    expect(find.byType(NavigationRail), findsNothing);
    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.byKey(const Key('account-my-page')), findsOneWidget);
  });

  testWidgets('카드: 라벨이 없으면 "Not started", 계정 사진이 있으면 아바타에 사진', (tester) async {
    await pump(
      tester,
      projects: [_p('p1', 'A')],
      fakeAuth: FakeAuth(FakeUser(photoURL: 'https://example.com/me.png')),
    );
    expect(find.byKey(const Key('project-not-started')), findsOneWidget);
    final avatar = tester.widget<CircleAvatar>(find.descendant(of: find.byTooltip('Account'), matching: find.byType(CircleAvatar)).first);
    expect(avatar.foregroundImage, isA<NetworkImage>());
  });

  testWidgets('헤더 정리: 넓은 화면은 가져오기·참여가 새 프로젝트 ▾ 메뉴에, 에이전트는 사이드 메뉴에', (tester) async {
    await pump(tester, projects: [_p('p1', 'A')]);
    expect(find.byKey(const Key('project-refresh')), findsNothing, reason: '새로고침은 동기화 버튼과 겹쳐 뺌');
    expect(find.byKey(const Key('project-list-more')), findsNothing);
    expect(find.text('Import Project'), findsNothing);
    await tester.tap(find.byKey(const Key('project-new-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('project-new-create')), findsOneWidget);
    expect(find.byKey(const Key('project-import')), findsOneWidget);
    expect(find.byKey(const Key('project-join')), findsOneWidget);
    await tester.tap(find.byKey(const Key('project-new-create')));
    await tester.pumpAndSettle();
    expect(find.byType(ConfigureProjectPage), findsOneWidget);
  });

  testWidgets('프로젝트가 하나면 이어서 하기 띠 없이 카드만, 하던 중이면 카드 버튼이 "Continue", 검수 버튼은 이름과 함께', (tester) async {
    await pump(
      tester,
      projects: [_p('p1', 'Started')],
      seed: (s) => s.seed('p1', [SingleClassificationLabelModel(dataId: 'p1-d0', label: 'a', labeledAt: DateTime(2026))]),
    );
    expect(find.byKey(const Key('todo-continue-p1')), findsNothing, reason: '카드와 같은 내용이라 띄우지 않음');
    expect(find.widgetWithText(FilledButton, 'Continue'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('project-review')), matching: find.text('Review')), findsOneWidget);
    expect(find.byKey(const ValueKey('project-new-card')), findsNothing, reason: '새 프로젝트는 머리말 버튼으로만');
  });

  testWidgets('프로젝트 위 작업 요약: 시작한 프로젝트만 이어서 하기, 검색하면 숨김, 최근 활동 화면', (tester) async {
    await pump(
      tester,
      projects: [_p('p1', 'Started'), _p('p2', 'Fresh')],
      seed: (s) => s.seed('p1', [SingleClassificationLabelModel(dataId: 'p1-d0', label: 'a', labeledAt: DateTime(2026))]),
    );
    expect(find.byKey(const Key('project-dashboard')), findsOneWidget);
    expect(find.byKey(const Key('todo-continue-p1')), findsOneWidget, reason: '시작했지만 끝나지 않은 프로젝트');
    expect(find.byKey(const Key('todo-continue-p2')), findsNothing, reason: '시작 전은 이어서 하기에 없음');
    expect(find.byType(ProjectTile), findsNWidgets(2), reason: '목록은 그대로 아래에');
    expect(find.byKey(const Key('rail-todo')), findsNothing, reason: '할 일·활동 탭은 프로젝트 탭에 합침');
    expect(find.text('Done today'), findsNothing, reason: '요약 숫자 카드는 목록 머리말 한 줄로 합침');
    expect(find.text('done today'), findsNothing, reason: '오늘 한 것이 없으면 0을 보여 주지 않음');
    expect(find.text('to check'), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'Fresh');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('project-dashboard')), findsNothing, reason: '검색 중에는 요약 숨김');
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('dashboard-activity')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity-feed-empty')), findsOneWidget);
  });

  testWidgets('이어서 하기는 하나만, 나머지 진행 중 수를 함께', (tester) async {
    await pump(
      tester,
      projects: [_p('p1', 'Near done', data: 4), _p('p2', 'Half', data: 4)],
      seed: (s) => s
        ..seed('p1', [for (var i = 0; i < 3; i++) SingleClassificationLabelModel(dataId: 'p1-d$i', label: 'a', labeledAt: DateTime(2026))])
        ..seed('p2', [SingleClassificationLabelModel(dataId: 'p2-d0', label: 'a', labeledAt: DateTime(2026))]),
    );
    expect(find.byKey(const Key('todo-continue-p1')), findsOneWidget, reason: '기록이 없으면 거의 끝난 것');
    expect(find.byKey(const Key('todo-continue-p2')), findsNothing);
    expect(find.textContaining('1 more in progress'), findsOneWidget);
  });

  testWidgets('아무것도 시작하지 않았으면 작업 요약 없음', (tester) async {
    await pump(tester, projects: [_p('p1', 'A')], size: const Size(390, 844));
    expect(find.byKey(const Key('project-dashboard')), findsNothing);
  });

  testWidgets('모델 탭: AI 모음, 키 저장하면 사용 가능, 프로젝트 골라 적용', (tester) async {
    await pump(tester, projects: [_p('p1', 'Cats')]);
    await tester.tap(find.byKey(const Key('rail-models')));
    await tester.pumpAndSettle();
    for (final k in ['hub-claude', 'hub-agent', 'hub-import', 'local-clip-b32']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    expect(find.byKey(const Key('project-new')), findsNothing, reason: '모델 탭에는 새 프로젝트 버튼 없음');

    await tester.tap(find.byKey(const Key('hub-claude-key')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('hub-key-field')), 'sk-ant-test');
    await tester.tap(find.byKey(const Key('hub-key-save')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('hub-claude')), matching: find.text('Ready')), findsOneWidget);

    await tester.tap(find.byKey(const Key('hub-claude-apply')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('hub-pick-p1')), findsOneWidget, reason: '적용할 프로젝트 고르기');
  });

  testWidgets('오픈 모델: 받기 → 프로젝트에 적용하면 이 기기에서 라벨링해 AI 제안으로 저장', (tester) async {
    final engine = FakeLocalModelEngine(scores: [const LocalScore('b', 0.9), const LocalScore('a', 0.1)]);
    await pump(
      tester,
      projects: [_p('p1', 'Cats')],
      overrides: [
        localModelEngineProvider.overrideWithValue(engine),
        localIsMobileProvider.overrideWithValue(false),
        autoLabelFileLoaderProvider.overrideWithValue(
          (project, id) async => [AutoLabelFile.image(name: '$id.png', bytes: Uint8List(4), mimeType: 'image/png', width: 8, height: 8)],
        ),
      ],
    );
    await tester.tap(find.byKey(const Key('rail-models')));
    await tester.pumpAndSettle();
    for (final m in openModels) {
      expect(find.byKey(ValueKey('local-${m.id}')), findsOneWidget, reason: m.id);
    }
    // 분류 프로젝트만 있으면 분류 묶음이 맨 위이고 쓸 수 있는 수를 보여 줌, 묶음마다 추천 하나
    final groupTop = {for (final g in OpenModelGroup.values) g: tester.getTopLeft(find.byKey(ValueKey('local-group-${g.name}'))).dy};
    expect(groupTop[OpenModelGroup.classify]!, lessThan(groupTop[OpenModelGroup.box]!));
    expect(find.text('Fits 1 of your projects'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('local-clip-b32')), matching: find.text('Try first')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('local-sam-b')), matching: find.text('Try first')), findsNothing);
    expect(find.byKey(const ValueKey('local-usage-clip-b32')), findsNothing, reason: '적용 전에는 기록 없음');

    await tester.ensureVisible(find.byKey(const ValueKey('local-download-clip-b32')));
    await tester.tap(find.byKey(const ValueKey('local-download-clip-b32')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const ValueKey('local-clip-b32')), matching: find.text('Downloaded')), findsOneWidget);
    expect(find.byKey(const ValueKey('local-remove-clip-b32')), findsOneWidget);

    // 이 기기 판단(받기 전 어림): 저장 공간이 넉넉한 컴퓨터, CPU라 큰 SAM은 주의
    expect(find.byKey(const ValueKey('local-fit-clip-b32-ok')), findsOneWidget);
    expect(find.byKey(const ValueKey('local-fit-sam-b-caution')), findsOneWidget);
    expect(find.byKey(const ValueKey('local-test-yolos-tiny')), findsNothing, reason: '받기 전에는 시험 실행 없음');

    // 받은 모델은 시험 실행: 정상 · 걸린 시간 · 장치
    await tester.ensureVisible(find.byKey(const ValueKey('local-test-clip-b32')));
    await tester.tap(find.byKey(const ValueKey('local-test-clip-b32')));
    await tester.pumpAndSettle();
    expect(engine.tested, ['clip-b32']);
    expect(find.text('Test passed, 1.2s, CPU'), findsOneWidget);

    // 박스 모델은 분류 프로젝트에 쓸 수 없음 → 고를 프로젝트 없음
    await tester.ensureVisible(find.byKey(const ValueKey('local-apply-owlvit-b32')));
    await tester.tap(find.byKey(const ValueKey('local-apply-owlvit-b32')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('hub-pick-p1')), findsNothing);
    await tester.pump(const Duration(seconds: 5));

    await tester.ensureVisible(find.byKey(const ValueKey('local-apply-clip-b32')));
    await tester.tap(find.byKey(const ValueKey('local-apply-clip-b32')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('hub-pick-p1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('auto-label-local')), findsOneWidget, reason: '키 입력 대신 이 기기에서 실행 안내');
    expect(find.byKey(const ValueKey('auto-label-key')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('auto-label-start')));
    await tester.pumpAndSettle();
    expect(find.text('2 of 2, 2 saved'), findsOneWidget);
    final saved = storage.projects.single.review;
    expect(saved['p1-d0']?.status, ReviewStatus.aiSuggested);
    expect(saved['p1-d0']?.note, 'CLIP ViT-B/32');

    // 대화상자를 닫으면 카드에 최근 적용 기록
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byKey(const ValueKey('local-usage-clip-b32')), matching: find.text('Last used: Cats, 2 suggestions, just now')),
      findsOneWidget,
    );
  });

  testWidgets('휴대폰: 아래 탭 막대로 모델 탭', (tester) async {
    await pump(tester, projects: [_p('p1', 'A')], size: const Size(390, 844));
    await tester.tap(find.byKey(const ValueKey('nav-models')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('model-hub')), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('모델 탭의 흐름 보기: AI 초벌 한눈에 그림 → 작업 흐름', (tester) async {
    await pump(tester, projects: [_p('p1', 'A')], size: const Size(390, 844));
    await tester.tap(find.byKey(const ValueKey('nav-models')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('hub-guide')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Using AI drafts'), findsOneWidget);
    expect(find.byKey(const ValueKey('guide-scene-ai-overview')), findsOneWidget);
    await tester.tap(find.byKey(const Key('guide-next')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('guide-scene-work-cycle')), findsOneWidget);
  });

  testWidgets('빈 상태: 폴더로 바로 시작하면 고른 데이터와 폴더 이름으로 새 프로젝트 마지막 단계를 연다', (tester) async {
    await pump(
      tester,
      overrides: [
        dataInfoPickerProvider.overrideWithValue(
          _QuickPicker([
            DataInfo.create(fileName: 'a.png', filePath: '/home/me/shapes/a.png', mimeType: 'image/png'),
            DataInfo.create(fileName: 'b.png', filePath: '/home/me/shapes/b.png', mimeType: 'image/png'),
          ]),
        ),
      ],
    );
    await tester.tap(find.byKey(const Key('project-quick-start')));
    await tester.pumpAndSettle();
    expect(find.byType(ConfigureProjectPage), findsOneWidget);
    expect(find.byKey(const Key('quick-start-summary')), findsOneWidget);
    expect(find.textContaining('Added 2 items'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('step-0')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'shapes'), findsOneWidget, reason: '이름은 폴더 이름');
  }, skip: kIsWeb); // 웹은 실제 폴더 선택창을 씀
}

class _QuickPicker implements DataInfoPicker {
  final List<DataInfo> files;
  _QuickPicker(this.files);
  @override
  Future<List<DataInfo>> pick({List<String>? extensions}) async => files;
}

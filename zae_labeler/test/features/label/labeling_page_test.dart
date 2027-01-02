import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
// test/features/label/labeling_page_test.dart
//
// 라벨링 화면(2단계 개편): 패널 배치, 상태 줄 이동, 단축키, 자동 다음 설정, 저장 실패 표시.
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
import 'package:zae_labeler/src/core/models/label/label_fingerprint.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/project/application/project_providers.dart';
import 'package:zae_labeler/src/features/label/application/labeling_providers.dart';
import 'package:zae_labeler/src/features/label/presentation/pages/labeling_page.dart';
import 'package:zae_labeler/src/features/cloud/cloud.dart' show canApproveProvider;
import 'package:zae_labeler/src/features/label/presentation/widgets/classification_label_selector.dart';
import 'package:zae_labeler/src/features/label/application/view_models/labeling_view_model.dart';
import 'package:zae_labeler/src/features/settings/application/labeling_prefs_provider.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

Project _project({LabelingMode mode = LabelingMode.singleClassification}) => Project(
  id: 'p1',
  name: 'Proj',
  mode: mode,
  classes: const ['cat', 'dog'],
  dataInfos: [for (var i = 0; i < 4; i++) DataInfo(id: 'd$i', fileName: 'f$i.json', base64Content: 'data:application/json;base64,e30=')],
);

void main() {
  late InMemoryStorageHelper storage;
  late ProviderContainer container;

  Future<void> pumpPage(
    WidgetTester tester,
    Project project, {
    Size size = const Size(1400, 900),
    Map<String, Object> prefs = const {},
    List overrides = const [],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(prefs);
    final p = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(storage),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(p),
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
    await tester.pumpAndSettle();
  }

  LabelingViewModel vmOf(Project p) => container.read(labelingViewModelProvider(p)).requireValue;

  setUp(() => storage = InMemoryStorageHelper());

  testWidgets('넓은 화면(데스크톱): 클래스는 옆 패널에 단축키 번호와 함께, 위치는 앱바에 표시', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final project = _project();
    await pumpPage(tester, project);

    expect(find.text('Classes'), findsOneWidget);
    expect(find.descendant(of: find.byType(LabelButton), matching: find.text('1')), findsOneWidget);
    expect(find.descendant(of: find.byType(LabelButton), matching: find.text('2')), findsOneWidget);
    expect(find.textContaining('1 / 4, f0.json'), findsOneWidget);
    expect(find.text('Go to next after labeling'), findsOneWidget);
    expect(find.byKey(const ValueKey('ask-ai')), findsOneWidget, reason: '라벨링 중에도 AI에게 묻기');
  });

  testWidgets('터치 기기: 숫자 키가 없으니 클래스 버튼에 단축키 번호를 표시하지 않는다', (tester) async {
    await pumpPage(tester, _project());
    expect(find.byType(LabelButton), findsNWidgets(2));
    expect(find.descendant(of: find.byType(LabelButton), matching: find.text('1')), findsNothing);
  });

  testWidgets('좁은 화면: 패널 제목 없이 아래쪽에 배치', (tester) async {
    await pumpPage(tester, _project(), size: const Size(600, 900));
    expect(find.text('Classes'), findsNothing);
    expect(find.byType(LabelButton), findsNWidgets(2));
  });

  testWidgets('필름 띠의 칸을 누르면 그 항목으로 이동(분류는 번호 칸 대신 필름 띠)', (tester) async {
    final project = _project();
    await pumpPage(tester, project);

    expect(find.byKey(const Key('film-strip')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('film-2')));
    await tester.pumpAndSettle();
    expect(vmOf(project).currentIndex, 2);
    expect(find.textContaining('3 / 4, f2.json'), findsOneWidget);
  });

  testWidgets('필름 띠: 고른 라벨이 칸 아래에 보이고(넓은 화면은 이름), 좁은 화면은 그림과 클래스 버튼 사이에 색 막대로', (tester) async {
    final project = _project();
    await pumpPage(tester, project, prefs: const {'labeling_auto_advance': false});
    String under(int i) =>
        tester.widgetList<Text>(find.descendant(of: find.byKey(ValueKey('film-label-$i')), matching: find.byType(Text))).map((t) => t.data).join(' ');
    expect(under(0), isEmpty);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pumpAndSettle();
    expect(under(0), 'dog');

    // 좁은 화면: 이름 대신 색 막대, 번호 칸은 없음
    await pumpPage(tester, project, size: const Size(390, 844), prefs: const {'labeling_auto_advance': false});
    expect(find.byKey(const Key('film-strip')), findsOneWidget);
    expect(find.byKey(const ValueKey('film-bar-0')), findsOneWidget);
    final bar = find.descendant(of: find.byKey(const ValueKey('film-bar-0')), matching: find.byType(ColoredBox));
    expect(bar, findsOneWidget, reason: '라벨 단 항목은 클래스 색 막대');
    expect(tester.getSize(bar).height, greaterThan(0));
    expect(find.byKey(const ValueKey('film-label-0')), findsNothing);
  });

  testWidgets('자동 다음(기본 켜짐): 숫자 키로 고르면 다음 항목으로, N은 다음 미완료로', (tester) async {
    final project = _project();
    await pumpPage(tester, project);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pumpAndSettle();
    expect(storage.stored('p1', 'd0')?.label, 'cat');
    expect(vmOf(project).currentIndex, 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pumpAndSettle();
    expect(vmOf(project).currentIndex, 3);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
    await tester.pumpAndSettle();
    expect(vmOf(project).currentIndex, 1, reason: '0번은 완료 → 다음 미완료는 1번');
  });

  testWidgets('자동 다음 스위치를 끄면 저장되고 이동하지 않는다', (tester) async {
    final project = _project();
    await pumpPage(tester, project);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(container.read(autoAdvanceProvider), isFalse);
    expect((await SharedPreferences.getInstance()).getBool('labeling_auto_advance'), isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.pumpAndSettle();
    expect(vmOf(project).currentIndex, 0);
    expect(storage.stored('p1', 'd0')?.label, 'dog');
  });

  testWidgets('? 키로 단축키 안내를 연다', (tester) async {
    await pumpPage(tester, _project());
    await tester.sendKeyEvent(LogicalKeyboardKey.slash);
    await tester.pumpAndSettle();
    expect(find.text('Keyboard shortcuts'), findsOneWidget);
    expect(find.text('Next item without a label'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('저장에 실패하면 앱바에 다시 시도 버튼이 나오고, 누르면 저장된다', (tester) async {
    final project = _project();
    await pumpPage(tester, project, prefs: {'labeling_auto_advance': false});
    storage.failSaves = true;

    await tester.tap(find.widgetWithText(LabelButton, 'cat'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Save failed'), findsOneWidget);

    storage.failSaves = false;
    await tester.tap(find.textContaining('Save failed'));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
    expect(storage.stored('p1', 'd0')?.label, 'cat');
  });

  testWidgets('세그멘테이션: 초기화는 확인을 받고, E 키로 지우개를 켠다', (tester) async {
    final project = _project(mode: LabelingMode.multiClassSegmentation);
    await pumpPage(tester, project);
    final vm = vmOf(project);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
    await tester.pump();
    expect(find.byWidgetPredicate((w) => w is FilterChip && w.selected), findsOneWidget);

    await tester.ensureVisible(find.widgetWithText(TextButton, 'Clear labels'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Clear labels'));
    await tester.pumpAndSettle();
    expect(find.text('Clear every label on this item?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(vm.isDisposed, isFalse);
  });

  testWidgets('작업 안내 카드: 라벨링 종류·고르는 방법·이 항목 상태', (tester) async {
    await pumpPage(tester, _project());
    expect(find.byKey(const Key('task-header')), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('task-header')), matching: find.textContaining('Exactly one class per label.', findRichText: true)),
      findsOneWidget,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('task-header')), matching: find.text('Labeled')), findsOneWidget);
  });

  testWidgets('키포인트 프로젝트에 섞인 텍스트 파일은 열지 않고 안내한다', (tester) async {
    final project = Project(
      id: 'p1',
      name: 'Proj',
      mode: LabelingMode.keypoint,
      classes: const ['nose'],
      dataInfos: const [
        DataInfo(id: 'd0', fileName: 'notes.md', base64Content: 'data:text/markdown;base64,aGVsbG8='),
        DataInfo(id: 'd1', fileName: 'more.md', base64Content: 'data:text/markdown;base64,aGVsbG8='),
      ],
    );
    await pumpPage(tester, project);
    expect(find.byKey(const Key('incompatible-item')), findsOneWidget);
    expect(find.text('hello'), findsNothing, reason: '마크다운 내용을 보여 주지 않음');
  });

  testWidgets('단계 점: 필름 띠에 빈칸, AI 초벌, 승인 뒤 바뀜을 모양으로 보이고, 바뀐 항목에는 알림', (tester) async {
    SingleClassificationLabelModel lab(String id, String c) => SingleClassificationLabelModel(dataId: id, label: c, labeledAt: DateTime(2026));
    final review = ProjectReview.empty
        .set('d0', ReviewMark.approved(labelFingerprint(lab('d0', 'dog'))))
        .set('d1', const ReviewMark(ReviewStatus.aiSuggested, 'clip', false, 42))
        .set('d2', ReviewMark.approved(labelFingerprint(lab('d2', 'cat'))));
    final project = _project().copyWith(review: review);
    await storage.saveProjectList([project]);
    for (final (id, c) in [('d0', 'cat'), ('d1', 'cat'), ('d2', 'cat')]) {
      await storage.saveLabelData('p1', id, '', lab(id, c));
    }
    await pumpPage(tester, project);
    await container.read(projectListProvider.future);
    await tester.pumpAndSettle();

    Finder dot(int i, String stage) => find.descendant(of: find.byKey(ValueKey('film-$i')), matching: find.byKey(ValueKey('stage-$stage')));
    expect(dot(0, 'changed'), findsOneWidget, reason: '승인한 라벨(dog)과 지금 라벨(cat)이 다름');
    expect(dot(1, 'aiDraft'), findsOneWidget);
    expect(dot(2, 'approved'), findsOneWidget);
    expect(dot(3, 'empty'), findsOneWidget);

    expect(find.byKey(const Key('labeling-changed-banner')), findsOneWidget, reason: '지금 항목(d0)은 승인 뒤 바뀜');
    expect(find.text('If you leave it like this, a reviewer will check it again.'), findsOneWidget);
    vmOf(project).jumpTo(2);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('labeling-changed-banner')), findsNothing);
  });

  group('수정 요청', () {
    SingleClassificationLabelModel lab(String id, String c) => SingleClassificationLabelModel(dataId: id, label: c, labeledAt: DateTime(2026));
    Future<Project> seed() async {
      final project = _project().copyWith(review: ProjectReview.empty.set('d0', ReviewMark.needsFix('Check the ears', labelFingerprint(lab('d0', 'cat')))));
      await storage.saveProjectList([project]);
      await storage.saveLabelData('p1', 'd0', '', lab('d0', 'cat'));
      return project;
    }

    testWidgets('작업자 화면에 요청과 메모를 보이고, 라벨을 고치면 "검수를 기다림"으로 바뀐다', (tester) async {
      final project = await seed();
      await pumpPage(tester, project, prefs: const {'labeling_auto_advance': false});
      await container.read(projectListProvider.future);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('labeling-needs-fix-banner')), findsOneWidget);
      expect(find.text('"Check the ears"'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.pumpAndSettle();
      expect(storage.stored('p1', 'd0')?.label, 'dog');
      expect(find.byKey(const Key('labeling-fixed-banner')), findsOneWidget);
      expect(find.text('It is done once the reviewer approves it.'), findsOneWidget);
    });

    testWidgets('검수 권한이 없는 작업자는 F, A로 검수자의 표시를 지우거나 바꾸지 못한다', (tester) async {
      final project = await seed();
      await pumpPage(tester, project, overrides: [canApproveProvider.overrideWith((ref, id) => false)]);
      await container.read(projectListProvider.future);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.pumpAndSettle();
      expect(container.read(projectListProvider).value!.single.review['d0']?.status, ReviewStatus.needsFix);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.pumpAndSettle();
      expect(container.read(projectListProvider).value!.single.review['d0']?.status, ReviewStatus.needsFix);
      final button = tester.widget<PopupMenuButton>(find.byKey(const Key('review-mark-button')));
      expect(button.enabled, isFalse, reason: '작업자는 상태를 보기만');
    });
  });

  group('AI 초벌 확인', () {
    Future<Project> seed() async {
      final review = ProjectReview.empty
          .set('d1', const ReviewMark(ReviewStatus.aiSuggested, 'claude'))
          .set('d2', const ReviewMark(ReviewStatus.aiSuggested, 'claude'));
      final project = _project().copyWith(review: review);
      await storage.saveProjectList([project]);
      for (final id in ['d0', 'd1', 'd2']) {
        await storage.saveLabelData('p1', id, '', SingleClassificationLabelModel(dataId: id, label: 'cat', labeledAt: DateTime(2026)));
      }
      return project;
    }

    ReviewMark? markOf(String id) => container.read(projectListProvider).value!.single.review[id];

    testWidgets('번호 칸·진행률에 따로 표시되고, N은 AI 초벌로 이동, 확인하면 확정 후 다음으로', (tester) async {
      final project = await seed();
      await pumpPage(tester, project);
      await container.read(projectListProvider.future);
      await tester.pumpAndSettle();
      final vm = vmOf(project);

      expect(vm.aiDraftCount, 2);
      expect(find.text('AI suggestion 2'), findsOneWidget);
      expect(find.byKey(const Key('ai-draft-card')), findsNothing, reason: 'd0는 사람이 한 라벨');

      await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
      await tester.pumpAndSettle();
      expect(vm.currentIndex, 1, reason: '완료여도 AI 초벌은 손볼 항목');
      expect(find.byKey(const Key('ai-draft-card')), findsOneWidget);
      expect(find.text('Suggested by claude'), findsOneWidget);

      await tester.tap(find.byKey(const Key('ai-confirm')));
      await tester.pumpAndSettle();
      expect(markOf('d1')?.status, ReviewStatus.approved);
      expect(markOf('d1')!.fingerprint, isNotEmpty, reason: '확인할 때 라벨 지문을 남김');
      expect(vm.currentIndex, 2);

      // A 키도 확인하고 다음
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.pumpAndSettle();
      expect(markOf('d2')?.status, ReviewStatus.approved);
      expect(vm.currentIndex, 3);
      expect(vm.aiDraftCount, 0);
    });

    testWidgets('밖에서(AI 초벌) 라벨이 바뀌면 다시 읽고, 첫 AI 초벌 위치를 찾는다', (tester) async {
      final project = _project();
      await storage.saveProjectList([project]);
      await pumpPage(tester, project);
      await container.read(projectListProvider.future);
      await tester.pumpAndSettle();
      final vm = vmOf(project);
      expect(vm.completeCount, 0);

      await storage.saveLabelData('p1', 'd2', '', SingleClassificationLabelModel(dataId: 'd2', label: 'cat', labeledAt: DateTime(2026)));
      await container.read(projectListProvider.notifier).setReviewMark('p1', 'd2', const ReviewMark(ReviewStatus.aiSuggested, 'AI'));
      await tester.runAsync(vm.reloadLabels);
      await tester.pumpAndSettle();
      expect(vm.completeCount, 1);
      expect(vm.firstAiDraftIndex(), 2);
    });

    testWidgets('확인 권한이 없는 작업자: 확인 대신 "다음"과 제출 안내, 눌러도 확정하지 않고 다음으로', (tester) async {
      final project = await seed();
      await pumpPage(tester, project, prefs: const {'labeling_auto_advance': false}, overrides: [canApproveProvider.overrideWith((ref, id) => false)]);
      await container.read(projectListProvider.future);
      await tester.tap(find.byKey(const ValueKey('film-1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ai-confirm')), findsNothing);
      expect(find.byKey(const Key('ai-next')), findsOneWidget);
      expect(find.textContaining('A reviewer approves it after you submit'), findsOneWidget);
      await tester.tap(find.byKey(const Key('ai-next')));
      await tester.pumpAndSettle();
      expect(markOf('d1')?.status, ReviewStatus.aiSuggested, reason: '작업자는 확정하지 않음');
      expect(vmOf(project).currentIndex, 2, reason: '다음 AI 초벌로 이동');
    });

    testWidgets('사람이 AI 초벌을 고치면 "고침"이 남고, 확정은 그대로 기다림', (tester) async {
      final project = await seed();
      await pumpPage(tester, project, prefs: const {'labeling_auto_advance': false});
      await container.read(projectListProvider.future);
      await tester.tap(find.byKey(const ValueKey('film-1')));
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.pumpAndSettle();
      expect(storage.stored('p1', 'd1')?.label, 'dog');
      expect(markOf('d1'), const ReviewMark(ReviewStatus.aiSuggested, 'claude', true));
      expect(find.byKey(const Key('ai-draft-edited')), findsOneWidget);
    });
  });
}

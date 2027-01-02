// test/features/label/export/export_dialog_test.dart
import 'dart:typed_data';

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
import 'package:zae_labeler/src/features/label/presentation/dialogs/export_dialog.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../../support/in_memory_storage_helper.dart';

void main() {
  final baseProject = Project(
    id: 'p1',
    name: 'P',
    mode: LabelingMode.singleClassification,
    classes: const ['cat', 'dog'],
    dataInfos: const [DataInfo(id: 'd0', fileName: 'a.png', base64Content: 'data:image/png;base64,AA==')],
  );

  late SharedPreferences prefs;
  late List<(String, int)> saved;

  Future<void> pump(WidgetTester tester, {Map<String, Object> initial = const {}, Size size = const Size(1000, 1400), Project? proj}) async {
    final project = proj ?? baseProject;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(initial);
    prefs = await SharedPreferences.getInstance();
    saved = [];
    final storage = InMemoryStorageHelper()..projects = [project];
    storage.seed('p1', [SingleClassificationLabelModel(dataId: 'd0', label: 'cat', labeledAt: DateTime(2025))]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ExportDialog(
              project: project,
              saver: (Uint8List bytes, String name, {String? mimeType}) async {
                saved.add((name, bytes.length));
                return name;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('승인된 것만이 아니면 확인하지 않은 AI 초벌과 수정 필요도 나간다고 알림', (tester) async {
    final review = ProjectReview.empty
        .set('d0', const ReviewMark(ReviewStatus.aiSuggested, 'clip'))
        .set('d1', const ReviewMark.needsFix('x'))
        .set('d2', const ReviewMark(ReviewStatus.aiSuggested, 'clip', true));
    await pump(tester, proj: baseProject.copyWith(review: review));
    expect(find.text('1 unchecked AI drafts and 1 items that need a fix will be included.'), findsOneWidget, reason: '고친 초벌은 사람 라벨');
  });

  testWidgets('검수 표시가 없으면 알릴 것이 없음', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('export-unreviewed-warn')), findsNothing);
  });

  testWidgets('모드에 맞는 형식만 보이고 기본은 CSV, 파일 하나로 내보낸다', (tester) async {
    await pump(tester);
    expect(find.text('Folder per class'), findsOneWidget);
    expect(find.text('Mask PNG'), findsNothing);
    expect(tester.widget<CheckboxListTile>(find.byKey(const ValueKey('fmt-csv'))).value, isTrue);
    expect(find.text("You'll get a single file."), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Export'));
    await tester.pumpAndSettle();
    expect(saved.single.$1, 'P_labels.csv');
    expect(find.text('Exported P_labels.csv.'), findsOneWidget, reason: '완료 알림');
    await tester.pump(const Duration(seconds: 3)); // 알림 타이머 정리
  });

  testWidgets('여러 형식을 고르면 ZIP으로, 고른 형식과 옵션을 기억한다', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('fmt-jsonl')));
    await tester.ensureVisible(find.byKey(const ValueKey('opt-include-data')));
    await tester.tap(find.byKey(const ValueKey('opt-include-data')));
    await tester.pumpAndSettle();
    expect(find.text("You'll get one ZIP file."), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Export'));
    await tester.pumpAndSettle();
    expect(saved.single.$1, 'P_export.zip');
    expect(prefs.getStringList('export_formats:singleClassification')!.toSet(), {'csv', 'jsonl'});
    expect(prefs.getBool('export_include_data'), isTrue);
    await tester.pump(const Duration(seconds: 3)); // 알림 타이머 정리
  });

  testWidgets('고른 형식의 결과 예시를 미리 보여 준다', (tester) async {
    await pump(tester);
    expect(find.text('Preview'), findsOneWidget);
    expect(find.text('P_labels.csv'), findsOneWidget, reason: '나올 파일 이름');
    expect(find.textContaining('a.png'), findsWidgets, reason: '첫 라벨 내용');
    await tester.tap(find.byKey(const ValueKey('fmt-jsonl')));
    await tester.pumpAndSettle();
    expect(find.text('P_labels.jsonl'), findsOneWidget, reason: '누른 형식으로 바뀜');
  });

  testWidgets('좁은 화면에서도 목록과 미리보기가 넘치지 않는다', (tester) async {
    await pump(tester, size: const Size(390, 844));
    expect(tester.takeException(), isNull);
    expect(find.text('Preview'), findsOneWidget);
  });

  testWidgets('형식을 모두 끄면 내보내기 버튼이 비활성', (tester) async {
    await pump(
      tester,
      initial: {
        'export_formats:singleClassification': ['jsonl'],
      },
    );
    expect(tester.widget<CheckboxListTile>(find.byKey(const ValueKey('fmt-jsonl'))).value, isTrue, reason: '기억한 형식');
    await tester.tap(find.byKey(const ValueKey('fmt-jsonl')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Pick at least one format.')).onPressed, isNull);
  });
}

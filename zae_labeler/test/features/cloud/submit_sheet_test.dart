// 제출 화면: 사람이 확인하지 않은 AI 초벌은 표시하고 처음에 빼 둡니다.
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
import 'package:zae_labeler/src/features/cloud/cloud.dart';
import 'package:zae_labeler/src/features/project/project.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';

import '../../support/in_memory_storage_helper.dart';

void main() {
  testWidgets('확인 안 한 AI 초벌은 "AI 초벌 그대로"로 표시하고 처음에 고르지 않는다(고친 초벌과 사람 라벨은 고름)', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final project = Project(
      id: 'p',
      name: 'P',
      mode: LabelingMode.singleClassification,
      classes: const ['cat', 'dog'],
      dataInfos: [
        for (final id in ['d0', 'd1', 'd2']) DataInfo(id: id, fileName: '$id.png'),
      ],
      review: ProjectReview.empty.set('d0', const ReviewMark(ReviewStatus.aiSuggested, 'AI')).set('d1', const ReviewMark(ReviewStatus.aiSuggested, 'AI', true)),
    );
    final storage = InMemoryStorageHelper()
      ..projects = [project]
      ..seed('p', [
        for (final id in ['d0', 'd1', 'd2']) SingleClassificationLabelModel(dataId: id, label: 'cat', labeledAt: DateTime(2026)),
      ]);
    final c = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(storage),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(sp),
        sharedRemoteProvider.overrideWithValue(null),
        currentUidProvider.overrideWithValue('me'),
      ],
    );
    addTearDown(c.dispose);
    await c.read(projectListProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(onPressed: () => showSubmitSheet(context, project), child: const Text('open')),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    bool picked(String id) => tester.widget<CheckboxListTile>(find.byKey(ValueKey('submit-item-$id'))).value!;
    expect([picked('d0'), picked('d1'), picked('d2')], [false, true, true]);
    expect(find.text('AI draft not checked yet'), findsOneWidget);
    expect(find.text('Submit 2'), findsOneWidget);
  });
}

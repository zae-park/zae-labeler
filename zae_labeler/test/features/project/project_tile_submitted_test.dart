// test/features/project/project_tile_submitted_test.dart
//
// 프로젝트 카드: 공동 작업에서 검수에 냈지만 아직 확인하지 않은 라벨 수("제출 N")를 보여 준다.
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_fingerprint.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/cloud/application/collab_providers.dart';
import 'package:zae_labeler/src/features/cloud/cloud.dart' show ProjectSubmissions, labelSubmissionsCacheProvider;
import 'package:zae_labeler/src/features/cloud/domain/shared_project.dart';
import 'package:zae_labeler/src/features/project/application/project_providers.dart';
import 'package:zae_labeler/src/features/project/presentation/widgets/project_tile.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';

import '../../support/in_memory_storage_helper.dart';

final _t = DateTime(2026, 1, 1);
SingleClassificationLabelModel _l(String id, String c) => SingleClassificationLabelModel(dataId: id, label: c, labeledAt: _t);

Future<ProviderContainer> _pump(WidgetTester tester, {required bool shared, ProjectReview review = ProjectReview.empty}) async {
  final project = Project(
    id: 'p',
    name: 'Pets',
    mode: LabelingMode.singleClassification,
    classes: const ['cat', 'dog'],
    dataInfos: [for (var i = 0; i < 4; i++) DataInfo(id: 'd$i', fileName: 's$i.csv')],
    review: review,
  );
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final storage = InMemoryStorageHelper()
    ..projects = [project]
    ..seed('p', [_l('d0', 'cat'), _l('d1', 'cat'), _l('d2', 'dog')]);
  const meta = SharedProjectMeta(id: 'p', owner: 'o', roles: {'o': SharedRole.owner, 'w': SharedRole.editor});
  final c = ProviderContainer(
    overrides: [
      storageHelperProvider.overrideWithValue(storage),
      localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
      sharedPreferencesProvider.overrideWithValue(prefs),
      currentUidProvider.overrideWithValue('o'),
      sharedMetaProvider.overrideWith((ref, id) => shared && id == 'p' ? meta : null),
    ],
  );
  addTearDown(c.dispose);
  await tester.runAsync(() => c.read(projectListProvider.future));
  // w가 d0·d1·d2를 냈고, d2는 낸 뒤 바뀜(낼 때는 cat)
  await tester.runAsync(
    () => c
        .read(labelSubmissionsCacheProvider.notifier)
        .setProject(
          'p',
          ProjectSubmissions({
            'w': {'d0': labelFingerprint(_l('d0', 'cat')), 'd1': labelFingerprint(_l('d1', 'cat')), 'd2': labelFingerprint(_l('d2', 'cat'))},
          }),
        ),
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(width: 420, child: ProjectTile(project: project, width: 420)),
          ),
        ),
      ),
    ),
  );
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
  return c;
}

void main() {
  testWidgets('공동 작업: 낸 그대로이고 확인 안 된 라벨 수를 칩으로', (tester) async {
    await _pump(tester, shared: true, review: const ProjectReview({'d0': ReviewMark.approved()}));
    expect(find.byKey(const Key('project-submitted-chip')), findsOneWidget);
    expect(find.text('1 submitted'), findsOneWidget, reason: 'd0은 확인됨, d2는 낸 뒤 바뀜 → d1만');
  });

  testWidgets('모두 확인했거나 혼자 쓰는 프로젝트면 칩이 없다', (tester) async {
    await _pump(tester, shared: true, review: const ProjectReview({'d0': ReviewMark.approved(), 'd1': ReviewMark.approved()}));
    expect(find.byKey(const Key('project-submitted-chip')), findsNothing);
  });

  testWidgets('혼자 쓰는 프로젝트', (tester) async {
    await _pump(tester, shared: false);
    expect(find.byKey(const Key('project-submitted-chip')), findsNothing);
  });
}

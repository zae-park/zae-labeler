// test/features/cloud/collab/dispute_compare_test.dart
//
// 의견 불일치 창: 이미지 위 표시(상자 등)는 사람마다 다른 색으로 겹쳐 비교하고, 이름을 눌러 켜고 끈다.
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
import 'package:zae_labeler/src/features/cloud/application/cloud_sync_engine.dart';
import 'package:zae_labeler/src/features/cloud/domain/label_dispute.dart';
import 'package:zae_labeler/src/features/cloud/presentation/dispute_dialog.dart';
import 'package:zae_labeler/src/features/label/presentation/widgets/label_thumbnail.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';

import '../../../support/in_memory_storage_helper.dart';

final _t = DateTime(2026, 5, 1);

Map<String, dynamic> _box(String who, double x, int day) => CloudSyncEngine.entryOf(
  BoundingBoxLabelModel(
    dataId: 'd0',
    labeledAt: _t.add(Duration(days: day)),
    label: [BoundingBox(classLabel: 'car', x: x, y: .1, w: .2, h: .2)],
  ),
);

Future<void> _open(WidgetTester tester, Project project, LabelDispute dispute) async {
  tester.view.physicalSize = const Size(1200, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final storage = InMemoryStorageHelper()..projects = [project];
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
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDisputeDialog(context, project: project, dispute: dispute),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  final bbox = Project(
    id: 'p',
    name: 'Street',
    mode: LabelingMode.boundingBox,
    classes: const ['car'],
    dataInfos: [DataInfo(id: 'd0', fileName: 'img_0.png')],
  );
  final dispute = LabelDispute(itemId: 'd0', entries: {'alice': _box('alice', .1, 1), 'bob': _box('bob', .5, 2)}, createdAt: _t, updatedAt: _t);

  testWidgets('상자 라벨: 사람마다 다른 색으로 겹치고, 이름을 눌러 끄고 켠다', (tester) async {
    await _open(tester, bbox, dispute);
    expect(find.byKey(const Key('dispute-dialog')), findsOneWidget);
    expect(find.text('Overlay'), findsOneWidget);

    LabelPreview compare() => tester.widget<LabelPreview>(find.byKey(const Key('dispute-compare')));
    expect(compare().overlays, hasLength(2));
    final colors = {for (final (_, c) in compare().overlays) c};
    expect(colors, hasLength(2), reason: '사람마다 다른 색');
    expect([for (final (m, _) in compare().overlays) (m as BoundingBoxLabelModel).label!.single.x], [.1, .5], reason: '먼저 단 사람부터');

    // 후보 카드마다 그 사람 라벨을 겹친 작은 그림
    expect(find.byKey(const ValueKey('dispute-thumb-alice')), findsOneWidget);
    expect(find.byKey(const ValueKey('dispute-thumb-bob')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('dispute-toggle-alice')));
    await tester.pumpAndSettle();
    expect(compare().overlays, hasLength(1));
    expect((compare().overlays.single.$1 as BoundingBoxLabelModel).label!.single.x, .5);

    await tester.tap(find.byKey(const ValueKey('dispute-toggle-alice')));
    await tester.pumpAndSettle();
    expect(compare().overlays, hasLength(2));
  });

  testWidgets('분류 라벨: 그림은 보여 주되 겹쳐 보기는 없다', (tester) async {
    final cls = Project(
      id: 'p',
      name: 'Pets',
      mode: LabelingMode.singleClassification,
      classes: const ['cat', 'dog'],
      dataInfos: [DataInfo(id: 'd0', fileName: 'img_0.png')],
    );
    Map<String, dynamic> e(String v, int day) => {
      'data_id': 'd0',
      'mode': 'singleClassification',
      'labeled_at': _t.add(Duration(days: day)).toIso8601String(),
      'label_data': {'label': v},
    };
    await _open(tester, cls, LabelDispute(itemId: 'd0', entries: {'alice': e('cat', 1), 'bob': e('dog', 2)}, createdAt: _t, updatedAt: _t));
    expect(find.byKey(const Key('dispute-compare')), findsOneWidget);
    expect(tester.widget<LabelPreview>(find.byKey(const Key('dispute-compare'))).overlays, isEmpty);
    expect(find.text('Overlay'), findsNothing);
    expect(find.byKey(const ValueKey('dispute-toggle-alice')), findsNothing);
    expect(find.text('cat'), findsOneWidget);
  });

  testWidgets('그림이 아닌 항목은 그림 없이 예전처럼', (tester) async {
    final csv = Project(
      id: 'p',
      name: 'Series',
      mode: LabelingMode.singleClassification,
      classes: const ['a', 'b'],
      dataInfos: [DataInfo(id: 'd0', fileName: 's.csv')],
    );
    Map<String, dynamic> e(String v, int day) => {
      'data_id': 'd0',
      'mode': 'singleClassification',
      'labeled_at': _t.add(Duration(days: day)).toIso8601String(),
      'label_data': {'label': v},
    };
    await _open(tester, csv, LabelDispute(itemId: 'd0', entries: {'alice': e('a', 1), 'bob': e('b', 2)}, createdAt: _t, updatedAt: _t));
    expect(find.byKey(const Key('dispute-compare')), findsNothing);
    expect(find.byKey(const ValueKey('dispute-candidate-alice')), findsOneWidget);
  });
}

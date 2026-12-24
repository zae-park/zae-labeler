// test/features/label/labeling_providers_test.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/label/presentation/labeling_mode_registry.dart';
import 'package:zae_labeler/src/features/label/application/labeling_view_model_factory.dart';
import 'package:zae_labeler/src/features/label/application/labeling_providers.dart';
import 'package:zae_labeler/src/infra/repositories/label_repository.dart';
import 'package:zae_labeler/src/features/label/application/label_use_cases.dart';
import 'package:zae_labeler/src/features/label/presentation/pages/labeling_page.dart';
import 'package:zae_labeler/src/features/label/presentation/pages/sub_pages/classification_labeling_page.dart';
import 'package:zae_labeler/src/features/label/presentation/pages/sub_pages/cross_classification_labeling_page.dart';
import 'package:zae_labeler/src/features/label/presentation/pages/sub_pages/segmentation_labeling_page.dart';
import 'package:zae_labeler/src/features/label/application/view_models/classification_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/segmentation_labeling_view_model.dart';
import 'package:zae_labeler/src/infra/repositories/project_repository.dart';

import '../../support/in_memory_storage_helper.dart';

Project _project(LabelingMode mode) => Project(
  id: 'p-${mode.name}',
  name: 'Proj',
  mode: mode,
  classes: const ['A', 'B'],
  dataInfos: const [DataInfo(id: 'd1', fileName: 'missing.png')],
);

void main() {
  late InMemoryStorageHelper storage;
  late SharedPreferences prefs;

  setUp(() async {
    storage = InMemoryStorageHelper();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  group('라벨링 종류 → VM·화면', () {
    LabelingDeps deps(LabelingMode m) {
      final s = InMemoryStorageHelper();
      return LabelingDeps(
        project: _project(m),
        storageHelper: s,
        labelUseCases: LabelUseCases.from(LabelRepository(storageHelper: s), ProjectRepository(storageHelper: s)),
      );
    }

    test('모든 모드가 알맞은 VM 타입을 만든다', () {
      expect(createLabelingViewModel(LabelingMode.singleClassification, deps(LabelingMode.singleClassification)), isA<ClassificationLabelingViewModel>());
      expect(createLabelingViewModel(LabelingMode.multiClassification, deps(LabelingMode.multiClassification)), isA<ClassificationLabelingViewModel>());
      expect(createLabelingViewModel(LabelingMode.crossClassification, deps(LabelingMode.crossClassification)), isA<CrossClassificationLabelingViewModel>());
      expect(createLabelingViewModel(LabelingMode.singleClassSegmentation, deps(LabelingMode.singleClassSegmentation)), isA<SegmentationLabelingViewModel>());
      expect(createLabelingViewModel(LabelingMode.multiClassSegmentation, deps(LabelingMode.multiClassSegmentation)), isA<SegmentationLabelingViewModel>());
    });

    test('buildLabelingPage는 VM 타입에 맞는 페이지를 만든다', () {
      for (final (mode, pageType) in [
        (LabelingMode.singleClassification, ClassificationLabelingPage),
        (LabelingMode.crossClassification, CrossClassificationLabelingPage),
        (LabelingMode.multiClassSegmentation, SegmentationLabelingPage),
      ]) {
        expect(buildLabelingPage(mode, createLabelingViewModel(mode, deps(mode))).runtimeType, pageType);
      }
    });
  });

  group('labelingViewModelProvider', () {
    test('초기화된 VM을 노출하고, 구독이 끊기면 정확히 한 번 dispose한다', () async {
      final container = ProviderContainer(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      final provider = labelingViewModelProvider(_project(LabelingMode.singleClassification));
      final sub = container.listen(provider, (_, __) {});

      final vm = await container.read(provider.future);
      expect(vm, isA<ClassificationLabelingViewModel>());
      expect(vm.isInitialized, isTrue);
      expect(storage.loadAllCalls, 1);

      sub.close();
      await container.pump();
      expect(vm.isDisposed, isTrue);
    });
  });

  testWidgets('LabelingPage: 로딩 후 모드별 페이지를 그리고, 화면을 벗어나면 VM을 해제한다', (tester) async {
    final container = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(storage),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);
    final project = _project(LabelingMode.singleClassification);

    Widget app(Widget home) => UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
        supportedLocales: const [Locale('en'), Locale('ko')],
        home: home,
      ),
    );

    await tester.pumpWidget(app(LabelingPage(project: project)));
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    await tester.pumpAndSettle();
    expect(find.byType(ClassificationLabelingPage), findsOneWidget);
    expect(find.text('라벨링할 데이터가 없습니다.'), findsNothing);
    expect(find.text('A'), findsOneWidget);

    final LabelingViewModel vm = container.read(labelingViewModelProvider(project)).requireValue;

    // 숫자 키 1 → 첫 번째 클래스 선택 (1회 저장)
    await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
    await tester.pumpAndSettle();
    expect((vm as ClassificationLabelingViewModel).isLabelSelected('A'), isTrue);
    expect(storage.saveLabelCalls, 1);

    // 화면을 벗어나면 provider가 VM을 해제 (이중 dispose 없이)
    await tester.pumpWidget(app(const SizedBox()));
    await tester.pumpAndSettle();
    expect(vm.isDisposed, isTrue);
  });
}

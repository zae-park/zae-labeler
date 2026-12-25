// test/features/label/segmentation_alignment_test.dart
//
// 세그멘테이션 격자는 이미지가 그려진 영역과 정확히 겹쳐야 합니다(정사각형이 아닌 이미지 포함).
import 'dart:convert';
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
import 'package:zae_labeler/src/features/label/application/export/image_codec.dart';
import 'package:zae_labeler/src/features/label/application/labeling_providers.dart';
import 'package:zae_labeler/src/features/label/presentation/pages/labeling_page.dart';
import 'package:zae_labeler/src/features/label/presentation/widgets/segmentation_grid.dart';
import 'package:zae_labeler/src/features/label/application/view_models/segmentation_labeling_view_model.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

void main() {
  testWidgets('가로로 긴 이미지(2:1): 격자가 이미지 영역과 같고, 오른쪽 위 끝을 칠하면 마지막 열 첫 행 칸', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'labeling_guide_seen': const ['box', 'item', 'mask', 'pair', 'point', 'polygon', 'textSpan', 'timeSpan'],
    });
    final prefs = await SharedPreferences.getInstance();

    final png = encodeGrayPng(200, 100, Uint8List(200 * 100));
    final project = Project(
      id: 'p',
      name: 'Seg',
      mode: LabelingMode.multiClassSegmentation,
      classes: const ['road'],
      dataInfos: [DataInfo(id: 'd0', fileName: 'wide.png', base64Content: 'data:image/png;base64,${base64Encode(png)}')],
    );
    final storage = InMemoryStorageHelper();
    final container = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(storage),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(prefs),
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
    // 이미지 디코딩은 실제 비동기 작업이라 runAsync로 기다립니다.
    for (var i = 0; i < 10 && find.byType(SegmentationGrid).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }

    final grid = tester.getRect(find.byType(SegmentationGrid));
    final image = tester.getRect(find.byType(Image));
    expect(grid, image, reason: '격자 = 이미지가 그려진 영역');
    expect(grid.width / grid.height, closeTo(2.0, 0.01), reason: '원본 비율 유지');

    // 오른쪽 위 모서리 근처를 누르면 마지막 열 첫 행 칸이 칠해짐(새 항목 기본 해상도 128)
    await tester.tapAt(grid.topRight + const Offset(-2, 2));
    await tester.pump();
    final vm = container.read(labelingViewModelProvider(project)).requireValue as SegmentationLabelingViewModel;
    final last = vm.gridSize - 1;
    expect(vm.gridSize, 128);
    expect(vm.labelGrid[0][last], isNot(SegmentationLabelingViewModel.emptyCell));
    expect(vm.labelGrid[0][0], SegmentationLabelingViewModel.emptyCell);
  });
}

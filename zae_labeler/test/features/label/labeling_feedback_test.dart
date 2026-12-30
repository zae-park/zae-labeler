// test/features/label/labeling_feedback_test.dart
//
// 라벨을 고르면: 고른 것을 알리고(lastPick), 잠깐 보여 준 뒤 넘기며, 번호 줄에 클래스 색을 칠할 수 있게 클래스 번호를 줍니다.
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/infra/repositories/label_repository.dart';
import 'package:zae_labeler/src/infra/repositories/project_repository.dart';
import 'package:zae_labeler/src/features/label/application/label_use_cases.dart';
import 'package:zae_labeler/src/features/label/application/view_models/classification_labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/labeling_data_manager.dart';
import 'package:zae_labeler/src/features/label/presentation/widgets/animated_segment_bar.dart';
import 'package:zae_labeler/src/features/label/presentation/widgets/labeling_status_strip.dart';

import '../../support/in_memory_storage_helper.dart';

final _project = Project(
  id: 'p',
  name: 'P',
  mode: LabelingMode.singleClassification,
  classes: const ['cat', 'dog'],
  dataInfos: [for (var i = 0; i < 3; i++) DataInfo(id: 'd$i', fileName: 'd$i.csv')],
);

ClassificationLabelingViewModel _vm() {
  final storage = InMemoryStorageHelper()..projects = [_project];
  return ClassificationLabelingViewModel(
    project: _project,
    storageHelper: storage,
    labelUseCases: LabelUseCases.from(LabelRepository(storageHelper: storage), ProjectRepository(storageHelper: storage)),
    dataManager: LabelingDataManager(
      project: _project,
      storageHelper: storage,
      initialDataList: [
        for (final d in _project.dataInfos) UnifiedData(dataInfo: d, fileType: FileType.series, seriesData: const [1]),
      ],
    ),
  );
}

void main() {
  test('고르면 lastPick으로 알리고, 클래스 번호로 칠할 색을 정할 수 있다', () async {
    final vm = _vm()..autoAdvance = true;
    await vm.initialize();
    await vm.applyShortcut('dog');
    expect(vm.lastPick.value?.text, 'dog');
    expect(vm.lastPick.value?.classIndex, 1);
    expect(vm.lastPick.value?.index, 0);
    expect(vm.currentIndex, 1, reason: '대기 시간이 없으면 바로 넘어감');
    expect(vm.classIndexAt(0), 1);
    expect(vm.classIndexAt(1), isNull, reason: '라벨 없는 항목');
    vm.dispose();
  });

  test('대기 시간이 있으면 보여 준 뒤 넘기고, 그 사이 옮기면 넘기지 않는다', () {
    fakeAsync((async) {
      final vm = _vm()
        ..autoAdvance = true
        ..advanceDelay = const Duration(milliseconds: 180);
      vm.initialize();
      async.flushMicrotasks();

      vm.applyShortcut('cat');
      async.flushMicrotasks();
      expect(vm.currentIndex, 0, reason: '고른 것을 잠깐 보여 줌');
      async.elapse(const Duration(milliseconds: 200));
      expect(vm.currentIndex, 1);

      // 기다리는 동안 사용자가 직접 옮기면 자동 넘김은 하지 않음
      vm.applyShortcut('dog');
      async.flushMicrotasks();
      vm.jumpTo(0);
      async.flushMicrotasks();
      async.elapse(const Duration(milliseconds: 200));
      expect(vm.currentIndex, 0);
      vm.dispose();
    });
  });

  testWidgets('번호 줄: 라벨 단 칸 아래에 클래스 색 띠', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LabelingStatusStrip(
            count: 3,
            currentIndex: 0,
            statusAt: (i) => i == 0 ? LabelStatus.complete : LabelStatus.incomplete,
            classColorAt: (i) => Colors.red,
            onTap: (_) {},
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('strip-class-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('strip-class-1')), findsNothing, reason: '라벨 없는 칸은 색 띠 없음');
  });

  testWidgets('진행 막대는 값이 바뀌면 부드럽게 움직인다', (tester) async {
    Widget bar(int done) => MaterialApp(
      home: Center(
        child: SizedBox(width: 100, child: AnimatedSegmentBar(segments: [(count: done, color: Colors.green), (count: 10 - done, color: Colors.grey)])),
      ),
    );
    await tester.pumpWidget(bar(0));
    await tester.pumpWidget(bar(10));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isTrue, reason: '아직 움직이는 중');
    await tester.pumpAndSettle();
  });
}

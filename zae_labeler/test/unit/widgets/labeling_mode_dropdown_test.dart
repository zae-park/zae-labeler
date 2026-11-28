import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/views/widgets/labeling_mode_selector.dart';

void main() {
  testWidgets('LabelingModeDropdown changes mode', (WidgetTester tester) async {
    LabelingMode selectedMode = LabelingMode.singleClassification;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LabelingModeSelector.dropdown(
            selectedMode: selectedMode,
            onModeChanged: (newMode) {
              selectedMode = newMode;
            },
          ),
        ),
      ),
    );

    await tester.pumpAndSettle(); // ✅ UI가 완전히 렌더링될 때까지 기다림

    // ✅ `DropdownButtonFormField<LabelingMode>`가 없을 경우 `DropdownButton<LabelingMode>`를 찾음
    Finder dropdownFinder = find.byType(DropdownButtonFormField<LabelingMode>);
    if (dropdownFinder.evaluate().isEmpty) {
      dropdownFinder = find.byType(DropdownButton<LabelingMode>);
    }

    expect(dropdownFinder, findsOneWidget); // ✅ 드롭다운이 존재하는지 확인

    await tester.tap(dropdownFinder);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Multi Classification').last);
    await tester.pumpAndSettle();

    expect(selectedMode, LabelingMode.multiClassification); // ✅ 선택된 값이 변경되었는지 확인
  });

  testWidgets('상위에서 selectedMode가 바뀌면(예: 변경 실패로 되돌림) 드롭다운 표시도 따라간다', (tester) async {
    var mode = LabelingMode.singleClassification;
    late StateSetter setOuter;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              setOuter = setState;
              return LabelingModeSelector.dropdown(selectedMode: mode, onModeChanged: (_) {});
            },
          ),
        ),
      ),
    );
    expect(find.text('Single Classification'), findsOneWidget);

    setOuter(() => mode = LabelingMode.crossClassification);
    await tester.pumpAndSettle();

    expect(find.text('Single Classification'), findsNothing);
    expect(find.text(LabelingMode.crossClassification.displayName), findsOneWidget);
  });
}

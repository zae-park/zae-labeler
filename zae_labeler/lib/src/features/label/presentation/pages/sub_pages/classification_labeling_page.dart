// lib/src/features/label/presentation/pages/sub_pages/classification_labeling_page.dart
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../application/view_models/classification_labeling_view_model.dart';
import '../../widgets/classification_label_selector.dart';
import '../../widgets/labeling_film_strip.dart' show StripLabel;
import 'base_labeling_page.dart';

class ClassificationLabelingPage extends BaseLabelingPage<ClassificationLabelingViewModel> {
  const ClassificationLabelingPage({super.key, required super.viewModel});

  /// 자동 다음은 단일 분류에서만 의미가 있습니다(다중 분류는 여러 개를 고르므로).
  @override
  bool get supportsAutoAdvance => !viewModel.isMultiLabel;

  /// 번호 칸 대신 필름 띠: 앞뒤 항목과 붙은 라벨이 한 줄에 보입니다.
  @override
  bool get usesFilmStrip => true;

  @override
  List<StripLabel> stripLabelsAt(ClassificationLabelingViewModel vm, int index) {
    final v = vm.labelOf(vm.itemIdAt(index)).label;
    final names = switch (v) {
      final String s when s.isNotEmpty => [s],
      final Iterable<Object?> it => [for (final e in it) '$e'],
      _ => const <String>[],
    };
    final classes = vm.project.classes;
    return [for (final n in names) (name: n, color: classColorFor(math.max(0, classes.indexOf(n))))];
  }

  @override
  Widget buildModeSpecificUI(BuildContext context, ClassificationLabelingViewModel vm, {required bool wide}) {
    return ClassificationLabelSelector(classes: vm.project.classes, isSelected: vm.isLabelSelected, onToggle: vm.toggleLabel, vertical: wide);
  }

  @override
  void handleNumericKeyInput(ClassificationLabelingViewModel vm, int index) {
    if (index >= 0 && index < vm.project.classes.length) {
      vm.applyShortcut(vm.project.classes[index]);
    }
  }
}

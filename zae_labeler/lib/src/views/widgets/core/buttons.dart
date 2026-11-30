import 'package:material_ui/material_ui.dart';

/// 분류 라벨 버튼. 선택되면 강조(Filled), 아니면 외곽선(Outlined)으로 그립니다.
class LabelButton extends StatelessWidget {
  final bool isSelected;
  final VoidCallback onPressedFunc;
  final String label;
  const LabelButton({super.key, required this.isSelected, required this.onPressedFunc, required this.label});

  @override
  Widget build(BuildContext context) {
    return isSelected
        ? FilledButton.icon(onPressed: onPressedFunc, icon: const Icon(Icons.check, size: 18), label: Text(label))
        : OutlinedButton(onPressed: onPressedFunc, child: Text(label));
  }
}

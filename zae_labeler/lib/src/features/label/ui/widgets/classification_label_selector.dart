// lib/src/features/label/ui/widgets/classification_label_selector.dart
import 'package:material_ui/material_ui.dart';

/// 클래스 버튼 목록. 선택 여부와 토글 동작은 호출 측 VM이 제공합니다.
/// 앞쪽 9개 버튼에는 숫자 단축키를 표시합니다. [vertical]이면 세로 목록(넓은 화면의 옆 패널).
class ClassificationLabelSelector extends StatelessWidget {
  final List<String> classes;
  final bool Function(String label) isSelected;
  final Future<void> Function(String label) onToggle;
  final bool vertical;

  const ClassificationLabelSelector({super.key, required this.classes, required this.isSelected, required this.onToggle, this.vertical = false});

  @override
  Widget build(BuildContext context) {
    final buttons = [
      for (var i = 0; i < classes.length; i++)
        LabelButton(
          label: classes[i],
          shortcut: i < 9 ? '${i + 1}' : null,
          isSelected: isSelected(classes[i]),
          onPressed: () => onToggle(classes[i]),
          expand: vertical,
        ),
    ];
    if (vertical) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final b in buttons) Padding(padding: const EdgeInsets.only(bottom: 8), child: b)],
      );
    }
    return Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: buttons);
  }
}

/// 분류 라벨 버튼. 선택되면 강조(Filled), 아니면 외곽선. 단축키 숫자를 앞에 표시합니다.
class LabelButton extends StatelessWidget {
  final String label;
  final String? shortcut;
  final bool isSelected;
  final VoidCallback onPressed;
  final bool expand;

  const LabelButton({super.key, required this.label, required this.isSelected, required this.onPressed, this.shortcut, this.expand = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = isSelected ? scheme.onPrimary : scheme.primary;
    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (shortcut != null) ...[
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: fg.withValues(alpha: 0.6)),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              shortcut!,
              style: TextStyle(fontSize: 11, color: fg, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        if (expand) const Spacer(),
        if (isSelected) ...[const SizedBox(width: 8), Icon(Icons.check_rounded, size: 18, color: fg)],
      ],
    );
    const padding = EdgeInsets.symmetric(horizontal: 14, vertical: 12);
    return isSelected
        ? FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(padding: padding),
            child: child,
          )
        : OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(padding: padding),
            child: child,
          );
  }
}

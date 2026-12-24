// lib/src/features/label/presentation/widgets/classification_label_selector.dart
import 'package:material_ui/material_ui.dart';

import 'segmentation_grid.dart' show segmentationColorFor;

/// 클래스 순서에 따른 색(세그멘테이션·박스와 같은 색표)
Color classColorFor(int index) => segmentationColorFor(index);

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
          color: classColorFor(i),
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

/// 분류 라벨 버튼: 클래스 색 점 · 이름 · 단축키. 고르면 클래스 색으로 채워지고 체크가 붙습니다.
class LabelButton extends StatelessWidget {
  final String label;
  final String? shortcut;
  final bool isSelected;
  final VoidCallback onPressed;
  final bool expand;

  /// 클래스 색(없으면 기본 강조색)
  final Color? color;

  /// 끝난 항목(키포인트: 이미 찍은 점) 표시: 색 점 안에 체크
  final bool done;

  const LabelButton({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onPressed,
    this.shortcut,
    this.expand = false,
    this.color,
    this.done = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = color ?? scheme.primary;
    final dark = theme.brightness == Brightness.dark;
    final base = dark ? scheme.surfaceContainerHigh : scheme.surface;
    final bg = isSelected ? Color.alphaBlend(accent.withValues(alpha: dark ? 0.28 : 0.14), base) : base;
    final border = isSelected ? accent : scheme.outlineVariant;
    final name = Text(
      label,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.labelLarge?.copyWith(fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500),
    );
    return Semantics(
      button: true,
      selected: isSelected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border, width: isSelected ? 1.6 : 1),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                      boxShadow: isSelected ? [BoxShadow(color: accent.withValues(alpha: 0.45), blurRadius: 6)] : null,
                    ),
                    child: done ? const Icon(Icons.check_rounded, size: 10, color: Colors.white) : null,
                  ),
                  const SizedBox(width: 10),
                  if (expand) Expanded(child: name) else Flexible(child: name),
                  const SizedBox(width: 10),
                  if (isSelected)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Icon(Icons.check_circle_rounded, size: 18, color: accent),
                    ),
                  if (shortcut != null) _KeyCap(shortcut!),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 키보드 키 모양 단축키 표시
class _KeyCap extends StatelessWidget {
  final String text;
  const _KeyCap(this.text);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(5),
        border: Border(bottom: BorderSide(color: scheme.outlineVariant, width: 2)),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: scheme.onSurfaceVariant),
      ),
    );
  }
}

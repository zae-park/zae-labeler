// lib/src/features/label/presentation/widgets/classification_label_selector.dart
import 'package:material_ui/material_ui.dart';

import '../../../../shared/ui/platform.dart';

import 'segmentation_grid.dart' show segmentationColorFor;

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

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
    // 클래스가 많으면(좁은 화면의 가로 배치) 버튼을 작게 하고, 3줄 높이 안에서 스크롤합니다.
    final many = !vertical && classes.length > 6;
    final buttons = [
      for (var i = 0; i < classes.length; i++)
        LabelButton(
          dense: many,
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
    final wrap = Wrap(spacing: many ? 6 : 8, runSpacing: many ? 6 : 8, alignment: WrapAlignment.center, children: buttons);
    if (!many) return wrap;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 3 * 36 + 2 * 6 + 4),
      child: Scrollbar(
        thumbVisibility: true,
        child: SingleChildScrollView(padding: const EdgeInsets.only(right: 10), child: wrap),
      ),
    );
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

  /// 작은 버튼(클래스가 많을 때)
  final bool dense;

  const LabelButton({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onPressed,
    this.shortcut,
    this.expand = false,
    this.color,
    this.done = false,
    this.dense = false,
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
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: border, width: isSelected ? 1.6 : 1),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            onTap: onPressed,
            child: Padding(
              padding: dense ? const EdgeInsets.fromLTRB(10, 7, 8, 7) : const EdgeInsets.fromLTRB(12, 11, 10, 11),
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
                    child: done ? const Icon(LucideIcons.check, size: 10, color: Colors.white) : null,
                  ),
                  SizedBox(width: dense ? 7 : 10),
                  if (expand) Expanded(child: name) else Flexible(child: name),
                  SizedBox(width: dense ? 6 : 10),
                  if (isSelected)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Icon(LucideIcons.circleCheck, size: 18, color: accent),
                    ),
                  // 터치 기기는 숫자 키가 없으니 단축키 표시를 뺍니다.
                  if (shortcut != null && !isTouchPlatform(context)) _KeyCap(shortcut!),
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

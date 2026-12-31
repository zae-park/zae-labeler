// lib/src/features/label/presentation/widgets/panel_kit.dart
//
// 그리기 화면(박스·다각형·키포인트·영역 칠하기) 패널이 함께 쓰는 조각:
// 클래스 고르기, 도구 막대, 구역 제목, 객체 목록 상자, 사용법 안내.
import 'package:material_ui/material_ui.dart';

import 'classification_label_selector.dart';
import 'quick_menu.dart' show ChipStrip;

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 클래스(또는 키포인트 이름) 고르기.
/// 넓은 패널: 색 점·이름·단축키가 있는 세로 버튼 목록. 좁은 화면: 작은 색 점 칩 한 줄.
class ClassPickList extends StatelessWidget {
  final List<String> classes;
  final bool Function(int index) isSelected;
  final ValueChanged<int> onSelect;
  final bool wide;

  /// 끝난 항목 표시(키포인트: 이미 찍은 점)
  final bool Function(int index)? isDone;

  /// 칩들이 무엇을 바꾸는지 알리는 짧은 이름표(예: "새 상자", "이 상자"). 넓으면 위에, 좁으면 칩 줄 맨 앞에.
  final String? caption;

  const ClassPickList({super.key, required this.classes, required this.isSelected, required this.onSelect, required this.wide, this.isDone, this.caption});

  Widget _caption(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Container(
      key: const Key('class-pick-caption'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: theme.colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(AppTheme.radiusXs)),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSecondaryContainer, fontWeight: FontWeight.w700),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final caption = this.caption;
    if (wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (caption != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Align(alignment: Alignment.centerLeft, child: _caption(context, caption)),
            ),
          for (var i = 0; i < classes.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: LabelButton(
                key: ValueKey('class-pick-$i'),
                label: classes[i],
                shortcut: i < 9 ? '${i + 1}' : null,
                isSelected: isSelected(i),
                onPressed: () => onSelect(i),
                expand: true,
                color: classColorFor(i),
                done: isDone?.call(i) ?? false,
              ),
            ),
        ],
      );
    }
    return ChipStrip(
      wrap: false,
      children: [
        if (caption != null) _caption(context, caption),
        for (var i = 0; i < classes.length; i++)
          ChoiceChip(
            key: ValueKey('class-pick-$i'),
            visualDensity: VisualDensity.compact,
            showCheckmark: false,
            avatar: ColorDot(color: classColorFor(i), done: isDone?.call(i) ?? false),
            label: Text(classes[i]),
            selected: isSelected(i),
            onSelected: (_) => onSelect(i),
          ),
      ],
    );
  }
}

/// 작은 클래스 색 점. [done]이면 안에 체크.
class ColorDot extends StatelessWidget {
  final Color color;
  final bool done;
  final double size;
  const ColorDot({super.key, required this.color, this.done = false, this.size = 12});

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: done ? Icon(LucideIcons.check, size: size * 0.8, color: Colors.white) : null,
    ),
  );
}

/// 도구 막대: 둥근 바탕 위에 아이콘 버튼을 모으고, [trailing](지우기 등)은 오른쪽 끝에.
class PanelToolbar extends StatelessWidget {
  final List<Widget> tools;
  final Widget? trailing;
  const PanelToolbar({super.key, required this.tools, this.trailing});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: light ? scheme.surfaceContainer : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(
        children: [
          ...tools,
          if (trailing != null)
            Expanded(
              child: Align(alignment: Alignment.centerRight, child: trailing),
            )
          else
            const Spacer(),
        ],
      ),
    );
  }
}

/// 도구 막대의 지우기 버튼(빨간 글씨)
class DangerTextButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  const DangerTextButton({super.key, required this.icon, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    // 자리가 좁으면 글자 없이 아이콘만(툴팁으로 이름)
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth < 110
          ? IconButton(
              tooltip: label,
              onPressed: onPressed,
              icon: Icon(icon, size: 20, color: onPressed == null ? null : error),
            )
          : TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: error, visualDensity: VisualDensity.compact),
              onPressed: onPressed,
              icon: Icon(icon, size: 18),
              label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
    );
  }
}

/// 구역 제목(옅은 글씨) + 개수 알약
class PanelSectionTitle extends StatelessWidget {
  final String title;
  final int? count;
  final Widget? trailing;
  const PanelSectionTitle(this.title, {super.key, this.count, this.trailing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Row(
        children: [
          Flexible(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          if (count != null) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(AppTheme.radiusPill)),
              child: Text('$count', style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
            ),
          ],
          if (trailing != null) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Align(alignment: Alignment.centerRight, child: trailing),
            ),
          ] else
            const Spacer(),
        ],
      ),
    );
  }
}

/// 객체 목록을 담는 테두리 상자
class PanelCard extends StatelessWidget {
  final Widget child;
  const PanelCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

/// 사용법 안내(전구 아이콘 + 옅은 글씨). 줄마다 하나씩.
class PanelHint extends StatelessWidget {
  final List<String> lines;
  final bool center;
  const PanelHint(this.lines, {super.key, this.center = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant, height: 1.45);
    if (center) return Text(lines.join('\n'), style: style, textAlign: TextAlign.center);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 12, 10),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.light ? scheme.surfaceContainerLow : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.lightbulb, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [for (final t in lines) Text(t, style: style)],
            ),
          ),
        ],
      ),
    );
  }
}

/// 객체 목록 한 줄: 색 점 · 이름 · 설명 · 지우기. 고르면 옅게 강조.
class ObjectRow extends StatelessWidget {
  final Color color;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final String deleteTooltip;

  const ObjectRow({
    super.key,
    required this.color,
    required this.title,
    this.subtitle,
    this.selected = false,
    this.onTap,
    this.onDelete,
    required this.deleteTooltip,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: selected ? color.withValues(alpha: 0.12) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
          child: Row(
            children: [
              ColorDot(color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(fontWeight: selected ? FontWeight.w700 : null),
                    ),
                    if (subtitle != null) Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: deleteTooltip,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(LucideIcons.x, size: 18, color: scheme.onSurfaceVariant),
                  onPressed: onDelete,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

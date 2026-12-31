// lib/src/shared/ui/widgets/menu_chip.dart
//
// 필터·선택용 알약 버튼. 누르면 둥근 메뉴가 열리고, 고른 값에는 체크 표시가 붙습니다.
// 테두리 있는 드롭다운 입력칸 대신 목록 위의 필터, 짧은 선택에 씁니다.
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class MenuChip<T> extends StatelessWidget {
  /// 앞에 붙는 이름(예: "상태"). 없으면 값만 보여 줍니다.
  final String? label;
  final T value;

  /// 값 → 보여 줄 글
  final Map<T, String> items;
  final ValueChanged<T> onChanged;

  /// 이 값이면 "아무것도 거르지 않음"으로 보고 강조하지 않습니다.
  final T? neutralValue;

  /// 강조 여부를 직접 정할 때(값이 null일 수 있는 필터 등)
  final bool? highlighted;
  final IconData? icon;

  const MenuChip({super.key, this.label, required this.value, required this.items, required this.onChanged, this.neutralValue, this.highlighted, this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final active = highlighted ?? (neutralValue != null && value != neutralValue);
    final fg = active ? scheme.onPrimaryContainer : scheme.onSurface;
    final text = items[value] ?? '$value';
    return MenuAnchor(
      alignmentOffset: const Offset(0, 6),
      builder: (context, controller, _) => Material(
        color: active ? scheme.primaryContainer : (theme.brightness == Brightness.light ? scheme.surfaceContainer : scheme.surfaceContainerHigh),
        borderRadius: BorderRadius.circular(AppTheme.radiusXs),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusXs),
          onTap: () => controller.isOpen ? controller.close() : controller.open(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 6)],
                if (label != null)
                  Text(
                    '$label  ',
                    style: theme.textTheme.labelLarge?.copyWith(color: active ? fg : scheme.onSurfaceVariant, fontWeight: FontWeight.w500),
                  ),
                // 아주 좁은 화면에서는 값이 줄어들며 말줄임표로
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 180),
                    child: Text(
                      text,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Icon(LucideIcons.chevronDown, size: 18, color: active ? fg : scheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
      menuChildren: [
        for (final e in items.entries)
          MenuItemButton(
            onPressed: () => onChanged(e.key),
            trailingIcon: e.key == value ? Icon(LucideIcons.check, size: 18, color: scheme.primary) : const SizedBox(width: 18),
            child: Text(
              e.value,
              style: e.key == value ? TextStyle(color: scheme.primary, fontWeight: FontWeight.w600) : null,
            ),
          ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

/// 사이드 메뉴 아래쪽의 작은 항목(아이콘 + 작은 글씨). 가이드·의견·PC 연결 등.
class RailSmallItem extends StatelessWidget {
  final Widget icon;
  final String label;
  final VoidCallback onTap;

  /// 마우스를 올리면 보이는 설명(없으면 [label])
  final String? tooltip;
  const RailSmallItem({super.key, required this.icon, required this.label, required this.onTap, this.tooltip});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Tooltip(
      message: tooltip ?? label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        child: SizedBox(
          width: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: IconTheme.merge(
              data: IconThemeData(color: color),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  const SizedBox(height: 2),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(color: color, fontSize: 10.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

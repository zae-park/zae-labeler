import 'package:material_ui/material_ui.dart';

import '../../../core/env.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

/// 개발 빌드에서만 화면 상단 가운데에 "DEV · 커밋"을 표시합니다. 운영 빌드에서는 아무것도 그리지 않습니다.
class DevBuildBadge extends StatelessWidget {
  final Widget child;
  final bool enabled;

  DevBuildBadge({super.key, required this.child, bool? enabled}) : enabled = enabled ?? isDev;

  static String get label => gitSha.isEmpty ? 'DEV' : 'DEV · ${gitSha.length > 7 ? gitSha.substring(0, 7) : gitSha}';

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        child,
        // 하단·모서리는 버튼(이전/다음 등)과 겹치므로 상단 가운데 작은 배지로 둡니다.
        Positioned(
          top: MediaQuery.paddingOf(context).top + 4,
          left: 0,
          right: 0,
          child: Center(
            child: IgnorePointer(
              // 앱 빌더 위치에는 Material 조상이 없어 기본 글꼴이 오류용 스타일이므로 투명 Material로 감쌉니다.
              child: Material(
                type: MaterialType.transparency,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: scheme.tertiary.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(AppTheme.radiusXs)),
                  child: Text(
                    label,
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onTertiary, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// lib/src/shared/ui/widgets/first_use_banner.dart
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 화면을 처음 열었을 때 한 번 보이는 안내 띠. "사용법 보기"와 닫기만 있습니다.
/// 보일지 말지는 부르는 쪽이 정합니다(닫으면 다시 보이지 않게 기록).
class FirstUseBanner extends StatelessWidget {
  final String message;
  final String openLabel;
  final String closeTooltip;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  const FirstUseBanner({super.key, required this.message, required this.openLabel, required this.closeTooltip, required this.onOpen, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Color.alphaBlend(scheme.primaryContainer.withValues(alpha: 0.6), scheme.surface),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
        child: Row(
          children: [
            Icon(LucideIcons.graduationCap, color: scheme.onPrimaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: TextStyle(color: scheme.onPrimaryContainer)),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(key: const Key('guide-banner-open'), onPressed: onOpen, child: Text(openLabel)),
            IconButton(key: const Key('guide-banner-close'), tooltip: closeTooltip, icon: const Icon(LucideIcons.x), onPressed: onClose),
          ],
        ),
      ),
    );
  }
}

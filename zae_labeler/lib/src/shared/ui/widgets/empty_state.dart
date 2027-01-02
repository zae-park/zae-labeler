// lib/src/shared/ui/widgets/empty_state.dart
//
// 빈 화면·오류 화면 공용 모양: 옅은 색 원 안의 아이콘 + 제목 + 설명 + (선택) 버튼.
import 'package:material_ui/material_ui.dart';

import 'app_dialog.dart' show DialogTone, toneColors;

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String? title;
  final String? message;
  final Widget? action;
  final DialogTone tone;

  /// 설명 글자에 붙일 키(테스트에서 찾기용)
  final Key? messageKey;

  const EmptyState({super.key, required this.icon, this.title, this.message, this.action, this.tone = DialogTone.neutral, this.messageKey});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (bg, fg) = toneColors(context, tone);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(icon, size: 30, color: fg),
              ),
              if (title != null) ...[const SizedBox(height: 14), Text(title!, textAlign: TextAlign.center, style: theme.textTheme.titleMedium)],
              if (message != null) ...[
                SizedBox(height: title == null ? 14 : 6),
                Text(
                  message!,
                  key: messageKey,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
              if (action != null) ...[const SizedBox(height: 18), action!],
            ],
          ),
        ),
      ),
    );
  }
}

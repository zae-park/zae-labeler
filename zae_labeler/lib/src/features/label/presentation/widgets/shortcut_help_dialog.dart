// lib/src/features/label/presentation/widgets/shortcut_help_dialog.dart
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

/// 단축키 한 줄: 키 이름들 + 설명.
typedef ShortcutEntry = (List<String> keys, String description);

/// 단축키 안내 대화상자.
Future<void> showShortcutHelp(BuildContext context, List<ShortcutEntry> entries) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      final theme = Theme.of(context);
      return AlertDialog(
        title: Text(context.l10n.labeling_shortcuts),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (keys, description) in entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      SizedBox(width: 150, child: Wrap(spacing: 4, runSpacing: 4, children: [for (final k in keys) KeyCap(k)])),
                      const SizedBox(width: 12),
                      Expanded(child: Text(description, style: theme.textTheme.bodyMedium)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.common_close))],
      );
    },
  );
}

/// 키보드 키 모양 표시.
class KeyCap extends StatelessWidget {
  final String label;
  const KeyCap(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 24),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(fontFamily: 'monospace'),
      ),
    );
  }
}

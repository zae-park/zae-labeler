// lib/src/features/label/presentation/widgets/save_state_indicator.dart
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../application/view_models/labeling_view_model.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 라벨 저장 상태: 저장 중 / 저장됨 / 저장 실패(다시 시도).
class SaveStateIndicator extends StatelessWidget {
  final SaveState state;
  final VoidCallback onRetry;

  const SaveStateIndicator({super.key, required this.state, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    // 좁은 화면: 저장 중·저장됨은 아이콘만(제목이 잘리지 않게). 실패는 눌러서 다시 시도해야 하므로 글자까지.
    final compact = MediaQuery.sizeOf(context).width < 600;
    if (compact && (state == SaveState.saving || state == SaveState.saved)) {
      final saving = state == SaveState.saving;
      return Tooltip(
        message: saving ? l.labeling_saving : l.labeling_saved,
        child: Semantics(
          label: saving ? l.labeling_saving : l.labeling_saved,
          child: saving
              ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(LucideIcons.cloudCheck, size: 18, color: theme.colorScheme.onSurfaceVariant),
        ),
      );
    }
    return switch (state) {
      SaveState.idle => const SizedBox.shrink(),
      SaveState.saving => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 6),
          Text(l.labeling_saving, style: muted),
        ],
      ),
      SaveState.saved => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.cloudCheck, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(l.labeling_saved, style: muted),
        ],
      ),
      SaveState.failed => TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
        onPressed: onRetry,
        icon: const Icon(LucideIcons.circleAlert, size: 18),
        label: Text('${l.labeling_saveFailed}, ${l.common_retry}'),
      ),
    };
  }
}

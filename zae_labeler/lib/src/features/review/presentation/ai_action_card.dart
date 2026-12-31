// lib/src/features/review/presentation/ai_action_card.dart
//
// AI 제안 카드(앱 안 "AI에게 묻기"와 PC 에이전트 제안이 함께 씀): 무엇을 할지 보여 주고, 사용자가 눌러야 실행합니다.
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../domain/ai_action.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// AI 제안 카드: 무엇을 할지 보여 주고, 사용자가 눌러야 실행합니다.
class AiActionCard extends StatelessWidget {
  final AiAction action;
  final VoidCallback onRun;
  final VoidCallback onDismiss;

  /// 카드 맨 위 한 줄(예: 제안한 PC 에이전트·프로젝트)
  final String? header;
  const AiActionCard({super.key, this.header, required this.action, required this.onRun, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final a = action;
    final n = a.itemIds.length;
    final (icon, title) = switch (a.kind) {
      AiActionKind.approve => (LucideIcons.badgeCheck, l.askAi_actApprove(n)),
      AiActionKind.needsFix => (LucideIcons.flag, l.askAi_actNeedsFix(n)),
      AiActionKind.clearMark => (LucideIcons.eraser, l.askAi_actClear(n)),
      AiActionKind.openItem => (LucideIcons.externalLink, l.askAi_actOpen(a.itemNames.isEmpty ? '' : a.itemNames.first)),
      AiActionKind.autoLabel => (LucideIcons.sparkles, l.askAi_actAutoLabel),
      AiActionKind.requestFeature => (LucideIcons.lightbulb, l.askAi_actRequest),
    };
    final preview = a.kind == AiActionKind.openItem || a.itemNames.isEmpty ? null : [...a.itemNames.take(3), if (n > 3) l.askAi_actMore(n - 3)].join(', ');
    final opens = a.kind == AiActionKind.openItem || a.kind == AiActionKind.autoLabel || a.kind == AiActionKind.requestFeature;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Card.outlined(
          key: ValueKey('ask-ai-action-${a.id}'),
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (header != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(header!, style: muted),
                  ),
                Row(
                  children: [
                    Icon(icon, size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
                  ],
                ),
                if (a.reason.isNotEmpty) ...[const SizedBox(height: 4), Text(a.reason)],
                if (a.note.isNotEmpty && a.kind != AiActionKind.requestFeature) Text(l.askAi_actNote(a.note), style: muted),
                if (a.kind == AiActionKind.requestFeature)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(AppTheme.radiusXs)),
                    child: Text(a.note, maxLines: 6, overflow: TextOverflow.ellipsis),
                  ),
                if (preview != null) Text(preview, style: muted, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (a.skipped > 0) Text(l.askAi_actSkipped(a.skipped), style: muted),
                const SizedBox(height: 4),
                switch (a.state) {
                  AiActionState.pending => Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(key: ValueKey('ask-ai-action-dismiss-${a.id}'), onPressed: onDismiss, child: Text(l.askAi_actDismiss)),
                      const SizedBox(width: 4),
                      FilledButton(key: ValueKey('ask-ai-action-run-${a.id}'), onPressed: onRun, child: Text(opens ? l.askAi_actOpenButton : l.askAi_actRun)),
                    ],
                  ),
                  AiActionState.done => _StateLine(LucideIcons.circleCheck, l.askAi_actDone),
                  AiActionState.dismissed => _StateLine(LucideIcons.circleMinus, l.askAi_actDismissed),
                  AiActionState.failed => _StateLine(LucideIcons.circleAlert, l.askAi_actFailed),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StateLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _StateLine(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Text(text, style: muted),
        ],
      ),
    );
  }
}

// lib/src/features/label/presentation/widgets/labeling_page_parts.dart
//
// 라벨링 기본 화면의 조각: 첫 사용 팁, 좁은 화면 진행 막대, 작업 머리글, 맞지 않는 데이터 안내, AI 초벌 카드.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/core/models/label/data_compatibility.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart' show LabelStatus;
import 'package:zae_labeler/src/core/models/label/label_taxonomy.dart';

import '../../../project/project.dart';
import '../../../review/review.dart';
import '../../../settings/settings.dart';
import '../../application/view_models/labeling_view_model.dart';
import 'quick_menu.dart' show isTouchPlatform;

/// 처음 라벨링할 때만 보이는 팁(키보드는 단축키, 터치는 버튼 안내). 닫으면 다시 보이지 않습니다.
class LabelingFirstUseTip extends ConsumerWidget {
  const LabelingFirstUseTip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(labelingTipSeenProvider)) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Color.alphaBlend(scheme.primaryContainer.withValues(alpha: 0.6), scheme.surface),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(Icons.lightbulb_outline, color: scheme.onSecondaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(isTouchPlatform(context) ? loc.labeling_tipTouch : loc.labeling_tip, style: TextStyle(color: scheme.onSecondaryContainer)),
            ),
            TextButton(onPressed: () => ref.read(labelingTipSeenProvider.notifier).dismiss(), child: Text(loc.common_gotIt)),
          ],
        ),
      ),
    );
  }
}

/// 휴대폰 이동 막대 가운데: 얇은 진행률 + "3 / 120 · 완료 40". 누르면 항목 목록.
class LabelingCompactProgress extends StatelessWidget {
  final LabelingViewModel vm;
  final VoidCallback onTap;

  const LabelingCompactProgress({super.key, required this.vm, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StatusColors.of(context);
    final total = vm.totalCount == 0 ? 1 : vm.totalCount;
    return InkWell(
      key: const Key('compact-progress'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${vm.currentIndex + 1} / ${vm.totalCount}', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(value: vm.completeCount / total, minHeight: 4, color: colors.complete, backgroundColor: colors.incomplete),
            ),
          ],
        ),
      ),
    );
  }
}

/// 넓은 화면 패널 맨 위: 무슨 라벨링인지, 어떻게 고르는지, 이 항목의 상태.
class LabelingTaskHeader extends StatelessWidget {
  final LabelingViewModel vm;
  const LabelingTaskHeader({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mode = vm.project.mode;
    final t = mode.taxonomy;
    final hint = switch (t.kind) {
      LabelKind.item || LabelKind.pair => switch (t.classes) {
        ClassCardinality.exclusive => l.taxo_classes_exclusive_hint,
        ClassCardinality.multiLabel => l.taxo_classes_multiLabel_hint,
        ClassCardinality.binary => l.taxo_classes_binary_hint,
      },
      _ => kindDesc(l, t.kind),
    };
    final colors = StatusColors.of(context);
    final status = vm.totalCount == 0 ? LabelStatus.incomplete : vm.statusAt(vm.currentIndex);
    final (Color c, IconData icon, String text) = switch (status) {
      LabelStatus.complete => (colors.complete, Icons.check_circle_rounded, l.status_complete),
      LabelStatus.warning => (colors.warning, Icons.error_outline_rounded, l.status_warning),
      LabelStatus.incomplete => (scheme.onSurfaceVariant, Icons.radio_button_unchecked_rounded, l.status_incomplete),
    };
    return Container(
      key: const Key('task-header'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primaryContainer.withValues(alpha: 0.7), scheme.primaryContainer.withValues(alpha: 0.25)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ModeIconBox(mode: mode, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Text(kindLabel(l, t.kind), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Container(
                  key: ValueKey(status),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: scheme.surface.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(999)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 14, color: c),
                      const SizedBox(width: 4),
                      Text(
                        text,
                        style: theme.textTheme.labelSmall?.copyWith(color: c, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(hint, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant, height: 1.4)),
        ],
      ),
    );
  }
}

/// 이 라벨링 종류에서 열 수 없는 형식의 항목 자리.
class LabelingIncompatibleItem extends StatelessWidget {
  final LabelingViewModel vm;
  const LabelingIncompatibleItem({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final type = vm.currentData.fileType != FileType.unsupported ? vm.currentData.fileType : dataFileTypeOf(vm.currentData.dataInfo);
    return Center(
      key: const Key('incompatible-item'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: scheme.errorContainer, shape: BoxShape.circle),
                child: Icon(fileTypeIcon(type), size: 30, color: scheme.onErrorContainer),
              ),
              const SizedBox(height: 14),
              Text(l.labeling_incompatibleTitle(kindLabel(l, vm.project.mode.taxonomy.kind)), textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                l.labeling_incompatibleBody(fileTypeName(l, type)),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              if (vm.hasNext) FilledButton.tonalIcon(onPressed: vm.moveNext, icon: const Icon(Icons.skip_next_rounded), label: Text(l.navigation_next)),
            ],
          ),
        ),
      ),
    );
  }
}

/// AI 초벌(확인 대기) 표시 색
Color aiDraftColor(BuildContext context) => Theme.of(context).colorScheme.tertiary;

/// 현재 항목이 AI 초벌이면 패널 맨 위에: 누가 초벌했는지, 고쳤는지, 확인하고 다음.
class LabelingAiDraftCard extends ConsumerWidget {
  final LabelingViewModel vm;
  final VoidCallback onConfirm;
  const LabelingAiDraftCard({super.key, required this.vm, required this.onConfirm});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mark = ref.watch(reviewMarkProvider((vm.project.id, vm.currentItemId)));
    final agent = (mark?.note.trim().isNotEmpty ?? false) ? mark!.note.trim() : 'AI';
    final edited = mark?.edited ?? false;
    return Container(
      key: const Key('ai-draft-card'),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Color.alphaBlend(scheme.tertiaryContainer.withValues(alpha: 0.7), scheme.surface),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.tertiary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.smart_toy_outlined, size: 18, color: scheme.onTertiaryContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.labeling_aiDraftTitle(agent),
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700, color: scheme.onTertiaryContainer),
                ),
              ),
              if (edited)
                Container(
                  key: const Key('ai-draft-edited'),
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                  decoration: BoxDecoration(color: scheme.surface.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(999)),
                  child: Text(l.labeling_aiDraftEdited, style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(l.labeling_aiDraftBody, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onTertiaryContainer)),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('ai-confirm'),
            style: FilledButton.styleFrom(backgroundColor: scheme.tertiary, foregroundColor: scheme.onTertiary, visualDensity: VisualDensity.compact),
            onPressed: onConfirm,
            icon: const Icon(Icons.check_rounded, size: 18),
            label: Text(isTouchPlatform(context) ? l.labeling_aiConfirmNext : '${l.labeling_aiConfirmNext} (A)'),
          ),
        ],
      ),
    );
  }
}

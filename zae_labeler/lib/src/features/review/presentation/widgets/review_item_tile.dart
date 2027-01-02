// lib/src/features/review/presentation/widgets/review_item_tile.dart
//
// 검수 목록의 항목 한 줄(상태, 검수 표시, 열기).
import 'package:zae_labeler/src/shared/ui/widgets/stage_dot.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

import '../../../label/label.dart';
import '../../../../core/models/data/data_info.dart';
import '../../../../core/models/label/label_model.dart';
import '../../../../core/models/project/project_model.dart';
import '../../domain/project_stats.dart';
import '../review_mark_button.dart' show editNeedsFixNote;
import '../../../cloud/cloud.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 썸네일·미리보기로 보여 줄 데이터(이미지 항목만). 교차 분류처럼 짝을 이룬 항목은 null.
DataInfo? reviewImageOf(Project project, ReviewItem item) {
  if (project.mode == LabelingMode.crossClassification) return null;
  final info = project.dataInfos.where((d) => d.id == item.id).firstOrNull;
  return info != null && isImageData(info) ? info : null;
}

class ReviewItemTile extends ConsumerWidget {
  final ReviewItem item;
  final Project project;
  final VoidCallback onOpen;
  final VoidCallback onApprove;
  final VoidCallback onNeedsFix;

  /// 키보드로 고른 줄(데스크톱)
  final bool highlighted;

  /// 좌우로 밀어 확인/수정 필요(터치)
  final bool swipeActions;

  /// 지금 라벨 그대로 검수에 낸 사람(uid). 공동 작업에서만.
  final String? submittedBy;

  const ReviewItemTile({
    super.key,
    required this.item,
    required this.project,
    required this.onOpen,
    required this.onApprove,
    required this.onNeedsFix,
    this.highlighted = false,
    this.swipeActions = false,
    this.submittedBy,
  });

  DataInfo? _dataOf(ReviewItem item) => reviewImageOf(project, item);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final mark = item.mark;
    // 라벨 없는 항목은 확인할 것이 없음
    final canApprove = ref.watch(canApproveProvider(project.id)) && ProjectStats.canBeApproved(item);

    final tile = ListTile(
      onTap: onOpen,
      selected: highlighted,
      selectedTileColor: theme.colorScheme.secondaryContainer.withValues(alpha: 0.6),
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StageDot(
            stage: item.stage(submitted: submittedBy != null),
            changed: item.changedSinceApproval,
            warning: item.status == LabelStatus.warning,
            size: 18,
          ),
          const SizedBox(width: 10),
          if (_dataOf(item) case final info?)
            Tooltip(
              message: '${item.index + 1}',
              child: LabelThumbnail(key: ValueKey('review-thumb-${item.id}'), info: info, label: item.label, classes: project.classes, size: 48),
            )
          else
            SizedBox(
              width: 32,
              child: Text('${item.index + 1}', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ),
        ],
      ),
      title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ReviewLabelText(item: item, project: project),
          if (mark?.status == ReviewStatus.needsFix && mark!.note.isNotEmpty)
            Text(
              mark.note,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          if (submittedBy case final who? when mark?.status != ReviewStatus.approved)
            Row(
              key: ValueKey('review-submitted-${item.id}'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.sendHorizontal, size: 14, color: theme.colorScheme.primary),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    l.review_submittedBy(
                      disputeMemberName(l, ref.watch(sharedMetaProvider(project.id))?.names ?? const {}, ref.watch(currentUidProvider), who),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: theme.colorScheme.primary),
                  ),
                ),
              ],
            ),
          if (item.fixedSinceFlag)
            Row(
              key: ValueKey('review-fixed-${item.id}'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.penLine, size: 14, color: context.tones.success),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    l.review_fixedSinceFlag,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: context.tones.success),
                  ),
                ),
              ],
            ),
          if (item.changedSinceApproval)
            Row(
              key: ValueKey('review-changed-${item.id}'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.penLine, size: 14, color: context.tones.caution),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    l.review_changedShort,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: context.tones.caution),
                  ),
                ),
              ],
            ),
          if (mark?.status == ReviewStatus.aiSuggested)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.sparkles, size: 14, color: context.tones.ai),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    mark!.note.isEmpty ? l.review_aiSuggested : '${l.review_aiSuggested}, ${mark.note}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: context.tones.ai),
                  ),
                ),
                const SizedBox(width: 8),
                _Confidence(key: ValueKey('review-confidence-${item.id}'), score: mark.score),
              ],
            ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ref.watch(openDisputesProvider(project.id))[item.id] case final d?)
            IconButton(
              key: ValueKey('review-dispute-${item.id}'),
              tooltip: l.review_disputed,
              icon: Icon(LucideIcons.split, color: theme.colorScheme.error),
              onPressed: () async {
                final label = await ref.read(labelUseCasesProvider).loadOrCreate(projectId: project.id, dataId: item.id, mode: project.mode);
                if (!context.mounted) return;
                await showDisputeDialog(context, project: project, dispute: d, current: CloudSyncEngine.entryOf(label));
              },
            ),
          if (canApprove)
            IconButton(
              key: ValueKey('review-approve-${item.id}'),
              tooltip: l.review_approve,
              // 확인하면 아이콘이 톡 튀며 바뀝니다
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, anim) => ScaleTransition(
                  scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                  child: child,
                ),
                child: mark?.status == ReviewStatus.approved
                    ? Icon(LucideIcons.badgeCheck, key: const ValueKey('on'), color: context.tones.success)
                    : const Icon(LucideIcons.circleCheck, key: ValueKey('off')),
              ),
              onPressed: onApprove,
            ),
          IconButton(
            tooltip: mark?.status == ReviewStatus.needsFix ? l.review_clear : l.review_markNeedsFix,
            isSelected: mark?.status == ReviewStatus.needsFix,
            icon: const Icon(LucideIcons.flag),
            selectedIcon: Icon(LucideIcons.flag, color: theme.colorScheme.error),
            onPressed: onNeedsFix,
          ),
          if (mark?.status == ReviewStatus.needsFix)
            IconButton(
              key: ValueKey('review-note-${item.id}'),
              tooltip: mark!.note.isEmpty ? l.review_addNote : l.review_editNote,
              icon: const Icon(LucideIcons.notebookPen),
              onPressed: () => editNeedsFixNote(context, ref, project.id, item.id, itemName: item.name),
            ),
        ],
      ),
    );
    if (!swipeActions) return tile;

    // 터치: 오른쪽으로 밀면 확인(다시 밀면 해제), 왼쪽으로 밀면 수정 필요. 줄은 사라지지 않고 제자리로 돌아옵니다.
    Widget bg(Alignment align, IconData icon, String text, Color color) => ColoredBox(
      color: color.withValues(alpha: 0.18),
      child: Align(
        alignment: align,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Text(text, style: theme.textTheme.labelLarge?.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
    final approved = mark?.status == ReviewStatus.approved;
    final flagged = mark?.status == ReviewStatus.needsFix;
    return Dismissible(
      key: ValueKey('swipe-${item.id}'),
      dismissThresholds: const {DismissDirection.startToEnd: 0.3, DismissDirection.endToStart: 0.3},
      background: bg(
        Alignment.centerLeft,
        approved ? LucideIcons.circleX : LucideIcons.badgeCheck,
        approved ? l.review_clear : l.review_approve,
        context.tones.success,
      ),
      secondaryBackground: bg(
        Alignment.centerRight,
        flagged ? LucideIcons.flag : LucideIcons.flag,
        flagged ? l.review_clear : l.review_markNeedsFix,
        theme.colorScheme.error,
      ),
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) {
          if (canApprove) onApprove();
        } else {
          onNeedsFix();
        }
        return false;
      },
      child: tile,
    );
  }
}

/// 항목의 라벨: 클래스 색 점과 함께(라벨링 화면과 같은 색). 잘못 단 것이 눈에 띄게. 목록·격자·미리보기에서 씁니다.
class ReviewLabelText extends StatelessWidget {
  final ReviewItem item;
  final Project project;
  final int maxLines;
  final TextStyle? style;
  const ReviewLabelText({super.key, required this.item, required this.project, this.maxLines = 1, this.style});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (item.counts.isEmpty) {
      return Text(
        context.l10n.review_noLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: (style ?? const TextStyle()).copyWith(color: theme.colorScheme.onSurfaceVariant, fontStyle: FontStyle.italic),
      );
    }
    final instances = ProjectStats.countsInstances(project.mode);
    final warning = StatusColors.of(context).warning;
    return Text.rich(
      key: ValueKey('review-label-${item.id}'),
      TextSpan(
        children: [
          for (final (i, e) in item.counts.entries.indexed) ...[
            if (i > 0) const TextSpan(text: '   '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(right: 5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: project.classes.contains(e.key) ? segmentationColorFor(project.classes.indexOf(e.key)) : warning,
                ),
              ),
            ),
            TextSpan(
              text: instances ? '${e.key} ×${e.value}' : e.key,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
      style: style,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// AI 초벌의 확신: 작은 막대와 숫자. 50% 아래는 주황(먼저 봐야 함). 점수를 내지 않는 AI는 "점수 없음".
class _Confidence extends StatelessWidget {
  final int? score;
  const _Confidence({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall;
    final s = score;
    if (s == null) return Text(l.review_noScore, style: style?.copyWith(color: theme.colorScheme.onSurfaceVariant));
    final color = s < 50 ? context.tones.caution : theme.colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: SizedBox(
            width: 28,
            height: 4,
            child: LinearProgressIndicator(value: s / 100, color: color, backgroundColor: theme.colorScheme.surfaceContainerHighest),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          l.review_confidence(s),
          style: style?.copyWith(color: color, fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
  }
}

// lib/src/features/review/presentation/widgets/review_item_tile.dart
//
// 검수 목록의 항목 한 줄(상태, 검수 표시, 열기).
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

import '../../../label/label.dart';
import '../../../../core/models/data/data_info.dart';
import '../../../../core/models/label/label_model.dart';
import '../../../../core/models/project/project_model.dart';
import '../../../project/project.dart';
import '../../domain/project_stats.dart';
import '../review_mark_button.dart' show showNeedsFixNoteDialog;
import '../../../cloud/cloud.dart';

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
    final notifier = ref.read(projectListProvider.notifier);
    final theme = Theme.of(context);
    final colors = StatusColors.of(context);
    final mark = item.mark;
    // 라벨 없는 항목은 확인할 것이 없음
    final canApprove = ref.watch(canApproveProvider(project.id)) && ProjectStats.canBeApproved(item);
    final statusColor = switch (item.status) {
      LabelStatus.complete => colors.complete,
      LabelStatus.warning => colors.warning,
      LabelStatus.incomplete => colors.incomplete,
    };

    final tile = ListTile(
      onTap: onOpen,
      selected: highlighted,
      selectedTileColor: theme.colorScheme.secondaryContainer.withValues(alpha: 0.6),
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 8),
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
                Icon(Icons.outbox_rounded, size: 14, color: theme.colorScheme.primary),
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
          if (item.changedSinceApproval)
            Row(
              key: ValueKey('review-changed-${item.id}'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.published_with_changes_rounded, size: 14, color: Colors.orange.shade700),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    l.review_changedShort,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.orange.shade800),
                  ),
                ),
              ],
            ),
          if (mark?.status == ReviewStatus.aiSuggested)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.smart_toy_outlined, size: 14, color: theme.colorScheme.tertiary),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    mark!.note.isEmpty ? l.review_aiSuggested : '${l.review_aiSuggested} · ${mark.note}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: theme.colorScheme.tertiary),
                  ),
                ),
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
              icon: Icon(Icons.call_split_rounded, color: theme.colorScheme.error),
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
                    ? Icon(Icons.verified_rounded, key: const ValueKey('on'), color: Colors.green.shade600)
                    : const Icon(Icons.check_circle_outline, key: ValueKey('off')),
              ),
              onPressed: onApprove,
            ),
          IconButton(
            tooltip: mark?.status == ReviewStatus.needsFix ? l.review_clear : l.review_markNeedsFix,
            isSelected: mark?.status == ReviewStatus.needsFix,
            icon: const Icon(Icons.outlined_flag_rounded),
            selectedIcon: Icon(Icons.flag_rounded, color: theme.colorScheme.error),
            onPressed: onNeedsFix,
          ),
          if (mark?.status == ReviewStatus.needsFix)
            IconButton(
              tooltip: l.review_note,
              icon: const Icon(Icons.edit_note_rounded),
              onPressed: () async {
                final note = await showNeedsFixNoteDialog(context, initial: mark!.note);
                if (note != null) await notifier.setReviewMark(project.id, item.id, ReviewMark(ReviewStatus.needsFix, note));
              },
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
        approved ? Icons.remove_done_rounded : Icons.verified_rounded,
        approved ? l.review_clear : l.review_approve,
        Colors.green.shade600,
      ),
      secondaryBackground: bg(
        Alignment.centerRight,
        flagged ? Icons.outlined_flag_rounded : Icons.flag_rounded,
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

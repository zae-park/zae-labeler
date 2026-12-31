// lib/src/features/review/presentation/widgets/review_gallery.dart
//
// 검수 화면의 격자 칸과 미리보기 패널.
// - 격자: 그림을 크게 늘어놓고 라벨(클래스 색)과 검수 표시를 겹쳐, 잘못 단 것을 훑어보기 좋게.
// - 미리보기: 넓은 화면에서 고른 항목을 크게 보여 주고 그 자리에서 확인·수정 필요·열기.
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

import '../../../label/label.dart';
import '../../../../core/models/label/label_model.dart';
import '../../../../core/models/project/project_model.dart';
import '../../domain/project_stats.dart';
import 'review_item_tile.dart' show ReviewLabelText, reviewImageOf;

/// 검수 표시를 작은 배지로(확인됨·수정 필요·AI 제안·확인 뒤 바뀜). 표시가 없으면 null.
Widget? _markBadge(BuildContext context, ReviewItem item, {double size = 16}) {
  final theme = Theme.of(context);
  final (icon, color) = switch (item.mark?.status) {
    ReviewStatus.approved => (Icons.verified_rounded, Colors.green.shade600),
    ReviewStatus.needsFix => (Icons.flag_rounded, theme.colorScheme.error),
    ReviewStatus.aiSuggested => (Icons.smart_toy_outlined, theme.colorScheme.tertiary),
    _ => item.changedSinceApproval ? (Icons.published_with_changes_rounded, Colors.orange.shade700) : (null, null),
  };
  if (icon == null) return null;
  return Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(color: theme.colorScheme.surface, shape: BoxShape.circle),
    child: Icon(icon, size: size, color: color),
  );
}

/// 수정 필요 칸의 오른쪽 위 접힌 모서리. 누르면 메모를 달거나 고칩니다. 메모가 있으면 진하게 칠합니다.
class NoteCorner extends StatelessWidget {
  final String note;
  final VoidCallback? onTap;
  final double size;

  /// 잘라 낸 모서리 자리에 칠할 색(칸의 바탕색)
  final Color? background;
  const NoteCorner({super.key, required this.note, this.onTap, this.size = 36, this.background});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final has = note.isNotEmpty;
    return Tooltip(
      message: has ? note : context.l10n.review_addNote,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(
          size: Size.square(size),
          painter: _FoldPainter(fold: has ? cs.error : Color.lerp(cs.errorContainer, cs.error, 0.35)!, back: background ?? cs.surface, shadow: Colors.black38),
          child: SizedBox.square(
            dimension: size,
            child: Align(
              alignment: const Alignment(-0.45, 0.45),
              child: Icon(has ? Icons.sticky_note_2_rounded : Icons.edit_rounded, size: size * 0.38, color: has ? cs.onError : cs.onErrorContainer),
            ),
          ),
        ),
      ),
    );
  }
}

class _FoldPainter extends CustomPainter {
  final Color fold, back, shadow;
  _FoldPainter({required this.fold, required this.back, required this.shadow});

  @override
  void paint(Canvas canvas, Size s) {
    // 모서리를 잘라 낸 자리(배경색)와, 접혀 내려온 삼각형
    final cut = Path()
      ..moveTo(0, 0)
      ..lineTo(s.width, 0)
      ..lineTo(s.width, s.height)
      ..close();
    canvas.drawPath(cut, Paint()..color = back);
    final flap = Path()
      ..moveTo(0, 0)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawShadow(flap, shadow, 2, false);
    canvas.drawPath(flap, Paint()..color = fold);
  }

  @override
  bool shouldRepaint(_FoldPainter old) => old.fold != fold || old.back != back;
}

Color _statusColor(BuildContext context, LabelStatus s) {
  final c = StatusColors.of(context);
  return switch (s) {
    LabelStatus.complete => c.complete,
    LabelStatus.warning => c.warning,
    LabelStatus.incomplete => c.incomplete,
  };
}

/// 격자의 칸 하나: 라벨을 겹친 그림 + 이름 + 라벨. 고른 칸은 테두리로 표시합니다.
class ReviewGridTile extends StatelessWidget {
  final ReviewItem item;
  final Project project;
  final bool selected;

  /// 확인 버튼을 보여 줄지(확인 권한이 있고 라벨이 있을 때)
  final bool canApprove;
  final VoidCallback onTap;
  final VoidCallback onApprove;

  /// 수정 필요 칸의 메모(접힌 모서리를 누를 때)
  final VoidCallback? onNote;

  const ReviewGridTile({
    super.key,
    required this.item,
    required this.project,
    required this.onTap,
    required this.onApprove,
    this.onNote,
    this.selected = false,
    this.canApprove = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = reviewImageOf(project, item);
    final approved = item.mark?.status == ReviewStatus.approved;
    final flagged = item.mark?.status == ReviewStatus.needsFix;
    final bg = selected
        ? Color.alphaBlend(theme.colorScheme.secondaryContainer.withValues(alpha: 0.6), theme.colorScheme.surface)
        : theme.colorScheme.surfaceContainerLow;
    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant, width: selected ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('review-grid-${item.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: LayoutBuilder(
                  builder: (context, c) => Stack(
                    children: [
                      if (info != null)
                        LabelThumbnail(info: info, label: item.label, classes: project.classes, size: c.maxWidth)
                      else
                        Container(
                          decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
                          alignment: Alignment.center,
                          child: Text('${item.index + 1}', style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                        ),
                      // 라벨 상태: 위쪽 띠
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        child: Container(
                          height: 4,
                          decoration: BoxDecoration(
                            color: _statusColor(context, item.status),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                          ),
                        ),
                      ),
                      // 확인 버튼이 확인 상태를 보여 주면 배지는 겹치지 않게 뺍니다
                      if (flagged)
                        Positioned(
                          top: 0,
                          right: 0,
                          child: NoteCorner(key: ValueKey('review-note-corner-${item.id}'), note: item.mark!.note, onTap: onNote, background: bg),
                        )
                      else if (!(canApprove && approved) ? _markBadge(context, item) : null case final badge?)
                        Positioned(top: 8, right: 6, child: badge),
                      if (canApprove)
                        Positioned(
                          right: 4,
                          bottom: 4,
                          child: Material(
                            color: theme.colorScheme.surface.withValues(alpha: 0.9),
                            shape: const CircleBorder(),
                            child: IconButton(
                              key: ValueKey('review-grid-approve-${item.id}'),
                              visualDensity: VisualDensity.compact,
                              tooltip: approved ? context.l10n.review_clear : context.l10n.review_approve,
                              onPressed: onApprove,
                              icon: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                transitionBuilder: (child, anim) => ScaleTransition(
                                  scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                                  child: child,
                                ),
                                child: approved
                                    ? Icon(Icons.verified_rounded, key: const ValueKey('on'), size: 20, color: Colors.green.shade600)
                                    : const Icon(Icons.check_circle_outline, key: ValueKey('off'), size: 20),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
              ReviewLabelText(item: item, project: project, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// 넓은 화면 오른쪽: 고른 항목을 크게 보여 주고 확인·수정 필요·열기.
class ReviewPreviewPanel extends StatelessWidget {
  final ReviewItem? item;
  final Project project;

  /// 지금 목록에서의 위치(1부터)와 목록 길이
  final int position;
  final int total;
  final bool canApprove;
  final VoidCallback onApprove;
  final VoidCallback onNeedsFix;
  final VoidCallback onOpen;

  /// 수정 필요 항목의 메모 달기·고치기
  final VoidCallback? onNote;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  const ReviewPreviewPanel({
    super.key,
    required this.item,
    required this.project,
    required this.position,
    required this.total,
    required this.canApprove,
    required this.onApprove,
    required this.onNeedsFix,
    required this.onOpen,
    this.onNote,
    this.onPrev,
    this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final item = this.item;
    if (item == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.image_search_rounded, size: 40, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(height: 8),
              Text(
                l.review_previewEmpty,
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }
    final info = reviewImageOf(project, item);
    final mark = item.mark;
    final approved = mark?.status == ReviewStatus.approved;
    final flagged = mark?.status == ReviewStatus.needsFix;
    return ListView(
      key: const Key('review-preview'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
            ),
            Text(l.review_position(position, total), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            IconButton(key: const Key('review-preview-prev'), tooltip: '↑ / K', onPressed: onPrev, icon: const Icon(Icons.keyboard_arrow_up_rounded)),
            IconButton(key: const Key('review-preview-next'), tooltip: '↓ / J', onPressed: onNext, icon: const Icon(Icons.keyboard_arrow_down_rounded)),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, c) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            child: info != null
                ? LabelPreview(key: ValueKey('preview-${item.id}'), info: info, label: item.label, classes: project.classes, size: c.maxWidth)
                : Container(
                    key: ValueKey('preview-none-${item.id}'),
                    height: 160,
                    padding: const EdgeInsets.all(16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
                    child: Text(
                      l.review_noPreview,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        ReviewLabelText(item: item, project: project, maxLines: 4, style: theme.textTheme.bodyLarge),
        if (item.changedSinceApproval) ...[const SizedBox(height: 8), Text(l.review_changedSinceApproval, style: TextStyle(color: Colors.orange.shade800))],
        if (flagged) ...[const SizedBox(height: 10), _NoteCard(note: mark!.note, onTap: onNote)],
        if (mark?.status == ReviewStatus.aiSuggested) ...[
          const SizedBox(height: 8),
          Text(mark!.note.isEmpty ? l.review_aiSuggested : '${l.review_aiSuggested} · ${mark.note}', style: TextStyle(color: theme.colorScheme.tertiary)),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (canApprove)
              approved
                  ? OutlinedButton.icon(
                      key: const Key('review-preview-approve'),
                      onPressed: onApprove,
                      icon: Icon(Icons.verified_rounded, color: Colors.green.shade600),
                      label: Text(l.review_clear),
                    )
                  : FilledButton.icon(
                      key: const Key('review-preview-approve'),
                      onPressed: onApprove,
                      icon: const Icon(Icons.check_rounded),
                      label: Text('${l.review_approve} (A)'),
                    ),
            OutlinedButton.icon(
              key: const Key('review-preview-fix'),
              onPressed: onNeedsFix,
              icon: Icon(flagged ? Icons.flag_rounded : Icons.outlined_flag_rounded, color: flagged ? theme.colorScheme.error : null),
              label: Text(flagged ? l.review_clear : l.review_markNeedsFix),
            ),
            TextButton.icon(
              key: const Key('review-preview-open'),
              onPressed: onOpen,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(l.review_openInLabeling),
            ),
          ],
        ),
      ],
    );
  }
}

/// 미리보기의 메모 카드: 메모가 있으면 붙임쪽지처럼 보여 주고, 없으면 "메모 달기". 누르면 고칩니다.
class _NoteCard extends StatelessWidget {
  final String note;
  final VoidCallback? onTap;
  const _NoteCard({required this.note, this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final has = note.isNotEmpty;
    return Material(
      key: const Key('review-preview-note'),
      color: has ? cs.errorContainer.withValues(alpha: 0.55) : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: has ? BorderSide.none : BorderSide(color: cs.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(has ? Icons.sticky_note_2_rounded : Icons.add_comment_outlined, size: 18, color: has ? cs.onErrorContainer : cs.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: has
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.review_notePeek, style: theme.textTheme.labelSmall?.copyWith(color: cs.onErrorContainer)),
                          const SizedBox(height: 2),
                          Text(note, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onErrorContainer)),
                        ],
                      )
                    : Text(l.review_addNote, style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
              ),
              Icon(Icons.edit_outlined, size: 16, color: has ? cs.onErrorContainer : cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

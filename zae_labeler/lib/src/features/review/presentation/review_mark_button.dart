// lib/src/features/review/presentation/review_mark_button.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../core/models/label/label_fingerprint.dart';
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../cloud/cloud.dart';
import '../../project/project.dart';
import '../application/review_providers.dart';

enum _MarkAction { approve, needsFix, note, clear }

/// 검수 표시 아이콘(색·모양). [changed]: 확인했지만 그 뒤 라벨이 바뀜.
class ReviewMarkIcon extends StatelessWidget {
  final ReviewMark? mark;
  final double? size;
  final bool changed;
  const ReviewMarkIcon({super.key, required this.mark, this.size, this.changed = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (changed) return Icon(Icons.published_with_changes_rounded, size: size, color: Colors.orange.shade700);
    return switch (mark?.status) {
      ReviewStatus.approved => Icon(Icons.verified_rounded, size: size, color: Colors.green.shade600),
      ReviewStatus.needsFix => Icon(Icons.flag_rounded, size: size, color: scheme.error),
      ReviewStatus.aiSuggested => Icon(Icons.smart_toy_outlined, size: size, color: scheme.tertiary),
      null => Icon(Icons.fact_check_outlined, size: size, color: scheme.onSurfaceVariant),
    };
  }
}

/// 수정 필요로 바로 표시하고, 잠깐 "메모 달기"를 보여 줍니다(메모는 선택).
/// 메모를 다는 사이에 표시가 바뀌었으면(지웠거나 확인함) 메모를 저장하지 않습니다.
Future<void> flagNeedsFix(BuildContext context, WidgetRef ref, String projectId, String itemId) async {
  final l = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final wide = MediaQuery.sizeOf(context).width >= 600;
  await ref.read(projectListProvider.notifier).setReviewMark(projectId, itemId, const ReviewMark(ReviewStatus.needsFix));
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        key: const Key('review-flag-snack'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        width: wide ? 440 : null,
        content: Text(l.review_flagged),
        action: SnackBarAction(
          key: const Key('review-flag-note'),
          label: l.review_addNote,
          onPressed: () async {
            if (!context.mounted) return;
            await editNeedsFixNote(context, ref, projectId, itemId);
          },
        ),
      ),
    );
}

/// 수정 필요 표시의 메모를 달거나 고칩니다. 지금 수정 필요가 아니면 아무것도 하지 않습니다.
Future<void> editNeedsFixNote(BuildContext context, WidgetRef ref, String projectId, String itemId) async {
  final current = ref.read(projectByIdProvider(projectId))?.review.marks[itemId];
  if (current?.status != ReviewStatus.needsFix) return;
  final note = await showNeedsFixNoteDialog(context, initial: current!.note);
  if (note == null) return;
  final now = ref.read(projectByIdProvider(projectId))?.review.marks[itemId];
  if (now?.status != ReviewStatus.needsFix) return;
  await ref.read(projectListProvider.notifier).setReviewMark(projectId, itemId, ReviewMark(ReviewStatus.needsFix, note));
}

/// "수정 필요" 메모 입력(선택). 취소하면 null.
Future<String?> showNeedsFixNoteDialog(BuildContext context, {String initial = ''}) {
  final controller = TextEditingController(text: initial);
  final l = context.l10n;
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.review_needsFix),
      content: SizedBox(
        width: 400,
        child: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          minLines: 1,
          decoration: InputDecoration(labelText: l.review_note, hintText: l.review_noteHint),
          onSubmitted: (v) => Navigator.pop(context, v.trim()),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.common_cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: Text(l.common_ok)),
      ],
    ),
  );
}

/// 확인 표시(지금 라벨의 지문과 함께). [label]이 없으면 저장할 때 기기의 라벨로 채웁니다.
ReviewMark approvalFor(LabelModel? label) => ReviewMark.approved(label == null ? '' : labelFingerprint(label));

/// 같은 표시를 다시 누르면 지우는 토글. 단축키(A / F)에서 씁니다.
/// [label]: 지금 화면의 라벨(확인 뒤 바뀌었는지 판단·확인 지문). 확인할 권한이 없으면 확인은 하지 않습니다.
Future<void> toggleReviewMark(ProviderContainer container, String projectId, String itemId, ReviewStatus status, {LabelModel? label}) async {
  if (itemId.isEmpty) return;
  if (status == ReviewStatus.approved && !container.read(canApproveProvider(projectId))) return;
  // 라벨 없는 항목은 확인하지 않음(이미 확인한 것을 해제하는 것은 됨)
  final labeled = label?.isLabeled ?? true;
  final review = container.read(projectByIdProvider(projectId))?.review;
  final current = label == null ? review?.marks[itemId] : review?.effectiveMark(itemId, label);
  if (status == ReviewStatus.approved && !labeled && current?.status != ReviewStatus.approved) return;
  final next = current?.status == status ? null : (status == ReviewStatus.approved ? approvalFor(label) : ReviewMark(status));
  await container.read(projectListProvider.notifier).setReviewMark(projectId, itemId, next);
}

/// 라벨링 화면 앱바의 검수 버튼: 현재 항목을 확인 / 수정 필요(메모) / 표시 지우기.
class ReviewMarkButton extends ConsumerWidget {
  final String projectId;
  final String itemId;

  /// 지금 화면의 라벨. 주면 "확인 뒤 바뀜"을 보여 주고 확인할 때 지문을 함께 남깁니다.
  final LabelModel? label;

  /// 넓은 화면: 아이콘 옆에 "검수"를 함께 씁니다(무슨 버튼인지 보이게).
  final bool showLabel;
  const ReviewMarkButton({super.key, required this.projectId, required this.itemId, this.label, this.showLabel = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final raw = ref.watch(reviewMarkProvider((projectId, itemId)));
    final review = ref.watch(projectByIdProvider(projectId))?.review;
    final changed = label != null && (review?.isChangedSinceApproval(itemId, label) ?? false);
    final mark = changed ? null : raw;
    final canApprove = ref.watch(canApproveProvider(projectId));
    final notifier = ref.read(projectListProvider.notifier);
    final tooltip = changed
        ? l.review_changedSinceApproval
        : switch (mark?.status) {
            ReviewStatus.approved => l.review_approved,
            ReviewStatus.needsFix => mark!.note.isEmpty ? l.review_needsFix : '${l.review_needsFix}: ${mark.note}',
            ReviewStatus.aiSuggested => mark!.note.isEmpty ? l.review_aiSuggested : '${l.review_aiSuggested} (${mark.note})',
            null => l.review_markTooltip,
          };
    return PopupMenuButton<_MarkAction>(
      key: const Key('review-mark-button'),
      tooltip: tooltip,
      enabled: itemId.isNotEmpty,
      icon: showLabel ? null : ReviewMarkIcon(mark: mark, changed: changed),
      child: showLabel
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ReviewMarkIcon(mark: mark, changed: changed, size: 20),
                  const SizedBox(width: 6),
                  Text(l.review_reviewFilter, style: Theme.of(context).textTheme.labelLarge),
                ],
              ),
            )
          : null,
      onSelected: (a) async {
        switch (a) {
          case _MarkAction.approve:
            await notifier.setReviewMark(projectId, itemId, approvalFor(label));
          case _MarkAction.needsFix:
            if (context.mounted) await flagNeedsFix(context, ref, projectId, itemId);
          case _MarkAction.note:
            if (context.mounted) await editNeedsFixNote(context, ref, projectId, itemId);
          case _MarkAction.clear:
            await notifier.setReviewMark(projectId, itemId, null);
        }
      },
      itemBuilder: (_) => [
        if (canApprove)
          PopupMenuItem(
            value: _MarkAction.approve,
            // 라벨이 없으면 확인할 것이 없음
            enabled: label?.isLabeled ?? true,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const ReviewMarkIcon(mark: ReviewMark.approved()),
              title: Text(l.review_approve),
              trailing: const Text('A'),
            ),
          ),
        if (raw?.status == ReviewStatus.needsFix)
          PopupMenuItem(
            key: const Key('review-note-menu'),
            value: _MarkAction.note,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.edit_note_rounded),
              title: Text(raw!.note.isEmpty ? l.review_addNote : l.review_editNote),
            ),
          )
        else
          PopupMenuItem(
            value: _MarkAction.needsFix,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const ReviewMarkIcon(mark: ReviewMark(ReviewStatus.needsFix)),
              title: Text(l.review_markNeedsFix),
              trailing: const Text('F'),
            ),
          ),
        if (raw != null)
          PopupMenuItem(
            value: _MarkAction.clear,
            child: ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.close_rounded), title: Text(l.review_clear)),
          ),
      ],
    );
  }
}

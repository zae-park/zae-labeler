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

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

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
    if (changed) return Icon(LucideIcons.penLine, size: size, color: context.tones.caution);
    return switch (mark?.status) {
      ReviewStatus.approved => Icon(LucideIcons.badgeCheck, size: size, color: context.tones.success),
      ReviewStatus.needsFix => Icon(LucideIcons.flag, size: size, color: scheme.error),
      ReviewStatus.aiSuggested => Icon(LucideIcons.sparkles, size: size, color: context.tones.ai),
      null => Icon(LucideIcons.clipboardCheck, size: size, color: scheme.onSurfaceVariant),
    };
  }
}

/// 수정 필요로 바로 표시합니다(메모는 따로: 메모 버튼·격자 칸의 접힌 모서리·미리보기의 메모 카드).
/// 검수 권한이 없는 작업자는 하지 않습니다(승인과 수정 요청은 검수자의 일).
Future<void> flagNeedsFix(BuildContext context, WidgetRef ref, String projectId, String itemId) async {
  if (!ref.read(canApproveProvider(projectId))) return;
  await ref.read(projectListProvider.notifier).setReviewMark(projectId, itemId, const ReviewMark(ReviewStatus.needsFix));
}

/// 수정 필요 표시의 메모를 달거나 고칩니다. 지금 수정 필요가 아니면 아무것도 하지 않습니다.
/// 메모를 쓰는 사이에 표시가 바뀌었으면(지웠거나 확인함) 저장하지 않습니다.
Future<void> editNeedsFixNote(BuildContext context, WidgetRef ref, String projectId, String itemId, {String? itemName}) async {
  final current = ref.read(projectByIdProvider(projectId))?.review.marks[itemId];
  if (current?.status != ReviewStatus.needsFix || !ref.read(canApproveProvider(projectId))) return;
  final note = await showNeedsFixNoteDialog(context, initial: current!.note, itemName: itemName);
  if (note == null) return;
  final now = ref.read(projectByIdProvider(projectId))?.review.marks[itemId];
  if (now?.status != ReviewStatus.needsFix) return;
  // 메모만 바꿉니다(표시할 때의 라벨 지문은 그대로: 그 뒤에 고쳤는지 알 수 있게)
  await ref.read(projectListProvider.notifier).setReviewMark(projectId, itemId, now!.withNote(note));
}

/// 수정 요청 메모(선택). 넓은 화면은 가운데 창, 휴대폰은 아래에서 올라오는 시트.
/// 저장하면 메모(지우면 ''), 닫으면 null.
Future<String?> showNeedsFixNoteDialog(BuildContext context, {String initial = '', String? itemName}) {
  final body = _NeedsFixNoteForm(initial: initial, itemName: itemName);
  if (MediaQuery.sizeOf(context).width < 600) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: body,
      ),
    );
  }
  return showDialog<String>(
    context: context,
    builder: (context) => Dialog(
      key: const Key('needs-fix-note-dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: body),
    ),
  );
}

class _NeedsFixNoteForm extends StatefulWidget {
  final String initial;
  final String? itemName;
  const _NeedsFixNoteForm({required this.initial, this.itemName});

  @override
  State<_NeedsFixNoteForm> createState() => _NeedsFixNoteFormState();
}

class _NeedsFixNoteFormState extends State<_NeedsFixNoteForm> {
  static const maxLength = 300;
  late final _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// 자주 쓰는 사유를 메모 끝에 붙입니다(이미 있으면 그대로).
  void _addReason(String r) {
    final t = _c.text.trim();
    if (t.split(RegExp(r'[,\n]')).map((s) => s.trim()).contains(r)) return;
    final next = t.isEmpty ? r : '$t, $r';
    _c.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final reasons = [l.review_reasonClass, l.review_reasonBounds, l.review_reasonMissing, l.review_reasonExtra, l.review_reasonUnclear];
    void save() => Navigator.pop(context, _c.text.trim());
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: cs.errorContainer,
                child: Icon(LucideIcons.flag, size: 20, color: cs.onErrorContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.review_noteTitle, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    if (widget.itemName case final n? when n.isNotEmpty)
                      Text(
                        n,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (i, r) in reasons.indexed)
                ActionChip(key: ValueKey('needs-fix-reason-$i'), label: Text(r), visualDensity: VisualDensity.compact, onPressed: () => _addReason(r)),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('needs-fix-note-field'),
            controller: _c,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            maxLength: maxLength,
            textInputAction: TextInputAction.newline,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: l.review_noteHint,
              filled: true,
              fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (widget.initial.isNotEmpty)
                TextButton(
                  key: const Key('needs-fix-note-delete'),
                  style: TextButton.styleFrom(foregroundColor: cs.error),
                  onPressed: () => Navigator.pop(context, ''),
                  child: Text(l.review_noteDelete),
                ),
              const Spacer(),
              TextButton(onPressed: () => Navigator.pop(context), child: Text(l.common_cancel)),
              const SizedBox(width: 8),
              FilledButton(key: const Key('needs-fix-note-save'), onPressed: save, child: Text(l.common_save)),
            ],
          ),
        ],
      ),
    );
  }
}

/// 확인 표시(지금 라벨의 지문과 함께). [label]이 없으면 저장할 때 기기의 라벨로 채웁니다.
ReviewMark approvalFor(LabelModel? label) => ReviewMark.approved(label == null ? '' : labelFingerprint(label));

/// 같은 표시를 다시 누르면 지우는 토글. 단축키(A / F)에서 씁니다.
/// [label]: 지금 화면의 라벨(확인 뒤 바뀌었는지 판단·확인 지문). 확인할 권한이 없으면 확인은 하지 않습니다.
Future<void> toggleReviewMark(ProviderContainer container, String projectId, String itemId, ReviewStatus status, {LabelModel? label}) async {
  if (itemId.isEmpty) return;
  // 승인과 수정 요청은 검수자만(작업자가 검수자의 표시를 지우거나 바꾸지 않게)
  if (!container.read(canApproveProvider(projectId))) return;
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
      // 작업자는 AI 초벌 표시만 지울 수 있고, 나머지는 상태를 보기만 합니다.
      enabled: itemId.isNotEmpty && (canApprove || raw?.status == ReviewStatus.aiSuggested),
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
        if (canApprove && raw?.status == ReviewStatus.needsFix)
          PopupMenuItem(
            key: const Key('review-note-menu'),
            value: _MarkAction.note,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.notebookPen),
              title: Text(raw!.note.isEmpty ? l.review_addNote : l.review_editNote),
            ),
          )
        else if (canApprove)
          PopupMenuItem(
            value: _MarkAction.needsFix,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const ReviewMarkIcon(mark: ReviewMark(ReviewStatus.needsFix)),
              title: Text(l.review_markNeedsFix),
              trailing: const Text('F'),
            ),
          ),
        if (raw != null && (canApprove || raw.status == ReviewStatus.aiSuggested))
          PopupMenuItem(
            value: _MarkAction.clear,
            child: ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(LucideIcons.x), title: Text(l.review_clear)),
          ),
      ],
    );
  }
}

// lib/src/features/cloud/presentation/submit_sheet.dart
//
// 검수에 제출: 라벨은 있지만 아직 지금 내용으로 내지 않은 내 항목을 모두 골라 둔 목록. 빼고 싶은 것만 해제합니다.
// 문제가 있는 라벨(경고)과 사람이 확인하지 않은 AI 초벌은 처음에 빼 둡니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../core/logic/cross_pairing.dart';
import '../../../core/logic/label_validator.dart';
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../../infra/repositories/repository_providers.dart';
import '../application/collab_providers.dart';
import '../application/label_submissions.dart';
import '../../project/project.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 항목 id → 보여 줄 이름(교차 분류는 "가 ↔ 나")
Map<String, String> submitItemNames(Project project) {
  final names = {for (final d in project.dataInfos) d.id: d.fileName};
  if (project.mode != LabelingMode.crossClassification) return names;
  return {for (final p in generateCrossPairs(names.keys.toList())) p.pairId: '${names[p.sourceId]} ↔ ${names[p.targetId]}'};
}

/// 제출 화면을 엽니다. 낸 수를 돌려줍니다(닫으면 0).
/// [onlyId]를 주면 그 항목만 고른 채로 엽니다(라벨링 화면의 "이 항목 제출").
Future<int> showSubmitSheet(BuildContext context, Project project, {String? onlyId}) async =>
    await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 600),
      builder: (_) => _SubmitSheet(project: project, onlyId: onlyId),
    ) ??
    0;

class _SubmitSheet extends ConsumerStatefulWidget {
  final Project project;
  final String? onlyId;
  const _SubmitSheet({required this.project, this.onlyId});

  @override
  ConsumerState<_SubmitSheet> createState() => _SubmitSheetState();
}

class _SubmitSheetState extends ConsumerState<_SubmitSheet> {
  List<SubmitCandidate>? _items;
  final Set<String> _picked = {};
  late final Map<String, String> _names = submitItemNames(widget.project);

  /// AI 초벌을 손대지 않은 항목(그대로 내면 사람 확인 없이 AI 답이 나감)
  Set<String> _drafts = const {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = widget.project;
    final labels = await ref.read(labelRepositoryProvider).loadLabelMap(p.id);
    if (!mounted) return;
    final items = ref.read(submissionServiceProvider).candidates(p.id, labels, hasWarning: (m) => LabelValidator.getStatus(p, m) == LabelStatus.warning)
      ..sort((a, b) => (_names[a.id] ?? a.id).compareTo(_names[b.id] ?? b.id));
    final review = ref.read(projectListProvider).value?.where((x) => x.id == p.id).firstOrNull?.review ?? p.review;
    setState(() {
      _items = items;
      _drafts = {
        for (final c in items)
          if (review[c.id] case final m? when m.status == ReviewStatus.aiSuggested && !m.edited) c.id,
      };
      _picked
        ..clear()
        ..addAll([
          for (final c in items)
            if (widget.onlyId == null ? !c.warning && !_drafts.contains(c.id) : c.id == widget.onlyId) c.id,
        ]);
    });
  }

  Future<void> _submit() async {
    final l = context.l10n;
    final items = _items ?? const [];
    setState(() => _busy = true);
    try {
      final n = await ref.read(submissionServiceProvider).submit(widget.project.id, {
        for (final c in items)
          if (_picked.contains(c.id)) c.id: c.label,
      });
      if (!mounted) return;
      GlobalAlertManager.show(context, l.submit_done(n), type: AlertType.success);
      Navigator.of(context).pop(n);
    } catch (e) {
      debugPrint('⚠️ [Submit] 제출 실패: $e');
      if (!mounted) return;
      setState(() => _busy = false);
      GlobalAlertManager.show(context, l.submit_failed, type: AlertType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final items = _items;
    final all = items != null && items.isNotEmpty && _picked.length == items.length;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          key: const Key('submit-sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.submit_title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(l.submit_hint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 12),
            if (items == null)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(key: const Key('submit-none'), child: Text(l.submit_none)),
              )
            else ...[
              CheckboxListTile(
                key: const Key('submit-all'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: all ? true : (_picked.isEmpty ? false : null),
                tristate: true,
                title: Text(l.submit_selectAll),
                onChanged: _busy
                    ? null
                    : (_) => setState(() {
                        if (all) {
                          _picked.clear();
                        } else {
                          _picked.addAll(items.map((c) => c.id));
                        }
                      }),
              ),
              const Divider(height: 1),
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.5),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final c = items[i];
                      final draft = _drafts.contains(c.id);
                      final sub = [if (c.warning) l.submit_warning, if (draft) l.submit_aiDraft, if (c.resubmit) l.submit_resubmit];
                      return CheckboxListTile(
                        key: ValueKey('submit-item-${c.id}'),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _picked.contains(c.id),
                        title: Text(_names[c.id] ?? c.id, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: sub.isEmpty ? null : Text(sub.join(', '), style: TextStyle(color: c.warning ? theme.colorScheme.error : null)),
                        secondary: c.warning
                            ? Icon(LucideIcons.triangleAlert, color: theme.colorScheme.error, size: 20)
                            : draft
                            ? Icon(LucideIcons.sparkles, color: theme.colorScheme.tertiary, size: 20)
                            : null,
                        onChanged: _busy ? null : (v) => setState(() => v == true ? _picked.add(c.id) : _picked.remove(c.id)),
                      );
                    },
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                key: const Key('submit-confirm'),
                onPressed: _busy || _picked.isEmpty ? null : _submit,
                icon: _busy ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(LucideIcons.sendHorizontal),
                label: Text(l.submit_button(_picked.length)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 라벨링 화면 머리말의 제출 버튼(공동 작업에서 라벨을 쓸 수 있는 멤버에게만).
/// 아이콘으로 지금 항목이 제출됐는지(초록)·낸 뒤 고쳤는지(주황) 보여 주고, 누르면 이 항목 제출·여러 항목 제출·제출 취소를 고릅니다.
class SubmitButton extends ConsumerWidget {
  final Project project;
  final String itemId;
  final LabelModel? label;

  /// 넓은 화면: 아이콘 옆에 "제출"을 함께 씁니다.
  final bool showLabel;
  const SubmitButton({super.key, required this.project, required this.itemId, this.label, this.showLabel = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(needsSubmitProvider(project.id))) return const SizedBox.shrink();
    final l = context.l10n;
    final me = ref.watch(currentUidProvider);
    final subs = ref.watch(projectSubmissionsProvider(project.id));
    final submitted = me != null && subs.submittedBy(me, itemId, label);
    final changed = me != null && subs.changedSinceSubmit(me, itemId, label);
    final labeled = label?.isLabeled ?? false;
    final scheme = Theme.of(context).colorScheme;
    final (icon, color, tip) = submitted
        ? (LucideIcons.sendHorizontal, context.tones.success, l.submit_submitted)
        : changed
        ? (LucideIcons.sendHorizontal, context.tones.caution, l.submit_resubmit)
        : (LucideIcons.sendHorizontal, scheme.onSurfaceVariant, l.submit_action);
    return PopupMenuButton<String>(
      key: const Key('submit-button'),
      tooltip: tip,
      icon: showLabel ? null : Icon(icon, color: color),
      child: showLabel
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: color, size: 20),
                  const SizedBox(width: 6),
                  Text(l.submit_action, style: Theme.of(context).textTheme.labelLarge),
                ],
              ),
            )
          : null,
      onSelected: (v) async {
        switch (v) {
          case 'one':
            await showSubmitSheet(context, project, onlyId: itemId);
          case 'many':
            await showSubmitSheet(context, project);
          case 'withdraw':
            try {
              await ref.read(submissionServiceProvider).withdraw(project.id, [itemId]);
            } catch (e) {
              if (context.mounted) GlobalAlertManager.show(context, l.submit_failed, type: AlertType.error);
            }
        }
      },
      itemBuilder: (_) => [
        if (labeled && !submitted) PopupMenuItem(key: const Key('submit-one'), value: 'one', child: Text(l.submit_current)),
        PopupMenuItem(key: const Key('submit-many'), value: 'many', child: Text('${l.submit_title}…')),
        if (submitted || changed) PopupMenuItem(key: const Key('submit-withdraw'), value: 'withdraw', child: Text(l.submit_withdraw)),
      ],
    );
  }
}

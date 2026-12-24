// lib/src/features/label/ui/widgets/dispute_banner.dart
//
// 공동 작업 의견 불일치 알림(라벨링 화면 위).
// - 검수 대기: 누구와 의견이 갈렸는지 보여 주고, 서버에 먼저 올라간 값이 유지됨을 알립니다.
//   소유자·검수자는 "비교하고 확정"으로 후보를 골라 확정합니다(직접 고친 지금 값으로도 가능).
// - 확정됨: 누가 무엇으로 확정했는지(메모 포함) 한 번 보여 주고, "확인"을 누르면 이 기기에서 닫습니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../cloud/collab/collab_providers.dart';
import '../../../cloud/collab/label_dispute.dart';
import '../../../cloud/collab/label_disputes.dart';
import '../../../cloud/ui/dispute_dialog.dart';
import '../../../cloud/sync/cloud_sync_engine.dart';
import '../../view_models/labeling_view_model.dart';

class DisputeBanner extends ConsumerWidget {
  final LabelingViewModel vm;
  const DisputeBanner({super.key, required this.vm});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final disputes = ref.watch(projectDisputesProvider(vm.project.id));
    if (disputes.isEmpty) return const SizedBox.shrink();
    final seen = ref.watch(seenDisputesProvider);
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final d = vm.isEmpty ? null : disputes[vm.currentItemId];
        if (d == null || d.agreedCheck || (d.resolved && seen.contains(SeenDisputes.keyOf(vm.project.id, d)))) return const SizedBox.shrink();
        return _Banner(vm: vm, dispute: d);
      },
    );
  }
}

class _Banner extends ConsumerWidget {
  final LabelingViewModel vm;
  final LabelDispute dispute;
  const _Banner({required this.vm, required this.dispute});

  Future<void> _open(BuildContext context) {
    final m = vm.currentLabel;
    return showDisputeDialog(
      context,
      project: vm.project,
      dispute: dispute,
      current: m == null ? null : CloudSyncEngine.entryOf(m),
      save: (model) => vm.replaceLabel(dispute.itemId, model),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final d = dispute;
    final meta = ref.watch(sharedMetaProvider(vm.project.id));
    final me = ref.watch(currentUidProvider);
    final names = meta?.names ?? const <String, String>{};
    final canResolve = meta?.roleOf(me)?.canResolve ?? false;
    final others = {
      for (final e in d.ordered)
        if (e.key != me) disputeMemberName(l, names, me, e.key),
    }.toList();

    final open = d.open;
    final bg = open ? cs.errorContainer : cs.secondaryContainer;
    final fg = open ? cs.onErrorContainer : cs.onSecondaryContainer;
    final title = open
        ? (d.kind == DisputeKind.check ? l.dispute_checkOpenBody : l.dispute_openBody)(others.isEmpty ? l.dispute_someone : others.join(', '))
        : l.dispute_resolvedBy(disputeMemberName(l, names, me, d.resolvedBy ?? ''));
    final detail = open
        ? l.dispute_serverKept
        : [
            if (d.chosen != null) d.chosen == LabelDispute.custom ? l.dispute_choseCustom : l.dispute_chose(disputeMemberName(l, names, me, d.chosen!)),
            if (d.note.isNotEmpty) l.dispute_note(d.note),
          ].join(' · ');

    return Material(
      key: Key(open ? 'dispute-banner' : 'dispute-resolved-banner'),
      color: bg,
      elevation: 2,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(open ? Icons.call_split_rounded : Icons.gavel_rounded, size: 20, color: fg),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(color: fg, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            if (detail.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 28, top: 2),
                child: Text(detail, style: theme.textTheme.bodySmall?.copyWith(color: fg)),
              ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 4,
              children: [
                if (open)
                  TextButton(
                    key: const Key('dispute-open-dialog'),
                    style: TextButton.styleFrom(foregroundColor: fg),
                    onPressed: () => _open(context),
                    child: Text(canResolve ? l.dispute_review : l.dispute_view),
                  )
                else
                  TextButton(
                    key: const Key('dispute-dismiss'),
                    style: TextButton.styleFrom(foregroundColor: fg),
                    onPressed: () => ref.read(seenDisputesProvider.notifier).dismiss(vm.project.id, d),
                    child: Text(l.dispute_dismiss),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

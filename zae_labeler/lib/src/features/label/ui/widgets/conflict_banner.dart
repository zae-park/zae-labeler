// lib/src/features/label/ui/widgets/conflict_banner.dart
//
// 공동 작업 라벨 충돌 알림(라벨링 화면 위). 지금 항목이 충돌이면 누가 다르게 라벨링했는지 보여 주고
// "내 라벨 유지 / 상대 라벨로"를 고르게 합니다. 고른 라벨은 새 시각으로 저장돼 다른 멤버에게도 퍼집니다.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/common/common_widgets.dart';
import 'package:zae_labeler/common/i18n.dart';

import '../../../collab/collab_providers.dart';
import '../../../collab/label_conflicts.dart';
import '../../../sync/cloud_sync_engine.dart';
import '../../../sync/cloud_sync_provider.dart';
import '../../../sync/label_conflict.dart';
import '../../view_models/labeling_view_model.dart';

/// 충돌 하나를 정리합니다: 고른 쪽 라벨을 지금 시각으로 저장 → 목록에서 지움 → 동기화.
Future<void> resolveConflict(WidgetRef ref, LabelingViewModel vm, LabelConflict c, {required bool keepMine}) async {
  final entry = Map<String, dynamic>.from(keepMine ? c.mine : c.theirs)..['labeled_at'] = DateTime.now().toIso8601String();
  final model = CloudSyncEngine.modelOf(entry, vm.project.mode);
  await vm.replaceLabel(c.dataId, model);
  await ref.read(labelConflictsProvider.notifier).resolve(vm.project.id, c.dataId);
  try {
    unawaited(ref.read(cloudSyncProvider.notifier).syncProject(vm.project.id));
  } catch (_) {
    // 동기화를 쓸 수 없는 환경(테스트 등): 다음 동기화 때 올라갑니다.
  }
}

class ConflictBanner extends ConsumerWidget {
  final LabelingViewModel vm;
  const ConflictBanner({super.key, required this.vm});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conflicts = ref.watch(projectConflictsProvider(vm.project.id));
    if (conflicts.isEmpty) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final c = vm.isEmpty ? null : conflicts[vm.currentItemId];
        if (c == null) return const SizedBox.shrink();
        return _Banner(vm: vm, conflict: c);
      },
    );
  }
}

class _Banner extends ConsumerStatefulWidget {
  final LabelingViewModel vm;
  final LabelConflict conflict;
  const _Banner({required this.vm, required this.conflict});

  @override
  ConsumerState<_Banner> createState() => _BannerState();
}

class _BannerState extends ConsumerState<_Banner> {
  bool _busy = false;

  Future<void> _resolve(bool keepMine) async {
    setState(() => _busy = true);
    try {
      await resolveConflict(ref, widget.vm, widget.conflict, keepMine: keepMine);
      if (mounted) GlobalAlertManager.show(context, context.l10n.conflict_resolved, type: AlertType.success);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final c = widget.conflict;
    final rawName = ref.watch(sharedMetaProvider(widget.vm.project.id))?.names[c.by]?.trim() ?? '';
    final name = rawName.isEmpty ? l.conflict_someone : rawName;
    final mine = LabelConflict.preview(c.mine);
    final theirs = LabelConflict.preview(c.theirs);
    return Material(
      key: const Key('conflict-banner'),
      color: cs.errorContainer,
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
                Icon(Icons.call_split_rounded, size: 20, color: cs.onErrorContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.conflict_body(name),
                    style: theme.textTheme.bodyMedium?.copyWith(color: cs.onErrorContainer, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 28, top: 2),
              child: Text(
                [
                  c.mineWon ? l.conflict_showingMine : l.conflict_showingTheirs,
                  if (mine != null && theirs != null) l.conflict_values(mine, theirs),
                ].join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(color: cs.onErrorContainer),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 4,
              children: [
                TextButton(
                  key: const Key('conflict-keep-mine'),
                  style: TextButton.styleFrom(foregroundColor: cs.onErrorContainer),
                  onPressed: _busy ? null : () => _resolve(true),
                  child: Text(l.conflict_keepMine),
                ),
                TextButton(
                  key: const Key('conflict-take-theirs'),
                  style: TextButton.styleFrom(foregroundColor: cs.onErrorContainer),
                  onPressed: _busy ? null : () => _resolve(false),
                  child: Text(l.conflict_takeTheirs),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

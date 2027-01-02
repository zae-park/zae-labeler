// lib/src/features/cloud/presentation/dispute_dialog.dart
//
// 의견 불일치 비교·확정. 후보(멤버별 라벨)를 나란히 보여 주고, 소유자·검수자는 하나를 골라 메모와 함께 확정합니다.
// 직접 고친 값으로 확정하려면 라벨링 화면에서 고친 뒤 "지금 값으로 확정"을 고릅니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../core/models/data/data_info.dart';
import '../../../core/models/label/label_model.dart';
import '../../label/label.dart' show LabelPreview, LabelThumbnail, isImageData;
import '../application/cloud_sync_engine.dart';
import '../../../core/models/project/project_model.dart';
import '../application/collab_providers.dart';
import '../application/dispute_service.dart';
import '../domain/label_dispute.dart';
import '../application/label_disputes.dart';

import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 멤버 이름(나면 "나", 모르면 "다른 멤버")
String disputeMemberName(AppLocalizations l, Map<String, String> names, String? me, String uid) {
  if (uid == me) return l.quality_me;
  final n = names[uid]?.trim() ?? '';
  return n.isEmpty ? l.dispute_someone : n;
}

/// 라벨 한 줄 요약: 단순한 값이면 값, 표시가 여러 개면 개수.
String disputeSummary(AppLocalizations l, Map<String, dynamic> entry) {
  final p = LabelDispute.preview(entry);
  if (p != null) return p;
  final data = entry['label_data'];
  if (data is Map) {
    for (final v in data.values) {
      if (v is List) return l.dispute_marks(v.length);
      if (v is Map && v.isNotEmpty) return l.dispute_marks(v.length);
    }
  }
  return l.dispute_noPreview;
}

/// 그림 위에 표시를 그리는 모드(겹쳐 비교할 수 있음)
bool _isSpatial(LabelingMode m) => switch (m) {
  LabelingMode.boundingBox || LabelingMode.polygon || LabelingMode.keypoint => true,
  LabelingMode.singleClassSegmentation || LabelingMode.multiClassSegmentation => true,
  _ => false,
};

/// 후보마다 쓰는 비교 색(클래스 색과 헷갈리지 않게 뚜렷한 색)
const disputeCandidateColors = [Color(0xFF1E88E5), Color(0xFFF4511E), Color(0xFF8E24AA), Color(0xFF00897B), Color(0xFFFDD835)];

/// 불일치를 보여 주고, 확정하면 true. [current]는 이 기기의 지금 값(동기화 엔트리), [save]는 열린 라벨링 화면에 저장할 때.
Future<bool> showDisputeDialog(
  BuildContext context, {
  required Project project,
  required LabelDispute dispute,
  Map<String, dynamic>? current,
  Future<void> Function(LabelModel model)? save,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => _DisputeDialog(project: project, dispute: dispute, current: current, save: save),
    ) ??
    false;

class _DisputeDialog extends ConsumerStatefulWidget {
  final Project project;
  final LabelDispute dispute;
  final Map<String, dynamic>? current;
  final Future<void> Function(LabelModel model)? save;
  const _DisputeDialog({required this.project, required this.dispute, this.current, this.save});

  @override
  ConsumerState<_DisputeDialog> createState() => _DisputeDialogState();
}

class _DisputeDialogState extends ConsumerState<_DisputeDialog> {
  final _note = TextEditingController();
  bool _busy = false;

  /// 겹쳐 보기에서 끈 후보(uid, 지금 값은 '')
  final _hidden = <String>{};

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _resolve(Map<String, dynamic> pick) async {
    final l = context.l10n;
    final d = ref.read(projectDisputesProvider(widget.project.id))[widget.dispute.itemId] ?? widget.dispute;
    setState(() => _busy = true);
    try {
      await ref
          .read(disputeServiceProvider)
          .resolve(project: widget.project, dispute: d, pick: pick, chosen: DisputeService.chosenFor(d, pick), note: _note.text, save: widget.save);
      if (!mounted) return;
      Navigator.pop(context, true);
      GlobalAlertManager.show(context, l.dispute_resolved, type: AlertType.success);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      GlobalAlertManager.show(context, l.dispute_failed('$e'), type: AlertType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final d = ref.watch(projectDisputesProvider(widget.project.id))[widget.dispute.itemId] ?? widget.dispute;
    final meta = ref.watch(sharedMetaProvider(widget.project.id));
    final me = ref.watch(currentUidProvider);
    final names = meta?.names ?? const <String, String>{};
    final canResolve = d.open && (meta?.roleOf(me)?.canResolve ?? false);
    final muted = theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    final cur = widget.current;
    final curChosen = cur == null ? null : DisputeService.chosenFor(d, cur);

    // 이미지 항목이면 그림으로 보여 줍니다. 그림 위 표시(상자·다각형·점·칠한 칸)는 사람마다 다른 색으로 겹쳐 비교.
    final project = widget.project;
    final DataInfo? info = project.mode == LabelingMode.crossClassification
        ? null
        : project.dataInfos.where((x) => x.id == d.itemId && isImageData(x)).firstOrNull;
    final spatial = info != null && _isSpatial(project.mode);
    final showCurrent = cur != null && d.open && curChosen == LabelDispute.custom;
    final people = [
      for (final e in d.ordered) (id: e.key, name: disputeMemberName(l, names, me, e.key), entry: e.value),
      if (showCurrent) (id: '', name: l.dispute_current, entry: cur),
    ];
    final colorOf = {for (final (i, p) in people.indexed) p.id: disputeCandidateColors[i % disputeCandidateColors.length]};
    LabelModel? modelOf(Map<String, dynamic> e) {
      try {
        return CloudSyncEngine.modelOf(e, project.mode);
      } catch (_) {
        return null;
      }
    }

    Widget candidate({
      required Key key,
      required String id,
      required String who,
      required String when,
      required Map<String, dynamic> entry,
      required bool isCurrent,
    }) => Card(
      key: key,
      margin: const EdgeInsets.only(bottom: 8),
      color: isCurrent ? cs.secondaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Row(
          children: [
            if (spatial) ...[
              LabelThumbnail(key: ValueKey('dispute-thumb-$id'), info: info, label: modelOf(entry), classes: project.classes, size: 64),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (spatial) ...[
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(color: colorOf[id], shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(child: Text(who, style: theme.textTheme.titleSmall)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(disputeSummary(l, entry), style: theme.textTheme.bodyMedium, maxLines: 3, overflow: TextOverflow.ellipsis),
                  if (when.isNotEmpty) Text(when, style: muted),
                ],
              ),
            ),
            if (canResolve)
              FilledButton.tonal(onPressed: _busy ? null : () => _resolve(entry), child: Text(isCurrent ? l.dispute_acceptCurrent : l.dispute_pick)),
          ],
        ),
      ),
    );

    String timeOf(Map<String, dynamic> e) {
      final t = DateTime.tryParse('${e['labeled_at']}')?.toLocal();
      return t == null ? '' : '${MaterialLocalizations.of(context).formatShortDate(t)} ${TimeOfDay.fromDateTime(t).format(context)}';
    }

    return AppDialog(
      key: const Key('dispute-dialog'),
      iconData: LucideIcons.arrowRightLeft,
      tone: DialogTone.caution,
      title: Text(l.dispute_title),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (d.resolved)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    [
                      l.dispute_resolvedBy(disputeMemberName(l, names, me, d.resolvedBy ?? '')),
                      if (d.chosen != null)
                        d.chosen == LabelDispute.custom ? l.dispute_choseCustom : l.dispute_chose(disputeMemberName(l, names, me, d.chosen!)),
                      if (d.note.isNotEmpty) l.dispute_note(d.note),
                    ].join('\n'),
                    style: theme.textTheme.bodyMedium,
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(l.dispute_intro, style: muted),
                ),
              if (info != null) ...[
                if (spatial) ...[
                  Text(l.dispute_compare, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(l.dispute_compareHint, style: muted),
                  const SizedBox(height: 8),
                ],
                LayoutBuilder(
                  builder: (context, c) => Center(
                    child: LabelPreview(
                      key: const Key('dispute-compare'),
                      info: info,
                      classes: project.classes,
                      size: c.maxWidth.clamp(0, spatial ? 360 : 200).toDouble(),
                      overlays: [
                        if (spatial)
                          for (final p in people)
                            if (!_hidden.contains(p.id))
                              if (modelOf(p.entry) case final m?) (m, colorOf[p.id]!),
                      ],
                    ),
                  ),
                ),
                if (spatial)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final p in people)
                          FilterChip(
                            key: ValueKey('dispute-toggle-${p.id}'),
                            avatar: CircleAvatar(backgroundColor: colorOf[p.id], radius: 6),
                            label: Text(p.name),
                            selected: !_hidden.contains(p.id),
                            showCheckmark: false,
                            onSelected: (on) => setState(() => on ? _hidden.remove(p.id) : _hidden.add(p.id)),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
              ],
              for (final e in d.ordered)
                candidate(
                  key: ValueKey('dispute-candidate-${e.key}'),
                  id: e.key,
                  who: disputeMemberName(l, names, me, e.key),
                  when: timeOf(e.value),
                  entry: e.value,
                  isCurrent: false,
                ),
              if (showCurrent) candidate(key: const ValueKey('dispute-current'), id: '', who: l.dispute_current, when: '', entry: cur, isCurrent: true),
              if (canResolve) ...[
                const SizedBox(height: 4),
                TextField(
                  key: const Key('dispute-note'),
                  controller: _note,
                  enabled: !_busy,
                  maxLength: 500,
                  decoration: InputDecoration(labelText: l.dispute_noteLabel, helperText: l.dispute_noteHint),
                ),
                const SizedBox(height: 4),
                Text(l.dispute_customHint, style: muted),
              ] else if (d.open)
                Text(l.dispute_onlyResolvers, style: muted),
            ],
          ),
        ),
      ),
      actions: [
        if (canResolve && cur != null && curChosen != LabelDispute.custom)
          TextButton(key: const Key('dispute-accept-current'), onPressed: _busy ? null : () => _resolve(cur), child: Text(l.dispute_acceptCurrent)),
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context, false), child: Text(l.common_close)),
      ],
    );
  }
}

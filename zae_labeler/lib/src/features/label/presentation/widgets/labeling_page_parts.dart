// lib/src/features/label/presentation/widgets/labeling_page_parts.dart
//
// 라벨링 기본 화면의 조각: 첫 사용 팁, 좁은 화면 진행 막대, 작업 머리글, 맞지 않는 데이터 안내, AI 초벌 카드.
import 'package:zae_labeler/src/core/logic/item_stage.dart';
import 'package:zae_labeler/src/shared/ui/widgets/stage_dot.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/widgets/first_use_banner.dart';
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
import 'guide/labeling_guide.dart' show showLabelingGuide;
import 'classification_label_selector.dart' show classColorFor;
import 'quick_menu.dart' show isTouchPlatform;

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 그 라벨링 종류를 처음 쓸 때만 보이는 띠: "사용법 보기"로 안내를 열거나 닫습니다. 둘 중 하나를 하면 다시 보이지 않습니다.
class LabelingFirstUseTip extends ConsumerWidget {
  final LabelKind kind;
  const LabelingFirstUseTip({super.key, required this.kind});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(labelingGuideSeenProvider).contains(kind.name)) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    void seen() => ref.read(labelingGuideSeenProvider.notifier).markSeen(kind.name);
    return FirstUseBanner(
      key: const Key('guide-banner'),
      message: loc.guide_banner(kindLabel(loc, kind)),
      openLabel: loc.guide_open,
      closeTooltip: loc.common_close,
      onOpen: () {
        seen();
        showLabelingGuide(context, kind);
      },
      onClose: seen,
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
      borderRadius: BorderRadius.circular(AppTheme.radiusXs),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${vm.currentIndex + 1} / ${vm.totalCount}', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: vm.completeCount / total),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => LinearProgressIndicator(value: v, minHeight: 4, color: colors.complete, backgroundColor: colors.incomplete),
              ),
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
      LabelStatus.complete => (colors.complete, LucideIcons.circleCheck, l.status_complete),
      LabelStatus.warning => (colors.warning, LucideIcons.circleAlert, l.status_warning),
      LabelStatus.incomplete => (scheme.onSurfaceVariant, LucideIcons.circle, l.status_incomplete),
    };
    // 한 줄: 종류 · (고르는 법) · 상태. 그리기 종류는 도구가 설명하므로 설명은 툴팁으로만 둡니다.
    final inlineHint = t.kind == LabelKind.item || t.kind == LabelKind.pair;
    final header = Container(
      key: const Key('task-header'),
      padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
      decoration: BoxDecoration(color: scheme.primaryContainer.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
      // 윗줄: 종류 이름 + 이 항목의 상태. 아랫줄: 고르는 법(패널 폭을 다 씀)
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ModeIconBox(mode: mode, size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        kindLabel(l, t.kind),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 6),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Container(
                        key: ValueKey(status),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: scheme.surface.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(AppTheme.radiusPill)),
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
                if (inlineHint) ...[
                  const SizedBox(height: 2),
                  Text(
                    hint,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
    // 고르는 법이 이미 글로 보이면 말풍선은 띄우지 않습니다(그리기 종류만 말풍선으로 설명)
    return inlineHint ? header : Tooltip(message: hint, child: header);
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
              if (vm.hasNext) FilledButton.tonalIcon(onPressed: vm.moveNext, icon: const Icon(LucideIcons.skipForward), label: Text(l.navigation_next)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 검수 결과 알림 한 장: 단계 점 + 제목 + (메모) + 설명
class _ReviewBanner extends StatelessWidget {
  final Widget dot;
  final String title;
  final String body;
  final String? note;
  final Color background;
  final Color border;
  final Color foreground;
  const _ReviewBanner({
    super.key,
    required this.dot,
    required this.title,
    required this.body,
    this.note,
    required this.background,
    required this.border,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final memo = note?.trim() ?? '';
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: const EdgeInsets.only(top: 1), child: dot),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: theme.textTheme.titleSmall?.copyWith(color: foreground)),
                if (memo.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '"$memo"',
                    key: const Key('labeling-fix-note'),
                    style: theme.textTheme.bodyMedium?.copyWith(color: foreground),
                  ),
                ],
                const SizedBox(height: 2),
                Text(body, style: theme.textTheme.bodySmall?.copyWith(color: foreground)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 승인한 뒤 라벨이 바뀐 항목: 주황 알림. 이대로 두면 검수자가 다시 확인합니다.
class LabelingChangedBanner extends StatelessWidget {
  const LabelingChangedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final tones = context.tones;
    return _ReviewBanner(
      key: const Key('labeling-changed-banner'),
      dot: const StageDot(stage: ItemStage.approved, changed: true, size: 16, tooltip: false),
      title: l.labeling_changedTitle,
      body: l.labeling_changedBody,
      background: tones.cautionContainer,
      border: tones.caution.withValues(alpha: 0.45),
      foreground: tones.onCautionContainer,
    );
  }
}

/// 검수자가 수정을 요청한 항목: 빨간 알림과 메모. 고쳤으면 "검수를 기다림"으로 바뀝니다.
/// [submit]: 공동 작업의 작업자(고친 뒤 검수에 다시 내야 함).
class LabelingNeedsFixBanner extends StatelessWidget {
  final String note;
  final bool fixed;
  final bool submit;
  const LabelingNeedsFixBanner({super.key, required this.note, required this.fixed, this.submit = false});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    if (fixed) {
      final tones = context.tones;
      return _ReviewBanner(
        key: const Key('labeling-fixed-banner'),
        dot: const StageDot(stage: ItemStage.labeled, size: 16, tooltip: false),
        title: l.labeling_fixedTitle,
        body: submit ? l.labeling_fixedSubmit : l.labeling_fixedBody,
        note: note,
        background: tones.successContainer,
        border: tones.success.withValues(alpha: 0.4),
        foreground: tones.onSuccessContainer,
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return _ReviewBanner(
      key: const Key('labeling-needs-fix-banner'),
      dot: const StageDot(stage: ItemStage.needsFix, size: 16, tooltip: false),
      title: l.labeling_needsFixTitle,
      body: submit ? l.labeling_needsFixSubmit : l.labeling_needsFixBody,
      note: note,
      background: scheme.errorContainer,
      border: scheme.error.withValues(alpha: 0.35),
      foreground: scheme.onErrorContainer,
    );
  }
}

/// AI 초벌(확인 대기) 표시 색
Color aiDraftColor(BuildContext context) => context.tones.ai;

/// 현재 항목이 AI 초벌이면 패널 맨 위에: 누가 초벌했는지, 고쳤는지, 확인하고 다음.
class LabelingAiDraftCard extends ConsumerWidget {
  final LabelingViewModel vm;
  final VoidCallback onConfirm;

  /// 확인 권한이 있는지. 없으면(공동 작업의 작업자) 확인 대신 "다음"과 제출 안내를 보입니다.
  final bool canConfirm;
  const LabelingAiDraftCard({super.key, required this.vm, required this.onConfirm, this.canConfirm = true});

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
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: scheme.tertiary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(LucideIcons.sparkles, size: 18, color: scheme.onTertiaryContainer),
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
                  decoration: BoxDecoration(color: scheme.surface.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(AppTheme.radiusPill)),
                  child: Text(l.labeling_aiDraftEdited, style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            canConfirm ? l.labeling_aiDraftBody : l.labeling_aiDraftBodyWorker,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onTertiaryContainer),
          ),
          const SizedBox(height: 8),
          if (!canConfirm)
            OutlinedButton.icon(
              key: const Key('ai-next'),
              style: OutlinedButton.styleFrom(foregroundColor: scheme.onTertiaryContainer, visualDensity: VisualDensity.compact),
              onPressed: onConfirm,
              icon: const Icon(LucideIcons.arrowRight, size: 18),
              label: Text(isTouchPlatform(context) ? l.labeling_aiNext : '${l.labeling_aiNext} (A)'),
            )
          else
            FilledButton.icon(
              key: const Key('ai-confirm'),
              style: FilledButton.styleFrom(backgroundColor: scheme.tertiary, foregroundColor: scheme.onTertiary, visualDensity: VisualDensity.compact),
              onPressed: onConfirm,
              icon: const Icon(LucideIcons.check, size: 18),
              label: Text(isTouchPlatform(context) ? l.labeling_aiConfirmNext : '${l.labeling_aiConfirmNext} (A)'),
            ),
        ],
      ),
    );
  }
}

/// 방금 고른 라벨을 그림 위에 잠깐 띄웁니다: 튀어나오듯 커졌다가 0.9초 뒤 사라집니다. "동작 줄이기"면 바로 보였다 사라집니다.
class LabelPickToast extends StatefulWidget {
  final LabelingViewModel vm;
  const LabelPickToast({super.key, required this.vm});

  @override
  State<LabelPickToast> createState() => _LabelPickToastState();
}

class _LabelPickToastState extends State<LabelPickToast> {
  LabelPick? _pick;
  bool _visible = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    widget.vm.lastPick.addListener(_onPick);
  }

  @override
  void didUpdateWidget(covariant LabelPickToast old) {
    super.didUpdateWidget(old);
    if (old.vm != widget.vm) {
      old.vm.lastPick.removeListener(_onPick);
      widget.vm.lastPick.addListener(_onPick);
    }
  }

  void _onPick() {
    final p = widget.vm.lastPick.value;
    if (p == null || !mounted) return;
    _timer?.cancel();
    setState(() {
      _pick = p;
      _visible = true;
    });
    _timer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.vm.lastPick.removeListener(_onPick);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _pick;
    if (p == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final color = p.classIndex == null ? theme.colorScheme.primary : classColorFor(p.classIndex!);
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
      child: TweenAnimationBuilder<double>(
        // seq가 바뀔 때마다 처음부터 다시 튀어나옵니다.
        key: ValueKey(p.seq),
        tween: Tween(begin: reduce ? 1 : 0.7, end: 1),
        duration: reduce ? Duration.zero : const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        builder: (context, s, child) => Transform.scale(scale: s, child: child),
        child: Container(
          key: const Key('label-pick-toast'),
          padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            border: Border.all(color: color, width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 12, offset: const Offset(0, 3))],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.circleCheck, size: 18, color: color),
              const SizedBox(width: 6),
              Text(p.text, style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 마지막 항목까지 라벨을 달면(완료 수가 전체에 처음 닿는 순간) 한 번 축하 알림을 띄웁니다.
/// 화면을 열 때 이미 다 되어 있었으면 띄우지 않습니다.
class LabelingCompletionWatcher extends StatefulWidget {
  final LabelingViewModel vm;
  final void Function(BuildContext context) onComplete;
  const LabelingCompletionWatcher({super.key, required this.vm, required this.onComplete});

  @override
  State<LabelingCompletionWatcher> createState() => _LabelingCompletionWatcherState();
}

class _LabelingCompletionWatcherState extends State<LabelingCompletionWatcher> {
  bool? _wasDone;
  int _lastTotal = -1;

  @override
  void initState() {
    super.initState();
    widget.vm.addListener(_check);
    _check();
  }

  @override
  void didUpdateWidget(covariant LabelingCompletionWatcher old) {
    super.didUpdateWidget(old);
    if (old.vm != widget.vm) {
      old.vm.removeListener(_check);
      widget.vm.addListener(_check);
      _wasDone = null;
      _check();
    }
  }

  void _check() {
    final vm = widget.vm;
    final done = vm.totalCount > 0 && vm.completeCount >= vm.totalCount;
    final was = _wasDone;
    // 목록을 처음 읽어 오는 중(항목 수가 바뀜)에는 비교하지 않습니다: 열 때 이미 다 되어 있으면 알리지 않게
    final sameList = vm.totalCount == _lastTotal;
    _wasDone = done;
    _lastTotal = vm.totalCount;
    if (sameList && was == false && done && mounted) widget.onComplete(context);
  }

  @override
  void dispose() {
    widget.vm.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// 현재 항목이 바뀔 때마다 앞뒤 그림을 미리 풀어 그림 캐시에 넣습니다(화면에는 아무것도 그리지 않음).
class NeighborImagePrecache extends StatefulWidget {
  final LabelingViewModel vm;
  final ImageProvider? Function(Object source) providerFor;
  const NeighborImagePrecache({super.key, required this.vm, required this.providerFor});

  @override
  State<NeighborImagePrecache> createState() => _NeighborImagePrecacheState();
}

class _NeighborImagePrecacheState extends State<NeighborImagePrecache> {
  final Set<Object> _done = {};

  @override
  void initState() {
    super.initState();
    widget.vm.addListener(_schedule);
    _schedule();
  }

  @override
  void didUpdateWidget(covariant NeighborImagePrecache old) {
    super.didUpdateWidget(old);
    if (old.vm != widget.vm) {
      old.vm.removeListener(_schedule);
      widget.vm.addListener(_schedule);
      _done.clear();
    }
  }

  void _schedule() => WidgetsBinding.instance.addPostFrameCallback((_) => _precache());

  void _precache() {
    if (!mounted) return;
    for (final source in widget.vm.neighborImageSources()) {
      if (!_done.add(source)) continue;
      // 오래된 기억은 버립니다(같은 소스를 다시 풀어도 그림 캐시가 막아 줌)
      if (_done.length > 16) _done.remove(_done.first);
      final provider = widget.providerFor(source);
      if (provider != null) precacheImage(provider, context, onError: (_, _) {});
    }
  }

  @override
  void dispose() {
    widget.vm.removeListener(_schedule);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

// lib/src/features/project/presentation/widgets/first_steps_card.dart
import 'package:zae_labeler/src/shared/ui/guide/work_cycle_guide.dart' show showWorkCycleGuide;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/core/di/first_steps_provider.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';

import '../../../../core/models/project/project_model.dart';
import '../../../label/label.dart';
import '../../../review/review.dart';
import '../../application/project_providers.dart';

/// 첫 걸음 네 단계의 해 봤는지 여부. 이미 읽어 둔 요약·기록만 씁니다(서버 읽기 없음).
class FirstStepsState {
  final bool created, labeled, reviewed, exported;

  /// 라벨·검수·내보내기를 해 볼 프로젝트(라벨이 있는 것 먼저)
  final Project? target;

  const FirstStepsState({required this.created, required this.labeled, required this.reviewed, required this.exported, this.target});

  List<bool> get done => [created, labeled, reviewed, exported];
  bool get allDone => done.every((d) => d);

  /// 다음에 할 단계(0~3). 다 했으면 null
  int? get next {
    final i = done.indexOf(false);
    return i < 0 ? null : i;
  }
}

FirstStepsState _readState(WidgetRef ref, List<Project> projects) {
  final steps = ref.watch(firstStepsProvider);
  Project? labeled;
  var approved = false;
  for (final p in projects) {
    final s = ref.watch(projectProgressProvider(p.id)).value;
    if (s == null) continue;
    if (s.complete > 0) labeled ??= p;
    if (s.approved > 0) approved = true;
  }
  return FirstStepsState(
    created: projects.isNotEmpty,
    labeled: labeled != null,
    reviewed: steps.contains(FirstStep.review) || approved,
    exported: steps.contains(FirstStep.export),
    target: labeled ?? (projects.isEmpty ? null : projects.first),
  );
}

/// 프로젝트 목록 위 "첫 걸음" 카드: 만들기 → 라벨 → 검수 → 내보내기. 다음 단계에만 "해 보기" 버튼이 있습니다.
/// 다 해 봤거나 닫으면 보이지 않습니다. [inDialog]면(도움말) 늘 보이고 닫기 단추가 없습니다.
class FirstStepsCard extends ConsumerWidget {
  final List<Project> projects;
  final VoidCallback onCreate;
  final bool inDialog;

  const FirstStepsCard({super.key, required this.projects, required this.onCreate, this.inDialog = false});

  Future<void> _run(BuildContext context, WidgetRef ref, int step, Project? target) async {
    if (inDialog) Navigator.pop(context);
    if (step == 0 || target == null) return onCreate();
    switch (step) {
      case 1:
        final r = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            settings: const RouteSettings(name: '/labeling'),
            builder: (_) => LabelingPage(project: target),
          ),
        );
        if (r == true) ref.invalidate(projectSummaryProvider(target.id));
      case 2:
        await Navigator.push(
          context,
          MaterialPageRoute(
            settings: const RouteSettings(name: '/review'),
            builder: (_) => ReviewPage(projectId: target.id),
          ),
        );
        ref.invalidate(projectSummaryProvider(target.id));
      default:
        await showExportDialog(context, target);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = _readState(ref, projects);
    if (!inDialog && (state.allDone || ref.watch(firstStepsProvider).contains(FirstStep.dismissed))) return const SizedBox.shrink();

    final labels = [l.firstSteps_create, l.firstSteps_label, l.firstSteps_review, l.firstSteps_export];
    final hints = [l.firstSteps_createHint, l.firstSteps_labelHint, l.firstSteps_reviewHint, l.firstSteps_exportHint];
    final next = state.next;
    Widget step(int i) => _StepTile(
      key: ValueKey('first-step-$i'),
      index: i,
      label: labels[i],
      hint: hints[i],
      done: state.done[i],
      isNext: next == i,
      goLabel: l.firstSteps_go,
      onGo: () => _run(context, ref, i, state.target),
    );

    final column = Column(children: [for (var i = 0; i < 4; i++) step(i)]);
    // 대화상자는 폭을 재는 IntrinsicWidth 안이라 LayoutBuilder를 쓸 수 없어 늘 세로로
    final body = inDialog
        ? SizedBox(width: 400, child: column)
        : LayoutBuilder(
            builder: (context, c) => c.maxWidth >= 620
                ? Row(
                    children: [
                      for (var i = 0; i < 4; i++) ...[if (i > 0) const SizedBox(width: 16), Expanded(child: step(i))],
                    ],
                  )
                : column,
          );

    if (inDialog) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 400,
            child: Text(state.allDone ? l.firstSteps_allDone : l.firstSteps_body, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
          ),
          const SizedBox(height: 12),
          body,
        ],
      );
    }

    return Card(
      key: const Key('first-steps'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
                  child: Icon(LucideIcons.rocket, size: 20, color: scheme.onPrimaryContainer),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.firstSteps_title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      Text(l.firstSteps_body, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                TextButton.icon(
                  key: const Key('first-steps-cycle'),
                  onPressed: () => showWorkCycleGuide(context),
                  icon: const Icon(LucideIcons.route, size: 18),
                  label: Text(l.firstSteps_cycle),
                ),
                IconButton(
                  key: const Key('first-steps-close'),
                  tooltip: l.common_close,
                  icon: const Icon(LucideIcons.x, size: 20),
                  onPressed: () => ref.read(firstStepsProvider.notifier).mark(FirstStep.dismissed),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Padding(padding: const EdgeInsets.only(right: 10), child: body),
          ],
        ),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  final int index;
  final String label;

  /// 무엇을 왜 하는지 한 줄
  final String hint;
  final bool done, isNext;
  final String goLabel;
  final VoidCallback onGo;

  const _StepTile({
    super.key,
    required this.index,
    required this.label,
    required this.hint,
    required this.done,
    required this.isNext,
    required this.goLabel,
    required this.onGo,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dot = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? scheme.primary : (isNext ? scheme.primaryContainer : Colors.transparent),
        border: done ? null : Border.all(color: isNext ? scheme.primary : scheme.outline, width: 1.5),
      ),
      child: done
          ? Icon(LucideIcons.check, size: 16, color: scheme.onPrimary)
          : Text(
              '${index + 1}',
              style: theme.textTheme.labelMedium?.copyWith(color: isNext ? scheme.primary : scheme.onSurfaceVariant, fontWeight: FontWeight.w700),
            ),
    );
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodyMedium?.copyWith(
        fontWeight: isNext ? FontWeight.w700 : FontWeight.w500,
        color: done ? scheme.onSurfaceVariant : scheme.onSurface,
        decoration: done ? TextDecoration.lineThrough : null,
        decorationColor: scheme.onSurfaceVariant,
      ),
    );
    final go = FilledButton.tonal(
      key: ValueKey('first-step-go-$index'),
      style: FilledButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 12)),
      onPressed: onGo,
      child: Text(goLabel),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          dot,
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                text,
                Text(
                  hint,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (isNext) ...[const SizedBox(width: 8), go],
        ],
      ),
    );
  }
}

/// 도움말: 첫 걸음 단계를 대화상자로 보여 줍니다(카드를 닫았어도). 카드를 목록에 다시 보이게 할 수 있습니다.
Future<void> showFirstStepsDialog(BuildContext context, {required List<Project> projects, required VoidCallback onCreate}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => Consumer(
      builder: (ctx, ref, _) {
        final l = ctx.l10n;
        final dismissed = ref.watch(firstStepsProvider).contains(FirstStep.dismissed);
        return AppDialog(
          title: Text(l.firstSteps_title),
          iconData: LucideIcons.rocket,
          content: FirstStepsCard(projects: projects, onCreate: onCreate, inDialog: true),
          actions: [
            TextButton(key: const Key('first-steps-cycle-dialog'), onPressed: () => showWorkCycleGuide(ctx), child: Text(l.firstSteps_cycle)),
            if (dismissed)
              TextButton(
                key: const Key('first-steps-reopen'),
                onPressed: () => ref.read(firstStepsProvider.notifier).reopen(),
                child: Text(l.firstSteps_showOnList),
              ),
            FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(l.common_close)),
          ],
        );
      },
    ),
  );
}

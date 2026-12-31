// lib/src/features/project/presentation/pages/project_dashboard.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../../core/models/project/project_model.dart';
import '../../../label/label.dart';
import '../../../cloud/cloud.dart';
import '../../../activity/activity.dart';
import '../../application/project_providers.dart';
import '../widgets/mode_icon.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 프로젝트 하나에서 확인할 일.
class TodoAttention {
  final int conflicts;
  final int warnings;
  final bool setupPending;
  const TodoAttention({this.conflicts = 0, this.warnings = 0, this.setupPending = false});

  /// 사이드 메뉴 배지에 세는 수(프로젝트마다 할 일 종류 수)
  int get count => (conflicts > 0 ? 1 : 0) + (warnings > 0 ? 1 : 0) + (setupPending ? 1 : 0);
}

/// 프로젝트별 확인할 일(충돌·경고·공동 작업 설정). 이미 읽어 둔 정보만 씁니다(서버 읽기 없음).
final todoAttentionProvider = Provider.family<TodoAttention, String>((ref, projectId) {
  final shared = ref.watch(sharedMetaProvider(projectId));
  final summary = ref.watch(projectProgressProvider(projectId)).value;
  return TodoAttention(
    conflicts: shared == null ? 0 : ref.watch(openDisputesProvider(projectId)).length,
    warnings: summary?.warning ?? 0,
    setupPending: shared != null && ref.watch(collabSetupProvider.select((s) => s.contains(projectId))),
  );
});

/// 사이드 메뉴 "할 일" 배지 수.
final todoCountProvider = Provider<int>((ref) {
  final projects = ref.watch(projectListProvider).value ?? const <Project>[];
  return projects.fold(0, (n, p) => n + ref.watch(todoAttentionProvider(p.id)).count);
});

/// 프로젝트 목록 위 작업 요약: 가장 최근에 하던 프로젝트 하나(이어서 하기), 확인할 일(있을 때만).
/// 요약 숫자는 목록 머리말 한 줄에 있습니다(같은 숫자를 두 번 보여 주지 않음).
/// 시작한 프로젝트도 확인할 일도 없으면 아무것도 그리지 않습니다.
class ProjectDashboard extends ConsumerWidget {
  final List<Project> projects;

  /// 모든 프로젝트의 최근 활동 화면 열기
  final VoidCallback? onOpenActivity;

  const ProjectDashboard({super.key, required this.projects, this.onOpenActivity});

  Future<void> _openLabeling(BuildContext context, WidgetRef ref, Project p) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '/labeling'),
        builder: (_) => LabelingPage(project: p),
      ),
    );
    if (result == true) ref.invalidate(projectSummaryProvider(p.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final attention = <Widget>[];
    final continuing = <(Project, LabelingSummary, DateTime?)>[];
    for (final p in projects) {
      final a = ref.watch(todoAttentionProvider(p.id));
      if (a.setupPending) {
        attention.add(
          _TodoTile(
            key: ValueKey('todo-setup-${p.id}'),
            project: p,
            icon: LucideIcons.listChecks,
            color: theme.colorScheme.primary,
            text: l.todo_setup,
            onTap: () => showCollabSetupSheet(context, p.id),
          ),
        );
      }
      if (a.conflicts > 0) {
        attention.add(
          _TodoTile(
            key: ValueKey('todo-conflicts-${p.id}'),
            project: p,
            icon: LucideIcons.split,
            color: theme.colorScheme.error,
            text: l.todo_conflicts(a.conflicts),
            onTap: () => _openLabeling(context, ref, p),
          ),
        );
      }
      if (a.warnings > 0) {
        attention.add(
          _TodoTile(
            key: ValueKey('todo-warnings-${p.id}'),
            project: p,
            icon: LucideIcons.triangleAlert,
            color: theme.colorScheme.tertiary,
            text: l.todo_warnings(a.warnings),
            onTap: () => _openLabeling(context, ref, p),
          ),
        );
      }
      final s = ref.watch(projectProgressProvider(p.id)).value;
      if (s == null) continue;
      if (s.total > 0 && s.complete + s.warning > 0 && s.complete < s.total) {
        continuing.add((p, s, ref.watch(projectLastActivityProvider(p.id)).value?.$1));
      }
    }
    // 가장 최근에 작업한 것(기록이 없으면 거의 끝난 것)
    continuing.sort((a, b) {
      final (ta, tb) = (a.$3, b.$3);
      if (ta != null && tb != null && ta != tb) return tb.compareTo(ta);
      if ((ta == null) != (tb == null)) return ta == null ? 1 : -1;
      return b.$2.progress.compareTo(a.$2.progress);
    });

    // 프로젝트가 하나면 바로 아래 카드와 같은 내용이라 "이어서 하기"를 띄우지 않습니다.
    if (projects.length < 2) continuing.clear();
    if (continuing.isEmpty && attention.isEmpty) return const SizedBox.shrink(key: Key('dashboard-hidden'));

    final continueSection = _Section(
      title: l.todo_continue,
      trailing: onOpenActivity == null
          ? null
          : TextButton.icon(
              key: const Key('dashboard-activity'),
              onPressed: onOpenActivity,
              icon: const Icon(LucideIcons.history, size: 18),
              label: Text(l.todo_recent),
            ),
      child: continuing.isEmpty
          ? _EmptyNote(icon: LucideIcons.circleCheckBig, text: l.todo_noContinue)
          : _ContinueCard(
              key: ValueKey('todo-continue-${continuing.first.$1.id}'),
              project: continuing.first.$1,
              summary: continuing.first.$2,
              others: continuing.length - 1,
              onTap: () => _openLabeling(context, ref, continuing.first.$1),
            ),
    );

    final attentionSection = _Section(
      title: l.todo_attention,
      child: Column(
        children: [for (final t in attention) Padding(padding: const EdgeInsets.only(bottom: 8), child: t)],
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 1000 && attention.isNotEmpty && continuing.isNotEmpty;
        return Padding(
          key: const Key('project-dashboard'),
          padding: const EdgeInsets.only(top: 8, bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: continueSection),
                    const SizedBox(width: 24),
                    Expanded(flex: 2, child: attentionSection),
                  ],
                )
              else ...[
                if (attention.isNotEmpty) attentionSection,
                if (continuing.isNotEmpty) continueSection,
              ],
            ],
          ),
        );
      },
    );
  }
}

/// 이어서 할 프로젝트 카드: 아래 목록 카드에 없는 것(마지막 작업·남은 수·오늘 한 수)을 보여 줍니다.
/// 넓으면 한 줄, 좁으면 세로로 쌓습니다.
class _ContinueCard extends ConsumerWidget {
  final Project project;
  final LabelingSummary summary;

  /// 이 밖에 진행 중인 프로젝트 수
  final int others;
  final VoidCallback onTap;
  const _ContinueCard({super.key, required this.project, required this.summary, required this.others, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = project.mode.accentFor(theme.brightness);
    final last = ref.watch(projectLastActivityProvider(project.id)).value;
    final today = ref.watch(todayCompletedProvider(project.id));
    final muted = theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final facts = [
      if (last != null) l.activity_last(relativeTime(l, last.$1)),
      l.todo_remaining(summary.total - summary.complete),
      if (today > 0) l.todo_todayDone(today),
      if (others > 0) l.todo_moreActive(others),
    ].join(' · ');
    final title = Row(
      children: [
        ModeIconBox(mode: project.mode, size: 36),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(project.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
              Text(facts, maxLines: 2, overflow: TextOverflow.ellipsis, style: muted),
            ],
          ),
        ),
      ],
    );
    final progress = Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: summary.progress, minHeight: 6, color: accent, backgroundColor: scheme.surfaceContainerHighest),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '${(summary.progress * 100).floor()}%',
          style: theme.textTheme.titleSmall?.copyWith(color: accent, fontWeight: FontWeight.w700),
        ),
      ],
    );
    final button = FilledButton.icon(onPressed: onTap, icon: const Icon(LucideIcons.play, size: 18), label: Text(l.todo_resume));
    return _Panel(
      accent: accent,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: LayoutBuilder(
        builder: (context, box) => box.maxWidth >= 640
            ? Row(
                children: [
                  Expanded(flex: 5, child: title),
                  const SizedBox(width: 24),
                  Expanded(flex: 3, child: progress),
                  const SizedBox(width: 24),
                  button,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  title,
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: progress),
                      const SizedBox(width: 12),
                      button,
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;
  const _Section({required this.title, required this.child, this.trailing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 36,
            child: Row(
              children: [
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                ),
                ?trailing,
              ],
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

/// 카드 바탕(테두리·둥근 모서리, 선택적으로 위쪽 색 띠와 누르기).
class _Panel extends StatelessWidget {
  final Widget child;
  final Color? accent;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  const _Panel({required this.child, this.accent, this.onTap, this.padding = const EdgeInsets.symmetric(vertical: 4)});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = BorderRadius.circular(AppTheme.radiusLg);
    return Material(
      color: theme.brightness == Brightness.light ? scheme.surfaceContainerLowest : scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Padding(padding: padding, child: child),
            if (accent != null) Positioned(left: 0, right: 0, top: 0, height: 3, child: ColoredBox(color: accent!)),
          ],
        ),
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  final IconData icon;
  final String text;
  const _EmptyNote({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Panel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.outline),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}

class _TodoTile extends StatelessWidget {
  final Project project;
  final IconData icon;
  final Color color;
  final String text;
  final VoidCallback onTap;
  const _TodoTile({super.key, required this.project, required this.icon, required this.color, required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: theme.brightness == Brightness.light ? scheme.surfaceContainerLowest : scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(project.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(LucideIcons.chevronRight, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

// lib/src/features/project/presentation/pages/todo_view.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../../core/models/project/project_model.dart';
import '../../../label/label.dart';
import '../../../cloud/cloud.dart';
import '../../application/project_providers.dart';
import '../widgets/mode_icon.dart';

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
  final summary = ref.watch(projectSummaryProvider(projectId)).value;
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

/// 할 일 탭: 확인할 일(충돌·경고·설정)과 이어서 할 프로젝트(시작했지만 끝나지 않은 것).
class TodoView extends ConsumerWidget {
  final List<Project> projects;
  const TodoView({super.key, required this.projects});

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
    final continuing = <(Project, double, Widget)>[];
    for (final p in projects) {
      final a = ref.watch(todoAttentionProvider(p.id));
      if (a.setupPending) {
        attention.add(
          _TodoTile(
            key: ValueKey('todo-setup-${p.id}'),
            project: p,
            icon: Icons.playlist_add_check_rounded,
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
            icon: Icons.call_split_rounded,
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
            icon: Icons.warning_amber_rounded,
            color: theme.colorScheme.tertiary,
            text: l.todo_warnings(a.warnings),
            onTap: () => _openLabeling(context, ref, p),
          ),
        );
      }
      final s = ref.watch(projectSummaryProvider(p.id)).value;
      if (s != null && s.total > 0 && s.complete + s.warning > 0 && s.complete < s.total) {
        continuing.add((
          p,
          s.progress,
          _TodoTile(
            key: ValueKey('todo-continue-${p.id}'),
            project: p,
            icon: p.mode.icon,
            color: p.mode.accentFor(theme.brightness),
            text: l.projectTile_progress(s.complete, s.total),
            progress: s.progress,
            onTap: () => _openLabeling(context, ref, p),
          ),
        ));
      }
    }
    // 거의 끝난 것부터
    continuing.sort((a, b) => b.$2.compareTo(a.$2));

    if (attention.isEmpty && continuing.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.task_alt_rounded, size: 48, color: theme.colorScheme.outline),
              const SizedBox(height: 12),
              Text(l.todo_empty, key: const Key('todo-empty'), style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Text(
                  l.todo_emptyHint,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget section(String title, List<Widget> tiles) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Text(title, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
        ),
        for (final t in tiles) Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: t),
      ],
    );

    return ListView(
      key: const Key('todo-list'),
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (attention.isNotEmpty) section(l.todo_attention, attention),
                if (continuing.isNotEmpty) section(l.todo_continue, [for (final c in continuing) c.$3]),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TodoTile extends StatelessWidget {
  final Project project;
  final IconData icon;
  final Color color;
  final String text;
  final double? progress;
  final VoidCallback onTap;
  const _TodoTile({super.key, required this.project, required this.icon, required this.color, required this.text, required this.onTap, this.progress});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: theme.brightness == Brightness.light ? scheme.surfaceContainerLowest : scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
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
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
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
                    if (progress != null) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(value: progress, minHeight: 5, color: color, backgroundColor: scheme.surfaceContainerHighest),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

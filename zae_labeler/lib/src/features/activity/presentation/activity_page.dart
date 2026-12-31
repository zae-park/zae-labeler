// lib/src/features/activity/presentation/activity_page.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../core/models/project/project_model.dart';
import '../../review/review.dart';
import '../domain/activity_event.dart';
import '../data/activity_log.dart';
import '../application/activity_providers.dart';
import 'activity_widgets.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 📜 프로젝트 작업 이력: 진행 추이, 작업자별 기여, 날짜별 기록.
class ActivityPage extends ConsumerStatefulWidget {
  final String projectId;

  const ActivityPage({super.key, required this.projectId});

  @override
  ConsumerState<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends ConsumerState<ActivityPage> {
  int _months = 3;
  ActivityActor? _actor;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final project = ref.watch(projectByIdProvider(widget.projectId));
    final history = ref.watch(projectActivityProvider((widget.projectId, _months)));
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.activity_title),
            if (project != null)
              Text(
                project.name,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
          ],
        ),
      ),
      body: switch (history) {
        AsyncValue(:final value?) when project != null => _body(context, project, value),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _body(BuildContext context, Project project, ActivityHistory history) {
    final l = context.l10n;
    final theme = Theme.of(context);

    // 작업자별 기록 수(사람이 많아져도 많이 한 순서로)
    final byActor = <ActivityActor, int>{};
    for (final e in history.events) {
      byActor.update(e.actor, (n) => n + e.count, ifAbsent: () => e.count);
    }
    final actors = byActor.keys.toList()..sort((a, b) => byActor[b]!.compareTo(byActor[a]!));
    final events = _actor == null ? history.events : history.events.where((e) => e.actor == _actor).toList();

    // 날짜별 묶음
    final rows = <Widget>[];
    String? day;
    final today = dayKey(DateTime.now());
    final yesterday = dayKey(DateTime.now().subtract(const Duration(days: 1)));
    for (final e in events) {
      final d = dayKey(e.at);
      if (d != day) {
        day = d;
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              d == today
                  ? l.activity_today
                  : d == yesterday
                  ? l.activity_yesterday
                  : d,
              style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
            ),
          ),
        );
      }
      rows.add(
        ActivityTile(key: ValueKey('activity-${e.id}'), event: e, onTap: e.itemId == null ? null : () => openActivityItem(context, ref, project, e.itemId!)),
      );
    }

    final delta = todayDelta(history.progress);
    final last = history.progress.isEmpty ? null : history.progress.last;
    final header = Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(l.activity_progress, style: theme.textTheme.titleMedium)),
                  if (delta != null && delta != 0)
                    Text(l.activity_todayDelta(delta), style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
                  if (last != null) ...[const SizedBox(width: 12), Text('${last.complete} / ${last.total}', style: theme.textTheme.labelLarge)],
                ],
              ),
              const SizedBox(height: 12),
              ProgressTrendChart(points: history.progress, height: 140),
              if (actors.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(l.activity_people, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      key: const Key('activity-actor-all'),
                      label: Text(l.activity_everyone),
                      selected: _actor == null,
                      onSelected: (_) => setState(() => _actor = null),
                    ),
                    for (final a in actors)
                      ChoiceChip(
                        key: ValueKey('activity-actor-${a.id}'),
                        avatar: Icon(a.isAgent ? LucideIcons.bot : LucideIcons.user, size: 18),
                        label: Text('${actorLabel(l, a)} ${byActor[a]}'),
                        selected: _actor == a,
                        onSelected: (_) => setState(() => _actor = _actor == a ? null : a),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );

    return ListView(
      key: const Key('activity-list'),
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                if (events.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(child: Text(l.activity_empty)),
                  ),
                ...rows,
                if (history.hasMore)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: OutlinedButton(key: const Key('activity-more'), onPressed: () => setState(() => _months += 3), child: Text(l.activity_loadMore)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 검수·통계 화면에 넣는 요약: 진행 추이 + 최근 기록 몇 건 + 전체 보기.
class ActivitySummaryCard extends ConsumerWidget {
  final Project project;

  const ActivitySummaryCard({super.key, required this.project});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final history = ref.watch(projectActivityProvider((project.id, 1))).value ?? ActivityHistory.empty;
    final delta = todayDelta(history.progress);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(l.activity_progress, style: theme.textTheme.titleMedium)),
            if (delta != null && delta != 0) Text(l.activity_todayDelta(delta), style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
          ],
        ),
        const SizedBox(height: 8),
        ProgressTrendChart(points: history.progress, height: 80, maxDays: 30),
        if (history.events.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(l.activity_recent, style: theme.textTheme.titleSmall),
          for (final e in history.events.take(3))
            ActivityTile(event: e, onTap: e.itemId == null ? null : () => openActivityItem(context, ref, project, e.itemId!)),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('open-activity'),
            onPressed: () => openActivityPage(context, project.id),
            icon: const Icon(LucideIcons.chartSpline, size: 18),
            label: Text(l.activity_open),
          ),
        ),
      ],
    );
  }
}

Future<void> openActivityPage(BuildContext context, String projectId) => Navigator.push(
  context,
  MaterialPageRoute(
    settings: const RouteSettings(name: '/activity'),
    builder: (_) => ActivityPage(projectId: projectId),
  ),
);

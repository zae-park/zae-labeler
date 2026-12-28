// lib/src/features/activity/presentation/activity_feed_view.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../core/models/project/project_model.dart';
import '../domain/activity_event.dart';
import '../data/activity_log.dart';
import '../application/activity_providers.dart';
import 'activity_page.dart';
import 'activity_widgets.dart';

/// 활동 탭: 모든 프로젝트의 최근 작업(이번 달·지난달)을 시간순으로 모아 보여 줍니다.
/// 이력은 기기에 저장된 것만 읽습니다(서버 읽기 없음).
class ActivityFeedView extends ConsumerWidget {
  final List<Project> projects;
  const ActivityFeedView({super.key, required this.projects});

  /// 한 번에 보여 줄 최대 기록 수
  static const maxEvents = 300;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    var loading = false;
    final merged = <(Project, ActivityEvent)>[];
    for (final p in projects) {
      final h = ref.watch(projectActivityProvider((p.id, 2)));
      switch (h) {
        case AsyncValue<ActivityHistory>(:final value?):
          merged.addAll([for (final e in value.events) (p, e)]);
        case AsyncLoading():
          loading = true;
        default:
      }
    }
    merged.sort((a, b) => b.$2.at.compareTo(a.$2.at));
    final events = merged.take(maxEvents).toList();

    if (events.isEmpty) {
      return Center(
        child: loading
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.history_rounded, size: 48, color: theme.colorScheme.outline),
                    const SizedBox(height: 12),
                    Text(l.activity_empty, key: const Key('activity-feed-empty'), textAlign: TextAlign.center),
                  ],
                ),
              ),
      );
    }

    final rows = <Widget>[];
    String? day;
    final today = dayKey(DateTime.now());
    final yesterday = dayKey(DateTime.now().subtract(const Duration(days: 1)));
    for (final (p, e) in events) {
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
        ActivityTile(
          key: ValueKey('feed-${p.id}-${e.id}'),
          event: e,
          projectName: p.name,
          onTap: e.itemId == null ? () => openActivityPage(context, p.id) : () => openActivityItem(context, ref, p, e.itemId!),
        ),
      );
    }

    return ListView(
      key: const Key('activity-feed'),
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(l.activityFeed_hint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ),
                ...rows,
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 오늘 늘어난 완료 수(진행 추이의 오늘 기록 − 그 전 기록). 오늘 기록이 없으면 0.
final todayCompletedProvider = Provider.autoDispose.family<int, String>((ref, projectId) {
  final points = ref.watch(projectActivityProvider((projectId, 2))).value?.progress ?? const [];
  if (points.isEmpty || dayKey(points.last.day) != dayKey(DateTime.now())) return 0;
  final before = points.length >= 2 ? points[points.length - 2].complete : 0;
  return (points.last.complete - before).clamp(0, 1 << 30);
});

/// 할 일 탭의 "최근 활동" 미리보기(모든 프로젝트에서 최근 [limit]건).
class RecentActivityList extends ConsumerWidget {
  final List<Project> projects;
  final int limit;
  const RecentActivityList({super.key, required this.projects, this.limit = 6});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final merged = <(Project, ActivityEvent)>[];
    for (final p in projects) {
      final h = ref.watch(projectActivityProvider((p.id, 2))).value;
      if (h != null) merged.addAll([for (final e in h.events.take(limit)) (p, e)]);
    }
    merged.sort((a, b) => b.$2.at.compareTo(a.$2.at));
    if (merged.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Text(l.activity_empty, key: const Key('recent-empty'), style: Theme.of(context).textTheme.bodySmall),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (p, e) in merged.take(limit))
          ActivityTile(
            key: ValueKey('recent-${p.id}-${e.id}'),
            event: e,
            projectName: p.name,
            relative: true,
            onTap: e.itemId == null ? () => openActivityPage(context, p.id) : () => openActivityItem(context, ref, p, e.itemId!),
          ),
      ],
    );
  }
}

/// 모든 프로젝트의 최근 활동 화면을 엽니다.
Future<void> openActivityFeedPage(BuildContext context, List<Project> projects) => Navigator.push(
  context,
  MaterialPageRoute(
    settings: const RouteSettings(name: '/activity'),
    builder: (c) => Scaffold(
      appBar: AppBar(title: Text(c.l10n.nav_activity)),
      body: ActivityFeedView(projects: projects),
    ),
  ),
);

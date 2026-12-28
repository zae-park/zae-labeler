// lib/src/features/activity/presentation/activity_widgets.dart
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../../core/logic/cross_pairing.dart';
import '../../label/label.dart';
import '../../project/project.dart';
import '../domain/activity_event.dart';

/// "방금 / n분 전 / n시간 전 / n일 전 / 날짜"
String relativeTime(AppLocalizations l, DateTime at, {DateTime? now}) {
  final d = (now ?? DateTime.now()).difference(at);
  if (d.inMinutes < 1) return l.activity_justNow;
  if (d.inHours < 1) return l.activity_minutesAgo(d.inMinutes);
  if (d.inDays < 1) return l.activity_hoursAgo(d.inHours);
  if (d.inDays < 7) return l.activity_daysAgo(d.inDays);
  return dayKey(at);
}

String actorLabel(AppLocalizations l, ActivityActor a) {
  if (a.isLocal) return l.activity_me;
  if (a.isAgent) return l.activity_agent;
  return a.name.isNotEmpty ? a.name : l.activity_unknownUser;
}

String eventText(AppLocalizations l, ActivityEvent e) {
  final name = e.itemId != null ? (e.itemName ?? e.itemId!) : l.activity_items(e.count);
  return switch (e.type) {
    ActivityType.labeled => l.activity_labeled(name),
    ActivityType.cleared => l.activity_cleared(name),
    ActivityType.reviewApproved => l.activity_reviewApproved(name),
    ActivityType.reviewNeedsFix => l.activity_reviewNeedsFix(name),
    ActivityType.reviewAiSuggested => l.activity_reviewAiSuggested(name),
    ActivityType.reviewCleared => l.activity_reviewCleared(name),
    ActivityType.predictionsImported => l.activity_predictionsImported(e.count),
    ActivityType.agentLabeled => l.activity_agentLabeled(e.count),
  };
}

IconData eventIcon(ActivityType t) => switch (t) {
  ActivityType.labeled => Icons.edit_outlined,
  ActivityType.cleared => Icons.backspace_outlined,
  ActivityType.reviewApproved => Icons.check_circle_outline,
  ActivityType.reviewNeedsFix => Icons.flag_outlined,
  ActivityType.reviewAiSuggested => Icons.auto_awesome_outlined,
  ActivityType.reviewCleared => Icons.remove_done_outlined,
  ActivityType.predictionsImported => Icons.upload_file_outlined,
  ActivityType.agentLabeled => Icons.smart_toy_outlined,
};

/// 이력의 항목을 라벨링 화면에서 엽니다(그 항목이 아직 있으면).
Future<void> openActivityItem(BuildContext context, WidgetRef ref, Project project, String itemId) async {
  final int index;
  if (project.mode == LabelingMode.crossClassification) {
    index = generateCrossPairs([for (final d in project.dataInfos) d.id]).indexWhere((p) => p.pairId == itemId);
  } else {
    index = project.dataInfos.indexWhere((d) => d.id == itemId);
  }
  if (index < 0) return;
  await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      settings: const RouteSettings(name: '/labeling'),
      builder: (_) => LabelingPage(project: project, initialIndex: index),
    ),
  );
  ref.invalidate(projectSummaryProvider(project.id));
}

/// 오늘 늘어난 완료 수(어제 마지막 기록과 비교). 기록이 하루뿐이면 null.
int? todayDelta(List<ProgressPoint> points, {DateTime? now}) {
  if (points.isEmpty) return null;
  final today = dayKey(now ?? DateTime.now());
  final last = points.last;
  if (dayKey(last.day) != today || points.length < 2) return null;
  return last.complete - points[points.length - 2].complete;
}

/// 📈 날짜별 완료(·경고) 누적 추이.
class ProgressTrendChart extends StatelessWidget {
  final List<ProgressPoint> points;
  final double height;

  /// 최근 며칠까지 보여줄지
  final int maxDays;

  const ProgressTrendChart({super.key, required this.points, this.height = 120, this.maxDays = 60});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = StatusColors.of(context);
    final shown = points.length > maxDays ? points.sublist(points.length - maxDays) : points;
    if (shown.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(l.activity_noProgress, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      );
    }
    final last = shown.last;
    final muted = theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height,
          child: Semantics(
            label: '${l.activity_progress}: ${last.complete}/${last.total}',
            child: CustomPaint(
              key: const Key('progress-trend'),
              painter: _TrendPainter(points: shown, complete: colors.complete, warning: colors.warning, grid: theme.colorScheme.outlineVariant),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Text(dayKey(shown.first.day).substring(5), style: muted),
            const Spacer(),
            if (shown.length > 1) Text(dayKey(last.day).substring(5), style: muted),
          ],
        ),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  final List<ProgressPoint> points;
  final Color complete, warning, grid;

  _TrendPainter({required this.points, required this.complete, required this.warning, required this.grid});

  @override
  void paint(Canvas canvas, Size size) {
    final maxTotal = points.fold<int>(1, (m, p) => math.max(m, p.total));
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final f in [0.0, 0.5, 1.0]) {
      final y = size.height * (1 - f);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    // 하루뿐이면 가운데 점 하나 대신 가로로 이어 그립니다.
    final n = points.length;
    double x(int i) => n == 1 ? (i == 0 ? 0 : size.width) : size.width * i / (n - 1);
    double y(int v) => size.height * (1 - v / maxTotal);
    final series = n == 1 ? [points.first, points.first] : points;

    Path area(int Function(ProgressPoint) value, int Function(ProgressPoint) base) {
      final path = Path()..moveTo(x(0), y(value(series.first)));
      for (var i = 1; i < series.length; i++) {
        path.lineTo(x(i), y(value(series[i])));
      }
      for (var i = series.length - 1; i >= 0; i--) {
        path.lineTo(x(i), y(base(series[i])));
      }
      return path..close();
    }

    // 완료(아래) + 경고(위에 쌓음)
    canvas.drawPath(area((p) => p.complete + p.warning, (p) => p.complete), Paint()..color = warning.withValues(alpha: 0.35));
    canvas.drawPath(area((p) => p.complete, (p) => 0), Paint()..color = complete.withValues(alpha: 0.3));
    final line = Path()..moveTo(x(0), y(series.first.complete));
    for (var i = 1; i < series.length; i++) {
      line.lineTo(x(i), y(series[i].complete));
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = complete
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
    final lastPoint = Offset(x(series.length - 1), y(series.last.complete));
    canvas.drawCircle(lastPoint, 3.5, Paint()..color = complete);
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) => old.points != points || old.complete != complete || old.warning != warning;
}

/// 이력 한 줄.
class ActivityTile extends StatelessWidget {
  final ActivityEvent event;
  final VoidCallback? onTap;

  /// 여러 프로젝트를 모아 볼 때(활동 탭) 앞에 붙일 프로젝트 이름
  final String? projectName;

  /// 시각 대신 "3시간 전"처럼(날짜 묶음 없이 보여 줄 때)
  final bool relative;

  const ActivityTile({super.key, required this.event, this.onTap, this.projectName, this.relative = false});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final time = relative ? relativeTime(l, event.at) : '${event.at.hour.toString().padLeft(2, '0')}:${event.at.minute.toString().padLeft(2, '0')}';
    final detail = (event.detail ?? '').isEmpty ? '' : ' · ${event.detail}';
    return ListTile(
      dense: true,
      onTap: onTap,
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: theme.colorScheme.secondaryContainer,
        child: Icon(eventIcon(event.type), size: 18, color: theme.colorScheme.onSecondaryContainer),
      ),
      title: Text(eventText(l, event), maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${projectName == null ? '' : '$projectName · '}${actorLabel(l, event.actor)} · $time$detail',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: onTap == null ? null : const Icon(Icons.chevron_right_rounded, size: 18),
    );
  }
}

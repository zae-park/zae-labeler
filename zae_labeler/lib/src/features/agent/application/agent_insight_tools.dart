// lib/src/features/agent/application/agent_insight_tools.dart
//
// 에이전트가 프로젝트에 대해 "질문"할 때 쓰는 읽기 전용 도구의 결과(JSON)를 만듭니다.
// - project_status: 진행·검수·클래스 분포·공동 작업 불일치·최근 작업량 + 다음에 할 일
// - get_quality: 공동 작업 품질 지표(멤버별 라벨·확인 비율·일치도·kappa)
// - recent_activity: 최근 작업 이력(날짜별·사람별 합계 + 최근 기록)
// 값만으로 계산하는 순수 함수라 Flutter·Riverpod 없이 테스트합니다. 문장은 에이전트가 읽는 영어입니다.
import '../../../core/codec/label_codec.dart';
import '../../../core/models/project/project_model.dart';
import '../../activity/activity.dart';
import '../../review/review.dart';

/// 다른 클래스보다 크게 적은 클래스로 볼 기준(가장 많은 클래스 항목 수 대비)
const rareClassRatio = 0.25;

String _pct(double v) => '${(v * 100).round()}%';

double? _round(double? v, [int digits = 3]) => v == null ? null : double.parse(v.toStringAsFixed(digits));

/// 이 기간 동안 사람·에이전트가 바꾼 항목 수(라벨·검수 기록의 count 합)
int _changes(Iterable<ActivityEvent> events) => events.fold(0, (s, e) => s + e.count);

String actorName(ActivityActor a, CollabReview? collab) {
  if (a.isAgent) return 'AI agent';
  if (a.isLocal) return 'this device';
  if (collab != null) return collab.nameOf(a.id, meLabel: 'me', unknown: a.name.isEmpty ? 'member' : a.name);
  return a.name.isEmpty ? 'member' : a.name;
}

Map<String, dynamic> projectStatusJson(
  Project p,
  ProjectStats stats, {
  CollabReview? collab,
  SubmissionStatus? submissions,
  List<ActivityEvent> activity = const [],
  required DateTime now,
}) {
  final labeled = stats.complete + stats.warning;
  final known = [
    for (final c in stats.classes)
      if (!c.unknown) c,
  ];
  final maxItems = known.fold(0, (m, c) => c.items > m ? c.items : m);
  final unused = [
    for (final c in known)
      if (c.items == 0) c.name,
  ];
  final rare = [
    for (final c in known)
      if (c.items > 0 && c.items < maxItems * rareClassRatio) c.name,
  ];
  final unknown = [
    for (final c in stats.classes)
      if (c.unknown) c.name,
  ];
  final countsInstances = ProjectStats.countsInstances(p.mode);

  final week = now.subtract(const Duration(days: 7));
  final recent = activity.where((e) => e.at.isAfter(week)).toList();
  final lastAt = activity.isEmpty ? null : activity.map((e) => e.at).reduce((a, b) => a.isAfter(b) ? a : b);

  final steps = <String>[];
  if (stats.needsFix > 0) steps.add('${stats.needsFix} items were sent back by a reviewer with a note (list_items filter "needs_fix").');
  if (collab != null && collab.openDisputes.isNotEmpty) {
    steps.add(
      '${collab.openDisputes.length} items have conflicting labels from different members (list_items filter "disputed"); a reviewer settles them on the Review page.',
    );
  }
  if (submissions != null && submissions.waiting.isNotEmpty) {
    steps.add('${submissions.waiting.length} labels were submitted by members and are waiting for a reviewer (list_items filter "submitted").');
  }
  if (stats.warning > 0) steps.add('${stats.warning} labels have problems such as a class that is no longer in the list (filter "labeled_with_problems").');
  if (stats.aiSuggested > 0) steps.add('${stats.aiSuggested} AI suggestions are waiting for a person to approve (filter "ai_suggested").');
  if (stats.incomplete > 0) {
    steps.add(
      '${stats.incomplete} items are still unlabeled (filter "unlabeled")'
      '${agentSupportsMode(p.mode) ? '; the "label_project" prompt can draft them.' : '.'}',
    );
  }
  if (unused.isNotEmpty && labeled > 0) steps.add('No item uses these classes yet: ${unused.join(', ')}.');
  if (rare.isNotEmpty) steps.add('These classes have far fewer items than the others, which can hurt a model: ${rare.join(', ')}.');
  final unreviewed = stats.labeledUnreviewed - stats.aiSuggested;
  if (unreviewed > 0) steps.add('$unreviewed labeled items have not been reviewed (filter "not_reviewed").');
  if (steps.isEmpty && stats.total > 0) steps.add('Everything is labeled and reviewed. The project is ready to export.');
  if (stats.total == 0) steps.add('The project has no data yet. Add files in the project settings.');

  return {
    'project_id': p.id,
    'name': p.name,
    'mode': p.mode.name,
    'items': stats.total,
    'progress': {
      'labeled': labeled,
      'labeled_with_problems': stats.warning,
      'unlabeled': stats.incomplete,
      'percent_done': stats.total == 0 ? 0 : (stats.complete * 100 / stats.total).round(),
    },
    'review': {'approved': stats.approved, 'needs_fix': stats.needsFix, 'ai_suggested': stats.aiSuggested, 'not_reviewed': unreviewed < 0 ? 0 : unreviewed},
    'classes': [
      for (final c in known) {'class': c.name, 'items': c.items, if (countsInstances) 'marks': c.instances},
    ],
    if (unused.isNotEmpty) 'unused_classes': unused,
    if (rare.isNotEmpty) 'rare_classes': rare,
    if (unknown.isNotEmpty) 'classes_not_in_list': unknown,
    if (stats.hasAiDrafts)
      'ai_drafts': {
        'waiting_for_review': stats.aiSuggested,
        'approved_as_is': stats.aiAsIs,
        'approved_after_correction': stats.aiEdited,
        if (stats.aiAcceptRate case final r?) 'accepted_without_change': _pct(r),
      },
    if (collab != null)
      'team': {
        'members': collab.names.length,
        'open_disputes': collab.openDisputes.length,
        'resolved_disputes': collab.resolvedDisputes.length,
        if (submissions != null)
          'submissions': {
            'submitted': submissions.submitted.length,
            'waiting_for_review': submissions.waiting.length,
            if (submissions.submitted.isNotEmpty) 'by_member': {for (final e in submissions.byUser.entries) collab.nameOf(e.key, meLabel: 'you'): e.value},
            'note': 'A label counts as submitted only while it is unchanged since submission; edited labels must be submitted again.',
          },
        'tip': 'Call get_quality for per-member numbers and agreement.',
      },
    'activity': {
      'changes_last_7_days': _changes(recent),
      if (lastAt != null) 'last_change': lastAt.toUtc().toIso8601String(),
      if (recent.isNotEmpty) 'by_last_7_days': _byActor(recent, collab),
    },
    'next_steps': steps,
  };
}

Map<String, int> _byActor(Iterable<ActivityEvent> events, CollabReview? collab) {
  final out = <String, int>{};
  for (final e in events) {
    final n = actorName(e.actor, collab);
    out[n] = (out[n] ?? 0) + e.count;
  }
  return out;
}

/// 공동 작업 품질 지표. [collab]이 null이면(혼자 쓰는 프로젝트) 안내만.
Map<String, dynamic> qualityJson(Project p, CollabReview? collab) {
  if (collab == null) {
    return {
      'project_id': p.id,
      'team_project': false,
      'note': 'Quality numbers compare the work of team members. This is not a shared project, so use project_status instead.',
    };
  }
  final q = collab.quality;
  if (q == null) {
    return {'project_id': p.id, 'team_project': true, 'note': 'No labels or reviews by team members to measure yet.'};
  }
  return {
    'project_id': p.id,
    'team_project': true,
    'members': [
      for (final m in q.members)
        {
          'name': collab.nameOf(m.uid),
          'labels': m.labels,
          'approved': m.approved,
          'needs_fix': m.needsFix,
          if (m.approvalRate case final r?) 'approval_rate': _pct(r),
          'reviews_given': m.reviewsGiven,
          'disputes': m.conflicts,
          if (_round(m.meanAgreement) case final a?) 'agreement_in_disputes': a,
          if (m.assigned > 0) 'assigned': m.assigned,
          if (m.assigned > 0) 'assigned_done': m.assignedDone,
        },
    ],
    'disputes': {'count': q.conflictCount, if (_round(q.conflictAgreement) case final a?) 'mean_agreement': a},
    if (q.checkCount > 0)
      'double_labeling': {
        'samples': q.checkCount,
        if (_round(q.checkAgreement) case final a?) 'mean_agreement': a,
        if (_round(q.kappa) case final k?) 'cohen_kappa': k,
        if (q.kappa case final k?) 'kappa_meaning': _kappaMeaning(k),
      },
    'how_to_read':
        'Agreement is 0-1 (1 = the same label). Cohen\'s kappa removes chance agreement: below 0.4 weak, 0.4-0.6 moderate, 0.6-0.8 substantial, above 0.8 almost perfect. '
        'A low approval rate or many disputes for one member often means the labeling guide or class names are unclear to them.',
  };
}

String _kappaMeaning(double k) => switch (k) {
  < 0.2 => 'slight',
  < 0.4 => 'fair',
  < 0.6 => 'moderate',
  < 0.8 => 'substantial',
  _ => 'almost perfect',
};

/// 최근 [days]일 작업 이력: 날짜별·사람별·종류별 합계와 최근 기록 [limit]건.
Map<String, dynamic> recentActivityJson(Project p, List<ActivityEvent> events, {required DateTime now, int days = 7, int limit = 30, CollabReview? collab}) {
  final since = now.subtract(Duration(days: days));
  final recent = [
    for (final e in events)
      if (e.at.isAfter(since)) e,
  ]..sort((a, b) => b.at.compareTo(a.at));
  final byDay = <String, int>{};
  final byType = <String, int>{};
  for (final e in recent) {
    final day = e.at.toLocal().toIso8601String().substring(0, 10);
    byDay[day] = (byDay[day] ?? 0) + e.count;
    byType[e.type.name] = (byType[e.type.name] ?? 0) + e.count;
  }
  return {
    'project_id': p.id,
    'days': days,
    'changes': _changes(recent),
    'by_day': byDay,
    'by_person': _byActor(recent, collab),
    'by_kind': byType,
    'latest': [
      for (final e in recent.take(limit))
        {
          'at': e.at.toUtc().toIso8601String(),
          'by': actorName(e.actor, collab),
          'kind': e.type.name,
          if (e.itemName != null) 'item': e.itemName,
          if (e.count > 1) 'count': e.count,
          if (e.detail case final d? when d.isNotEmpty) 'detail': d,
        },
    ],
    if (recent.isEmpty) 'note': 'No changes recorded on this device in the last $days days.',
    'kinds':
        'labeled, cleared (label removed), reviewApproved, reviewNeedsFix, reviewAiSuggested, reviewCleared, predictionsImported, agentLabeled. '
        'History is kept on this device only.',
  };
}

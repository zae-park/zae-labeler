// lib/src/features/project/application/my_page_providers.dart
//
// 마이페이지: 내 작업량(이 기기에 남은 작업 이력에서 셈)과 기기 저장 공간.
// 작업 이력은 기기 안에만 있어(웹: IndexedDB) 읽어도 서버 비용이 들지 않습니다.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../infra/web/storage_estimate.dart';
import '../../activity/activity.dart';
import 'project_providers.dart';

/// 최근 내 작업량
@immutable
class MyWork {
  /// 최근 14일 하루별 작업 수(오래된 날 → 오늘)
  final List<int> daily;
  final int last7;
  final int last30;

  /// 최근 30일 중 작업한 날 수
  final int activeDays30;

  /// 최근 30일: 라벨 붙이기·고치기·지우기 / 검수 표시 / PC 에이전트·예측 가져오기
  final int labels30;
  final int reviews30;
  final int ai30;

  /// 최근 30일 프로젝트별 작업 수
  final Map<String, int> perProject30;

  /// 마지막으로 작업한 때
  final DateTime? lastAt;

  const MyWork({
    required this.daily,
    this.last7 = 0,
    this.last30 = 0,
    this.activeDays30 = 0,
    this.labels30 = 0,
    this.reviews30 = 0,
    this.ai30 = 0,
    this.perProject30 = const {},
    this.lastAt,
  });

  bool get isEmpty => last30 == 0 && lastAt == null;
}

/// 내 기록인지: 로그인한 내 계정, 로그인 전 이 기기, 이 기기의 PC 에이전트.
bool isMine(ActivityEvent e, ActivityActor me) => e.actor.id == me.id || e.actor.isLocal || e.actor.isAgent;

/// 프로젝트별 작업 이력에서 내 작업량을 셉니다. 한 건이 여러 항목이면(일괄 검수 등) 항목 수로 셉니다.
MyWork computeMyWork(Map<String, List<ActivityEvent>> byProject, {required ActivityActor me, required DateTime now}) {
  final today = DateTime(now.year, now.month, now.day);
  int ago(DateTime at) => today.difference(DateTime(at.year, at.month, at.day)).inDays;

  final daily = List<int>.filled(14, 0);
  final days30 = <int>{};
  final perProject = <String, int>{};
  var last7 = 0, last30 = 0, labels = 0, reviews = 0, ai = 0;
  DateTime? lastAt;
  for (final MapEntry(key: projectId, value: events) in byProject.entries) {
    for (final e in events) {
      if (!isMine(e, me)) continue;
      final at = e.at.toLocal();
      if (lastAt == null || at.isAfter(lastAt)) lastAt = at;
      final d = ago(at);
      if (d < 0 || d >= 30) continue;
      final n = e.count < 1 ? 1 : e.count;
      last30 += n;
      if (d < 7) last7 += n;
      if (d < 14) daily[13 - d] += n;
      days30.add(d);
      perProject[projectId] = (perProject[projectId] ?? 0) + n;
      switch (e.type) {
        case ActivityType.labeled || ActivityType.cleared:
          e.actor.isAgent ? ai += n : labels += n;
        case ActivityType.agentLabeled || ActivityType.predictionsImported || ActivityType.reviewAiSuggested:
          ai += n;
        case ActivityType.reviewApproved || ActivityType.reviewNeedsFix || ActivityType.reviewCleared:
          reviews += n;
      }
    }
  }
  return MyWork(
    daily: daily,
    last7: last7,
    last30: last30,
    activeDays30: days30.length,
    labels30: labels,
    reviews30: reviews,
    ai30: ai,
    perProject30: perProject,
    lastAt: lastAt,
  );
}

/// 내 최근 작업량(모든 프로젝트, 최근 두 달 기록).
final myWorkProvider = FutureProvider.autoDispose<MyWork>((ref) async {
  final projects = await ref.watch(projectListProvider.future);
  final log = ref.watch(activityLogProvider);
  final me = ref.watch(activityActorProvider);
  final byProject = <String, List<ActivityEvent>>{};
  for (final p in projects) {
    try {
      byProject[p.id] = (await log.load(p.id, months: 2)).events;
    } catch (e) {
      debugPrint('⚠️ [MyPage] activity ${p.id}: $e');
    }
  }
  return computeMyWork(byProject, me: me, now: DateTime.now());
});

/// 이 기기 저장 공간(웹에서만 값이 있음)
final deviceStorageProvider = FutureProvider.autoDispose<StorageEstimate?>((ref) => estimateStorage());

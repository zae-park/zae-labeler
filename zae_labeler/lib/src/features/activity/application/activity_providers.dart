// lib/src/features/activity/application/activity_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../infra/infra_providers.dart';

import '../../auth/auth.dart';
import '../domain/activity_event.dart';
import '../data/activity_log.dart';

/// 앱 전체에서 하나만 쓰는 작업 이력 저장소.
final activityLogProvider = Provider<ActivityLog>((ref) {
  final log = ActivityLog(ref.watch(localFileStoreProvider));
  ref.onDispose(log.dispose);
  return log;
});

/// 지금 작업하는 사람: 로그인했으면 계정, 아니면 이 기기.
final activityActorProvider = Provider<ActivityActor>((ref) {
  try {
    final user = ref.watch(authProvider).user;
    if (user == null) return ActivityActor.local;
    final name = (user.displayName ?? '').isNotEmpty ? user.displayName! : (user.email ?? '');
    return ActivityActor(id: user.uid, name: name);
  } catch (_) {
    // 인증을 쓰지 않는 환경(테스트 등)
    return ActivityActor.local;
  }
});

/// 이력을 남기는 지름길: 현재 작업자로 기록합니다.
extension ActivityRecording on Ref {
  void recordActivity(String projectId, ActivityType type, {String? itemId, String? itemName, int count = 1, String? detail}) {
    final event = ActivityEvent.create(actor: read(activityActorProvider), type: type, itemId: itemId, itemName: itemName, count: count, detail: detail);
    read(activityLogProvider).record(projectId, event);
  }
}

extension ActivityRecordingWidget on WidgetRef {
  void recordActivity(String projectId, ActivityType type, {String? itemId, String? itemName, int count = 1, String? detail}) {
    final event = ActivityEvent.create(actor: read(activityActorProvider), type: type, itemId: itemId, itemName: itemName, count: count, detail: detail);
    read(activityLogProvider).record(projectId, event);
  }
}

/// 이력이 바뀌면 다시 읽도록 구독합니다.
void _watchLog(Ref ref, ActivityLog log) {
  void listener() => ref.invalidateSelf();
  log.addListener(listener);
  ref.onDispose(() => log.removeListener(listener));
}

/// 프로젝트의 최근 이력과 진행 추이. [months]는 읽을 달 수.
final projectActivityProvider = FutureProvider.autoDispose.family<ActivityHistory, (String, int)>((ref, key) {
  final log = ref.watch(activityLogProvider);
  _watchLog(ref, log);
  return log.load(key.$1, months: key.$2);
});

/// 프로젝트 카드에 쓰는 마지막 작업 시각·작업자.
final projectLastActivityProvider = FutureProvider.autoDispose.family<(DateTime, ActivityActor?)?, String>((ref, projectId) {
  final log = ref.watch(activityLogProvider);
  _watchLog(ref, log);
  return log.lastActivity(projectId);
});

/// 프로젝트별로 작업한 사람 이름(검색용). 이 기기·에이전트처럼 이름이 없는 기록은 뺍니다.
final projectActorNamesProvider = FutureProvider.autoDispose.family<List<String>, String>((ref, projectId) async {
  final log = ref.watch(activityLogProvider);
  _watchLog(ref, log);
  final actors = await log.actors(projectId);
  return [
    for (final a in actors)
      if (a.name.isNotEmpty) a.name,
  ];
});

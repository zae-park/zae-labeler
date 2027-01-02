// lib/src/features/activity/activity.dart
//
// activity 기능의 공개 진입점: 작업 이력·진행 추이.
// 다른 기능은 이 파일만 불러옵니다(내부 파일을 직접 부르면 check_layers가 실패). 밖에 새 이름이 필요하면 여기에 추가하세요.
export 'domain/activity_event.dart' show ActivityActor, ActivityEvent, ActivityType;
export 'application/activity_providers.dart'
    show ActivityRecording, ActivityRecordingWidget, activityActorProvider, activityLogProvider, projectActorNamesProvider, projectLastActivityProvider;
export 'presentation/activity_page.dart' show ActivitySummaryCard, openActivityPage;
export 'presentation/activity_widgets.dart' show actorLabel;
// 시간 표시는 여러 기능이 같이 쓰므로 shared에 있습니다(기존 호출처를 위해 다시 내보냄).
export '../../shared/ui/i18n.dart' show relativeTime;
export 'presentation/activity_feed_view.dart' show ActivityFeedView, RecentActivityList, openActivityFeedPage, todayCompletedProvider;

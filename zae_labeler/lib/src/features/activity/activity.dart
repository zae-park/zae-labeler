// lib/src/features/activity/activity.dart
//
// activity 기능의 공개 진입점: 작업 이력·진행 추이.
// 다른 기능은 이 파일만 불러옵니다(내부 파일을 직접 부르면 check_layers가 실패). 밖에 새 이름이 필요하면 여기에 추가하세요.
export 'domain/activity_event.dart' show ActivityActor, ActivityEvent, ActivityType;
export 'application/activity_providers.dart'
    show ActivityRecording, ActivityRecordingWidget, activityActorProvider, activityLogProvider, projectActorNamesProvider, projectLastActivityProvider;
export 'presentation/activity_page.dart' show ActivitySummaryCard, openActivityPage;
export 'presentation/activity_widgets.dart' show actorLabel, relativeTime;
export 'presentation/activity_feed_view.dart' show ActivityFeedView, RecentActivityList, openActivityFeedPage, todayCompletedProvider;

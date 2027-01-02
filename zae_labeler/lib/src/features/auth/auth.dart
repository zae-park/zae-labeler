// lib/src/features/auth/auth.dart
//
// auth 기능의 공개 진입점: 로그인·로그아웃·세션.
// 다른 기능은 이 파일만 불러옵니다(내부 파일을 직접 부르면 check_layers가 실패). 밖에 새 이름이 필요하면 여기에 추가하세요.
export 'application/auth_provider.dart' show AuthState, authProvider;
export 'presentation/session_settings.dart' show SessionSettings;
export 'presentation/account_actions.dart'
    show AccountAvatar, AccountMenuButton, AppRailDestination, AppSideRail, confirmClearDevice, confirmSignOut, showSignInDialog;
export 'application/session_hooks.dart' show SessionHook, canClearOnSignOutProvider;

// lib/src/infra/google/desktop_oauth.dart
//
// 데스크톱 앱(Windows·macOS·Linux)의 Google 로그인: 시스템 브라우저로 Google 로그인 창을 열고,
// 이 기기 안(127.0.0.1)의 임시 주소로 돌아온 코드를 토큰으로 바꿉니다(OAuth 루프백 + PKCE).
// - 웹 팝업(GIS)과 Firebase `signInWithProvider`를 쓸 수 없는 데스크톱에서 Drive 연결과 앱 로그인에 씁니다.
// - 클라이언트 ID는 빌드 값 GOOGLE_DESKTOP_CLIENT_ID(Google Cloud "데스크톱 앱" OAuth 클라이언트)입니다.
//   비어 있으면 [DesktopGoogleOAuth.supported]가 false라 기능을 숨깁니다.
// - 데스크톱 클라이언트의 "보안 비밀"은 Google이 비밀로 보지 않지만, 저장소에는 넣지 않고 빌드 값으로만 넣습니다.
import 'desktop_oauth_stub.dart' if (dart.library.io) 'desktop_oauth_io.dart' as impl;

const desktopGoogleClientId = String.fromEnvironment('GOOGLE_DESKTOP_CLIENT_ID');
const desktopGoogleClientSecret = String.fromEnvironment('GOOGLE_DESKTOP_CLIENT_SECRET');

/// Google이 돌려준 토큰
class GoogleTokens {
  final String accessToken;
  final String? idToken;
  final String? refreshToken;
  final DateTime expiresAt;
  const GoogleTokens({required this.accessToken, required this.expiresAt, this.idToken, this.refreshToken});
}

enum DesktopOAuthProblem {
  /// 이 빌드·플랫폼에서 쓸 수 없음
  unsupported,

  /// 브라우저를 열지 못함
  browserFailed,

  /// 정해진 시간 안에 돌아오지 않음(창을 닫음)
  timedOut,

  /// 권한을 허락하지 않음
  denied,

  /// 토큰 교환·갱신 실패(네트워크·설정)
  exchangeFailed,
}

class DesktopOAuthException implements Exception {
  final DesktopOAuthProblem problem;
  final String? detail;
  const DesktopOAuthException(this.problem, [this.detail]);
  @override
  String toString() => 'DesktopOAuthException(${problem.name}${detail == null ? '' : ': $detail'})';
}

abstract class DesktopGoogleOAuth {
  bool get supported;

  /// 브라우저로 로그인해 [scopes] 권한 토큰을 받습니다. 기다리는 동안 [cancel]이 끝나면 멈춥니다.
  Future<GoogleTokens> authorize({required List<String> scopes, String? loginHint, Future<void>? cancel});

  /// 갱신 토큰으로 새 접근 토큰을 받습니다(브라우저 없이).
  Future<GoogleTokens> refresh(String refreshToken);
}

DesktopGoogleOAuth createDesktopGoogleOAuth() => impl.createDesktopGoogleOAuth();

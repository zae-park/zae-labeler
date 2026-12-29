// lib/src/infra/google/desktop_oauth_stub.dart
import 'desktop_oauth.dart';

class _Unsupported implements DesktopGoogleOAuth {
  @override
  bool get supported => false;

  @override
  Future<GoogleTokens> authorize({required List<String> scopes, String? loginHint, Future<void>? cancel}) async =>
      throw const DesktopOAuthException(DesktopOAuthProblem.unsupported);

  @override
  Future<GoogleTokens> refresh(String refreshToken) async => throw const DesktopOAuthException(DesktopOAuthProblem.unsupported);
}

DesktopGoogleOAuth createDesktopGoogleOAuth() => _Unsupported();

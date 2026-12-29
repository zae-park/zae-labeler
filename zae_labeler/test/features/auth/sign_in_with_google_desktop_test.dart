// test/features/auth/sign_in_with_google_desktop_test.dart
//
// 데스크톱 앱 Google 로그인: 브라우저 로그인으로 받은 ID 토큰으로 Firebase에 로그인하고,
// 창을 닫으면 웹 팝업을 닫은 것과 같은 오류로 바꾼다.
@TestOn('vm') // 데스크톱 앱 전용(브라우저는 웹 로그인 경로)
library;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/features/auth/application/sign_in_with_google.dart';
import 'package:zae_labeler/src/infra/google/desktop_oauth.dart';

class _Oauth implements DesktopGoogleOAuth {
  _Oauth({this.fail});
  final DesktopOAuthProblem? fail;
  List<String>? scopes;
  @override
  bool get supported => true;
  @override
  Future<GoogleTokens> authorize({required List<String> scopes, String? loginHint, Future<void>? cancel}) async {
    this.scopes = scopes;
    if (fail case final f?) throw DesktopOAuthException(f);
    return GoogleTokens(accessToken: 'at', idToken: 'idt', expiresAt: DateTime(2100));
  }

  @override
  Future<GoogleTokens> refresh(String refreshToken) => throw UnimplementedError();
}

class _User extends Fake implements User {}

class _Cred extends Fake implements UserCredential {
  @override
  final User user = _User();
}

class _Auth extends Fake implements FirebaseAuth {
  AuthCredential? got;
  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) async {
    got = credential;
    return _Cred();
  }
}

void main() {
  test('브라우저 로그인 ID 토큰으로 Firebase에 로그인한다', () async {
    final auth = _Auth();
    final oauth = _Oauth();
    final user = await SignInWithGoogleUseCase(auth, desktop: oauth).call();
    expect(user, isNotNull);
    expect(oauth.scopes, ['openid', 'email', 'profile']);
    final c = auth.got! as OAuthCredential;
    expect(c.providerId, 'google.com');
    expect(c.idToken, 'idt');
    expect(c.accessToken, 'at');
  });

  test('창을 닫으면 popup-closed-by-user', () async {
    await expectLater(
      SignInWithGoogleUseCase(_Auth(), desktop: _Oauth(fail: DesktopOAuthProblem.timedOut)).call(),
      throwsA(isA<FirebaseAuthException>().having((e) => e.code, 'code', 'popup-closed-by-user')),
    );
  });
}

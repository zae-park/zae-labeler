// lib/src/features/auth/application/sign_in_with_google.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../infra/google/desktop_oauth.dart';

class SignInWithGoogleUseCase {
  final FirebaseAuth _auth;
  final DesktopGoogleOAuth _desktop;
  SignInWithGoogleUseCase(this._auth, {DesktopGoogleOAuth? desktop}) : _desktop = desktop ?? createDesktopGoogleOAuth();

  /// Web:          signInWithPopup(GoogleAuthProvider())
  /// 데스크톱 앱:   시스템 브라우저로 Google 로그인 → ID 토큰으로 signInWithCredential
  ///               (Windows용 Firebase는 signInWithProvider를 지원하지 않음)
  /// Android/iOS:  signInWithProvider(GoogleAuthProvider())
  Future<User?> call() async {
    if (kIsWeb) return (await _auth.signInWithPopup(GoogleAuthProvider())).user;
    if (_desktop.supported) {
      final GoogleTokens t;
      try {
        t = await _desktop.authorize(scopes: const ['openid', 'email', 'profile']);
      } on DesktopOAuthException catch (e) {
        // 창을 닫았거나 거부함: 웹 팝업을 닫은 것과 같게 다룹니다.
        throw FirebaseAuthException(code: 'popup-closed-by-user', message: '$e');
      }
      final cred = GoogleAuthProvider.credential(idToken: t.idToken, accessToken: t.accessToken);
      return (await _auth.signInWithCredential(cred)).user;
    }
    return (await _auth.signInWithProvider(GoogleAuthProvider())).user;
  }
}

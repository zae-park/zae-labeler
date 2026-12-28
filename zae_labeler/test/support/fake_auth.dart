// test/support/fake_auth.dart
import 'package:firebase_auth/firebase_auth.dart';

import 'package:zae_labeler/src/features/auth/application/auth_provider.dart';

/// Firebase 없이 쓰는 사용자.
class FakeUser implements User {
  @override
  final String uid;
  @override
  final String? displayName;
  @override
  final String? email;
  @override
  final String? photoURL;

  FakeUser({this.uid = 'u1', this.displayName = 'Zae Park', this.email = 'zae@example.com', this.photoURL});

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Firebase 없이 동작하는 인증 상태. 로그인/로그아웃 호출을 기록합니다.
class FakeAuth extends AuthNotifier {
  FakeAuth([this.initial]);
  final User? initial;
  int signOutCalls = 0;
  int googleCalls = 0;

  @override
  AuthState build() => AuthState(user: initial);

  @override
  Future<void> signInWithGoogle() async {
    googleCalls++;
    state = AuthState(user: FakeUser());
  }

  @override
  Future<void> signInWithGitHub() async => state = AuthState(user: FakeUser());

  @override
  Future<void> signOut() async {
    signOutCalls++;
    state = const AuthState();
  }
}

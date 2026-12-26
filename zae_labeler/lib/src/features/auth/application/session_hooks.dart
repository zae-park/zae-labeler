// lib/src/features/auth/application/session_hooks.dart
//
// 로그아웃할 때 다른 기능이 할 일(Observer).
// auth는 순서만 정하고, 각 기능(동기화·공동 작업·자동 라벨링)이 [SessionHook]을 구현합니다.
// 등록은 앱 시작점(app/session_hooks.dart)에서 [sessionHooksProvider]를 override 해서 합니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class SessionHook {
  const SessionHook();

  /// 이 기기 데이터를 클라우드에 올려 둘 수 있는지(provider 안에서 watch 해도 됩니다).
  /// 하나라도 true여야 로그아웃할 때 지우기를 허용합니다.
  bool backsUpToCloud(Ref ref) => false;

  /// 지우기 전에 클라우드에 올립니다. 실패하면 false(그러면 지우지 않습니다).
  Future<bool> backUp(Ref ref) async => true;

  /// 로그아웃 직후(지우기 여부와 상관없이).
  Future<void> afterSignOut(Ref ref) async {}

  /// 이 기기 데이터를 지울 때 자기 기능의 기록을 지웁니다.
  Future<void> clearLocal(Ref ref) async {}

  /// 로그인한 채로 이 기기를 비운 뒤(마이페이지): 필요하면 클라우드에서 다시 받습니다.
  Future<void> afterClear(Ref ref) async {}
}

/// 등록된 훅 목록. 기본은 비어 있습니다.
final sessionHooksProvider = Provider<List<SessionHook>>((ref) => const []);

/// 로그아웃할 때 이 기기 데이터를 지울 수 있는지(클라우드에 사본을 둘 수 있을 때만).
final canClearOnSignOutProvider = Provider<bool>((ref) => ref.watch(sessionHooksProvider).any((h) => h.backsUpToCloud(ref)));

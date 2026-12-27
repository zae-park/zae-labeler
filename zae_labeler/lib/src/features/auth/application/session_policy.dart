// lib/src/features/auth/application/session_policy.dart
//
// 로그인 유지 기간과 로그아웃 처리.
// - 일정 기간 앱을 쓰지 않으면 자동 로그아웃(브라우저를 닫으면 로그아웃도 가능, 웹 전용)
// - 로그아웃할 때 이 기기의 프로젝트 데이터를 지울 수 있음(공용 PC 대비).
//   지우기 전에 반드시 클라우드에 올리고, 올리지 못하면 지우지 않습니다.
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';

import '../../../infra/infra_providers.dart';

import 'auth_provider.dart';
import 'session_hooks.dart';

/// 로그인 유지 기간.
enum SessionLength {
  /// 브라우저(탭)를 닫으면 로그아웃 — 웹 전용
  browser(null),
  days1(Duration(days: 1)),
  days7(Duration(days: 7)),
  days30(Duration(days: 30)),

  /// 직접 로그아웃할 때까지
  forever(null);

  const SessionLength(this.idleLimit);

  /// 이 기간 동안 앱을 쓰지 않으면 로그아웃. null이면 기간 제한 없음.
  final Duration? idleLimit;

  static SessionLength parse(String? name) => values.firstWhere((v) => v.name == name, orElse: () => days30);

  /// 이 플랫폼에서 고를 수 있는 값.
  static List<SessionLength> available({bool web = kIsWeb}) => [
    for (final v in values)
      if (web || v != browser) v,
  ];
}

/// [lastActive] 이후 [now]까지 쓰지 않은 기간이 [length]를 넘었는지.
bool isSessionExpired({required SessionLength length, required DateTime? lastActive, required DateTime now}) {
  final limit = length.idleLimit;
  if (limit == null || lastActive == null) return false;
  return now.difference(lastActive) > limit;
}

/// 로그아웃 결과.
enum SignOutResult {
  signedOut,

  /// 로그아웃하고 이 기기 데이터도 지움
  signedOutAndCleared,

  /// 지우기 전에 변경 사항을 올리지 못해 아무것도 하지 않음
  syncFailed,
}

/// 로그아웃 처리(직접 로그아웃·자동 로그아웃 공통).
class SessionController {
  SessionController(this.ref);
  final Ref ref;

  List<SessionHook> get _hooks => ref.read(sessionHooksProvider);

  /// 지우기는 클라우드에 올려 둘 수 있을 때(동기화가 켜져 있을 때)만 허용합니다(아니면 사본이 없어 데이터를 잃습니다).
  bool get canClearOnSignOut => ref.read(canClearOnSignOutProvider);

  /// [clearLocal]이면 먼저 올리고, 성공했을 때만 로그아웃 후 이 기기의 프로젝트·라벨·데이터 파일을 지웁니다.
  /// [force]이면(자동 로그아웃) 올리기에 실패해도 로그아웃은 하되 데이터는 지우지 않습니다.
  Future<SignOutResult> signOut({required bool clearLocal, bool force = false}) async {
    var clear = clearLocal && canClearOnSignOut;
    if (clear) {
      var ok = true;
      for (final h in _hooks) {
        ok = await h.backUp(ref) && ok;
      }
      final failed = !ok || ref.read(syncTrackerProvider).hasPending;
      if (failed) {
        if (!force) return SignOutResult.syncFailed;
        clear = false;
      }
    }

    await ref.read(authProvider.notifier).signOut();
    final prefs = ref.read(userPreferenceServiceProvider);
    await prefs.setGuestMode(false);
    await prefs.setLastActiveAt(null);
    for (final h in _hooks) {
      await h.afterSignOut(ref);
    }
    if (!clear) return SignOutResult.signedOut;

    await clearLocalWorkspace();
    return SignOutResult.signedOutAndCleared;
  }

  /// 로그인은 그대로 두고 이 기기를 비웁니다: 먼저 모두 올리고, 성공했을 때만 지운 뒤 클라우드에서 다시 받습니다.
  /// 데이터 파일은 클라우드에 없으므로(Drive에 보관하지 않았다면) 다시 골라야 합니다. 올리기에 실패하면 false.
  Future<bool> clearDevice() async {
    if (!canClearOnSignOut) return false;
    var ok = true;
    for (final h in _hooks) {
      ok = await h.backUp(ref) && ok;
    }
    if (!ok || ref.read(syncTrackerProvider).hasPending) return false;
    await clearLocalWorkspace();
    for (final h in _hooks) {
      await h.afterClear(ref);
    }
    return true;
  }

  /// 이 기기의 프로젝트·라벨·데이터 파일·동기화 기록을 지웁니다. 클라우드에는 손대지 않습니다
  /// (변경 기록 없이 로컬 저장소를 직접 지우므로 다음 동기화가 클라우드에서 지우지 않습니다).
  Future<void> clearLocalWorkspace() async {
    final local = ref.read(switchableStorageProvider);
    final files = ref.read(localFileStoreProvider);
    final projects = await local.loadProjectList();
    for (final p in projects) {
      await local.deleteProject(p.id);
      try {
        await files.deleteAll([for (final d in p.dataInfos) d.id]);
      } catch (e) {
        debugPrint('⚠️ [Session] 데이터 파일 정리 실패(${p.id}): $e');
      }
    }
    await local.saveProjectList(const []);
    for (final h in _hooks) {
      await h.clearLocal(ref);
    }
    await ref.read(syncTrackerProvider).clearAll();
    ref.read(storageRevisionProvider.notifier).bump();
  }
}

final sessionControllerProvider = Provider<SessionController>(SessionController.new);

/// 로그인 유지 기간을 지킵니다. 루트 위젯에서 watch합니다.
/// - 앱을 열 때·다시 돌아올 때: 마지막 사용 이후 기간이 지났으면 로그아웃(설정에 따라 기기 데이터도 지움)
/// - 그 뒤 마지막 사용 시각을 지금으로
/// - 웹에서 '브라우저를 닫을 때까지'면 로그인 정보를 탭 세션에만 보관
final sessionGuardProvider = Provider<void>((ref) {
  final prefs = ref.read(userPreferenceServiceProvider);
  // 이번 실행 전에 마지막으로 쓴 시각(로그인이 복원되는 시점에 비교)
  var previous = prefs.lastActiveAt;

  // 로그인한 상태에서만 사용 시각을 기록합니다(로그아웃 상태로 오래 있다가 새로 로그인하면 만료로 보지 않음).
  Future<void> check() async {
    if (!ref.read(authProvider).isSignedIn) return;
    final now = DateTime.now();
    final length = SessionLength.parse(prefs.sessionLength);
    if (isSessionExpired(length: length, lastActive: previous, now: now)) {
      debugPrint('🔒 [Session] ${length.name} 경과 → 자동 로그아웃');
      previous = null;
      await ref.read(sessionControllerProvider).signOut(clearLocal: prefs.clearOnSignOut, force: true);
      return;
    }
    previous = now;
    await prefs.setLastActiveAt(now);
  }

  unawaited(applyAuthPersistence(ref));

  // 로그인 상태가 복원되거나 바뀔 때마다 검사(웹은 시작 직후 잠시 로그아웃 상태로 보일 수 있음)
  ref.listen<String?>(authProvider.select((a) => a.user?.uid), (_, uid) {
    // 만들어지는 도중에 다른 provider(로그인 상태)를 바꿀 수 없으므로 다음 틱에 검사합니다.
    if (uid != null) scheduleMicrotask(() => unawaited(check()));
  }, fireImmediately: true);

  final lifecycle = AppLifecycleListener(onResume: () => unawaited(check()), onShow: () => unawaited(check()));
  ref.onDispose(lifecycle.dispose);
});

/// 웹: '브라우저를 닫을 때까지'면 세션 저장소, 아니면 기기 저장소에 로그인 정보를 둡니다.
Future<void> applyAuthPersistence(Ref ref) async {
  if (!kIsWeb) return;
  try {
    final length = SessionLength.parse(ref.read(userPreferenceServiceProvider).sessionLength);
    await ref.read(firebaseAuthProvider).setPersistence(length == SessionLength.browser ? Persistence.SESSION : Persistence.LOCAL);
  } catch (e) {
    debugPrint('⚠️ [Session] setPersistence 실패: $e');
  }
}

/// 설정 화면용: 유지 기간 바꾸기(웹은 저장 위치도 바로 반영).
Future<void> setSessionLength(WidgetRef ref, SessionLength length) async {
  await ref.read(userPreferenceServiceProvider).setSessionLength(length.name);
  if (!kIsWeb) return;
  try {
    await ref.read(firebaseAuthProvider).setPersistence(length == SessionLength.browser ? Persistence.SESSION : Persistence.LOCAL);
  } catch (e) {
    debugPrint('⚠️ [Session] setPersistence 실패: $e');
  }
}

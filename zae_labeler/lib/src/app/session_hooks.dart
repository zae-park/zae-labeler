// lib/src/app/session_hooks.dart
//
// 로그아웃할 때 할 일을 기능별로 모아 등록합니다(auth는 각 기능을 모릅니다).

import '../features/auth/application/session_hooks.dart';
import '../features/autolabel/application/autolabel_session_hook.dart';
import '../features/cloud/application/collab_session_hook.dart';
import '../features/cloud/application/sync_session_hook.dart';

/// 순서: 동기화(올리기) → 공동 작업 기록 → 자동 라벨링 키.
const appSessionHooks = <SessionHook>[SyncSessionHook(), CollabSessionHook(), AutoLabelSessionHook()];

final appSessionHooksOverride = sessionHooksProvider.overrideWithValue(appSessionHooks);

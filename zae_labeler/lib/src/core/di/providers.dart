// lib/src/core/di/providers.dart
//
// 앱 전역 기반 provider(Riverpod): 기능·플랫폼 구현에 기대지 않는 것만 둡니다.
//
// - 런타임에만 만들 수 있는 값(FirebaseAuth, SharedPreferences)은 `bootstrap()`에서 루트 ProviderScope로 override 합니다.
// - 플랫폼 구현(저장소·파일 등)은 infra/infra_providers.dart,
//   기능의 저장소·유스케이스는 각 기능의 providers/*_di.dart에 있습니다.
import 'dart:ui' show Locale;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/locale_service.dart';
import '../services/user_preference_service.dart';

Never _mustOverride(String name) => throw UnimplementedError('$name must be overridden in the root ProviderScope (see bootstrap.dart).');

// ─────────────────────────────────────────────────────────────────────────────
// Runtime handles (root ProviderScope에서 override)
// ─────────────────────────────────────────────────────────────────────────────

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) => _mustOverride('firebaseAuthProvider'));

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) => _mustOverride('sharedPreferencesProvider'));

/// 기기(시스템) 로케일. 저장된 언어가 없을 때 기본값으로 사용합니다.
final systemLocaleProvider = Provider<Locale>((ref) => const Locale('en'));

// ─────────────────────────────────────────────────────────────────────────────
// Preferences / Platform services
// ─────────────────────────────────────────────────────────────────────────────

final userPreferenceServiceProvider = Provider<UserPreferenceService>((ref) => UserPreferenceService(ref.watch(sharedPreferencesProvider)));

final localeServiceProvider = Provider<LocaleService>((ref) => LocaleService(ref.watch(sharedPreferencesProvider)));

/// 저장소 내용이 밖에서 바뀔 때(클라우드에서 받아 옴 등) 1씩 증가합니다.
/// 저장소 내용을 캐시하는 provider(프로젝트 목록, 진행률 요약)는 이것을 watch해 자동으로 다시 읽습니다.
class StorageRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final storageRevisionProvider = NotifierProvider<StorageRevision, int>(StorageRevision.new);

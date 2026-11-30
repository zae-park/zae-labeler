import 'package:shared_preferences/shared_preferences.dart';

/// 언어 설정은 [LocaleService]가 담당합니다.
class UserPreferenceService {
  static const _keyLegacyDarkMode = 'dark_mode_enabled';
  static const _keyThemeMode = 'theme_mode';
  static const _keyOnboardingSeen = 'has_seen_onboarding';

  final SharedPreferences _prefs;

  UserPreferenceService(this._prefs);

  /// 테마 모드: 'system' | 'light' | 'dark'. 예전 다크 모드 bool 값이 있으면 이어받습니다.
  String get themeMode {
    final saved = _prefs.getString(_keyThemeMode);
    if (saved != null) return saved;
    final legacy = _prefs.getBool(_keyLegacyDarkMode);
    if (legacy == null) return 'system';
    return legacy ? 'dark' : 'light';
  }

  Future<void> setThemeMode(String mode) async {
    await _prefs.setString(_keyThemeMode, mode);
    await _prefs.remove(_keyLegacyDarkMode);
  }

  /// ✅ 온보딩 여부
  bool get hasSeenOnboarding => _prefs.getBool(_keyOnboardingSeen) ?? false;

  Future<void> setHasSeenOnboarding(bool seen) async {
    await _prefs.setBool(_keyOnboardingSeen, seen);
  }
}

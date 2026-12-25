import 'package:shared_preferences/shared_preferences.dart';

/// 언어 설정은 [LocaleService]가 담당합니다.
class UserPreferenceService {
  static const _keyLegacyDarkMode = 'dark_mode_enabled';
  static const _keyThemeMode = 'theme_mode';
  static const _keyOnboardingSeen = 'has_seen_onboarding';
  static const _keyAutoAdvance = 'labeling_auto_advance';
  static const _keyGuestMode = 'guest_mode';
  static const _keyLabelingGuideSeen = 'labeling_guide_seen';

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

  /// 라벨을 고르면 다음 항목으로 넘어가기 (기본: 켜짐)
  bool get autoAdvance => _prefs.getBool(_keyAutoAdvance) ?? true;

  Future<void> setAutoAdvance(bool enabled) => _prefs.setBool(_keyAutoAdvance, enabled);

  /// 로그인 없이 쓰기로 선택했는지 (운영 빌드의 로그인 화면을 건너뜀)
  bool get guestMode => _prefs.getBool(_keyGuestMode) ?? false;

  Future<void> setGuestMode(bool enabled) => _prefs.setBool(_keyGuestMode, enabled);

  /// 사용법 안내 띠를 닫은(또는 안내를 본) 라벨링 종류 이름들
  Set<String> get labelingGuideSeen => {...?_prefs.getStringList(_keyLabelingGuideSeen)};

  Future<void> setLabelingGuideSeen(Set<String> kinds) => _prefs.setStringList(_keyLabelingGuideSeen, kinds.toList()..sort());

  /// 모드별로 마지막에 고른 내보내기 형식(이름 목록). 없으면 null.
  List<String>? exportFormats(String mode) => _prefs.getStringList('export_formats:$mode');

  Future<void> setExportFormats(String mode, List<String> formats) => _prefs.setStringList('export_formats:$mode', formats);

  /// 내보내기 옵션(원본 포함, 라벨 있는 항목만)
  bool get exportIncludeData => _prefs.getBool('export_include_data') ?? false;
  bool get exportLabeledOnly => _prefs.getBool('export_labeled_only') ?? true;

  Future<void> setExportOptions({required bool includeData, required bool labeledOnly}) async {
    await _prefs.setBool('export_include_data', includeData);
    await _prefs.setBool('export_labeled_only', labeledOnly);
  }

  /// 클라우드 동기화(로그인 시). 로그인 자체가 클라우드를 쓰겠다는 선택이므로 기본은 켜짐.
  bool get cloudSyncEnabled => _prefs.getBool('cloud_sync_enabled') ?? true;

  Future<void> setCloudSyncEnabled(bool enabled) => _prefs.setBool('cloud_sync_enabled', enabled);

  /// 로그인 유지 기간(SessionLength.name). 기본: 30일 동안 사용하지 않으면 로그아웃.
  String get sessionLength => _prefs.getString('session_length') ?? 'days30';
  Future<void> setSessionLength(String value) => _prefs.setString('session_length', value);

  /// 로그아웃할 때 이 기기의 프로젝트 데이터도 지울지(기본: 남김).
  bool get clearOnSignOut => _prefs.getBool('clear_on_sign_out') ?? false;
  Future<void> setClearOnSignOut(bool value) => _prefs.setBool('clear_on_sign_out', value);

  /// 로그인한 상태로 마지막으로 앱을 쓴 시각(로그인 유지 기간 계산용). 로그아웃하면 지웁니다.
  DateTime? get lastActiveAt => DateTime.tryParse(_prefs.getString('last_active_at') ?? '');
  Future<void> setLastActiveAt(DateTime? t) => t == null ? _prefs.remove('last_active_at') : _prefs.setString('last_active_at', t.toIso8601String());

  /// ✅ 온보딩 여부
  bool get hasSeenOnboarding => _prefs.getBool(_keyOnboardingSeen) ?? false;

  Future<void> setHasSeenOnboarding(bool seen) async {
    await _prefs.setBool(_keyOnboardingSeen, seen);
  }
}

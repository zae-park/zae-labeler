// lib/src/features/locale/domain/app_language.dart

/// 앱이 지원하는 언어 하나: 언어 코드, 그 언어로 쓴 이름, 대표 국가 코드(국기).
class AppLanguage {
  /// Locale.languageCode (arb 파일 이름과 같습니다).
  final String code;

  /// 그 언어 자신의 말로 쓴 이름(예: 日本語). 어떤 언어로 보고 있든 그대로 보여 줍니다.
  final String nativeName;

  /// 국기와 함께 보여 줄 ISO 3166-1 국가 코드(예: JP).
  final String countryCode;

  const AppLanguage(this.code, this.nativeName, this.countryCode);
}

/// 지원 언어 목록(언어 선택에 보이는 순서).
const appLanguages = <AppLanguage>[
  AppLanguage('ko', '한국어', 'KR'),
  AppLanguage('en', 'English', 'US'),
  AppLanguage('ja', '日本語', 'JP'),
  AppLanguage('zh', '简体中文', 'CN'),
  AppLanguage('es', 'Español', 'ES'),
  AppLanguage('hi', 'हिन्दी', 'IN'),
];

/// 언어 코드로 찾습니다. 없으면 영어.
AppLanguage appLanguageOf(String code) => appLanguages.firstWhere((l) => l.code == code, orElse: () => appLanguages[1]);

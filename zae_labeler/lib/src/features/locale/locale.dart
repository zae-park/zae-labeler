// lib/src/features/locale/locale.dart
//
// locale 기능의 공개 진입점: 언어 설정.
// 다른 기능은 이 파일만 불러옵니다(내부 파일을 직접 부르면 check_layers가 실패). 밖에 새 이름이 필요하면 여기에 추가하세요.
export 'application/locale_provider.dart' show localeProvider, startLocale, supportedLanguageCodes;
export 'domain/app_language.dart' show AppLanguage, appLanguages, appLanguageOf;
export 'presentation/language_tile.dart' show LanguageTile, showLanguagePicker;

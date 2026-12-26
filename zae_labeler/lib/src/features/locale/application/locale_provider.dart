// lib/src/features/locale/application/locale_provider.dart
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../domain/app_language.dart';

/// 앱이 지원하는 언어.
final supportedLanguageCodes = [for (final l in appLanguages) l.code];

/// 처음 쓸 "시스템 언어"를 정합니다.
/// 언어별 소개 페이지(/ja/ 등)의 "앱 열기"는 `/?lang=ja`로 들어오므로, 지원하는 `lang`이 주소에 있으면 그것을 시스템 언어처럼 씁니다.
/// 저장된 언어가 있으면 [LocaleNotifier]가 그쪽을 먼저 쓰므로, 사용자가 고른 언어를 덮어쓰지 않습니다.
Locale startLocale(Uri uri, List<Locale> systemLocales) {
  final lang = uri.queryParameters['lang']?.toLowerCase();
  if (lang != null && supportedLanguageCodes.contains(lang)) return Locale(lang);
  return systemLocales.isNotEmpty ? systemLocales.first : const Locale('en');
}

/// 앱 언어 상태.
/// - 초기값: 저장된 언어 → 시스템 언어(지원하는 경우) → 'en'
/// - 변경 시 즉시 상태를 바꾸고 저장합니다.
class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    final saved = ref.watch(localeServiceProvider).loadLocale();
    if (saved != null && supportedLanguageCodes.contains(saved)) return Locale(saved);

    final system = ref.watch(systemLocaleProvider).languageCode;
    return Locale(supportedLanguageCodes.contains(system) ? system : 'en');
  }

  Future<void> changeLocale(String languageCode) async {
    if (!supportedLanguageCodes.contains(languageCode) || state.languageCode == languageCode) return;
    state = Locale(languageCode);
    await ref.read(localeServiceProvider).saveLocale(languageCode);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);

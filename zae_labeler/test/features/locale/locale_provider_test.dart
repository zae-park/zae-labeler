// test/features/locale/locale_provider_test.dart
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/features/locale/application/locale_provider.dart';

Future<ProviderContainer> _container({Map<String, Object> prefs = const {}, Locale system = const Locale('en')}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(sp), systemLocaleProvider.overrideWithValue(system)]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('저장된 언어가 있으면 그것을 쓴다', () async {
    final c = await _container(prefs: {'user_locale': 'ko'}, system: const Locale('en'));
    expect(c.read(localeProvider), const Locale('ko'));
  });

  test('저장된 언어가 없으면 지원하는 시스템 언어를 쓴다', () async {
    final c = await _container(system: const Locale('ko', 'KR'));
    expect(c.read(localeProvider), const Locale('ko'));
  });

  test('새로 넣은 언어(일본어·중국어·스페인어·힌디어)도 시스템 언어로 고른다', () async {
    for (final (system, want) in const [(Locale('ja', 'JP'), 'ja'), (Locale('zh', 'CN'), 'zh'), (Locale('es', 'MX'), 'es'), (Locale('hi', 'IN'), 'hi')]) {
      final c = await _container(system: system);
      expect(c.read(localeProvider), Locale(want), reason: '$system');
    }
  });

  test('startLocale: 소개 페이지에서 ?lang=으로 오면 그 언어, 아니면 시스템 언어', () {
    const sys = [Locale('ko', 'KR')];
    expect(startLocale(Uri.parse('https://x/?lang=ja'), sys), const Locale('ja'));
    expect(startLocale(Uri.parse('https://x/?lang=HI'), sys), const Locale('hi'));
    expect(startLocale(Uri.parse('https://x/?lang=fr'), sys), const Locale('ko', 'KR'), reason: '지원하지 않는 언어는 무시');
    expect(startLocale(Uri.parse('https://x/'), sys), const Locale('ko', 'KR'));
    expect(startLocale(Uri.parse('https://x/'), const []), const Locale('en'));
  });

  test('?lang=은 저장된 언어를 덮어쓰지 않는다', () async {
    final c = await _container(prefs: {'user_locale': 'es'}, system: startLocale(Uri.parse('https://x/?lang=ja'), const []));
    expect(c.read(localeProvider), const Locale('es'));
  });

  test('지원하지 않는 시스템 언어면 영어로 시작한다', () async {
    final c = await _container(system: const Locale('fr'));
    expect(c.read(localeProvider), const Locale('en'));
  });

  test('changeLocale은 상태를 바꾸고 저장한다', () async {
    final c = await _container();
    await c.read(localeProvider.notifier).changeLocale('ko');

    expect(c.read(localeProvider), const Locale('ko'));
    expect((await SharedPreferences.getInstance()).getString('user_locale'), 'ko');
  });

  test('지원하지 않는 언어로는 바꾸지 않는다', () async {
    final c = await _container();
    await c.read(localeProvider.notifier).changeLocale('fr');
    expect(c.read(localeProvider), const Locale('en'));
  });
}

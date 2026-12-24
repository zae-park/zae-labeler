// test/features/autolabel/auto_label_settings_test.dart
//
// AI 자동 라벨 설정: 기본 모델 선택은 바로 저장되고 키와 따로 다뤄진다.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/features/autolabel/application/auto_label_provider.dart';

void main() {
  Future<ProviderContainer> container([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(c.dispose);
    return c;
  }

  test('기본값은 Opus 5.5, 모르는 모델이 저장돼 있으면 기본값', () async {
    expect((await container()).read(autoLabelSettingsProvider).model, 'claude-opus-5-5');
    expect((await container({'flutter.autolabel_model': 'gpt-x'})).read(autoLabelSettingsProvider).model, 'claude-opus-5-5');
  });

  test('기본 모델을 고르면 키는 그대로 두고 바로 저장', () async {
    final c = await container({'flutter.autolabel_api_key': 'sk-test'});
    await c.read(autoLabelSettingsProvider.notifier).setModel('claude-haiku-5-5');
    expect(c.read(autoLabelSettingsProvider).model, 'claude-haiku-5-5');
    expect(c.read(autoLabelSettingsProvider).apiKey, 'sk-test');
    final prefs = c.read(sharedPreferencesProvider);
    expect(prefs.getString('autolabel_model'), 'claude-haiku-5-5');

    await c.read(autoLabelSettingsProvider.notifier).setModel('nope');
    expect(c.read(autoLabelSettingsProvider).model, 'claude-haiku-5-5', reason: '목록에 없는 모델은 무시');

    await c.read(autoLabelSettingsProvider.notifier).forgetKey();
    expect(c.read(autoLabelSettingsProvider).apiKey, isEmpty);
    expect(c.read(autoLabelSettingsProvider).model, 'claude-haiku-5-5', reason: '키를 지워도 모델 선택은 남음');
  });
}

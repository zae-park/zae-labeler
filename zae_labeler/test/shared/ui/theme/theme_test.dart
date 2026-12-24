// test/shared/ui/theme/theme_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/src/shared/ui/widgets/dev_build_badge.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/features/settings/application/theme_mode_provider.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

Future<ProviderContainer> _container(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(p)]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('themeModeProvider', () {
    test('저장된 값이 없으면 시스템 설정을 따른다', () async {
      final c = await _container({});
      expect(c.read(themeModeProvider), ThemeMode.system);
    });

    test('바꾸면 저장되고 다음 실행에서도 유지된다', () async {
      final c = await _container({});
      await c.read(themeModeProvider.notifier).set(ThemeMode.dark);
      expect(c.read(themeModeProvider), ThemeMode.dark);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('theme_mode'), 'dark');
      final next = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
      addTearDown(next.dispose);
      expect(next.read(themeModeProvider), ThemeMode.dark);
    });

    test('예전 다크 모드 설정(bool)을 이어받고, 새로 저장하면 옛 키를 지운다', () async {
      final c = await _container({'dark_mode_enabled': true});
      expect(c.read(themeModeProvider), ThemeMode.dark);

      await c.read(themeModeProvider.notifier).set(ThemeMode.light);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('dark_mode_enabled'), isFalse);
      expect(prefs.getString('theme_mode'), 'light');
    });
  });

  group('AppTheme', () {
    test('라이트/다크 모두 Material 3이고 상태 색 확장을 가진다', () {
      for (final (theme, brightness) in [(AppTheme.light(), Brightness.light), (AppTheme.dark(), Brightness.dark)]) {
        expect(theme.useMaterial3, isTrue);
        expect(theme.colorScheme.brightness, brightness);
        expect(theme.extension<StatusColors>(), isNotNull);
      }
      expect(AppTheme.light().extension<StatusColors>(), isNot(AppTheme.dark().extension<StatusColors>()));
    });
  });

  group('DevBuildBadge', () {
    testWidgets('개발 빌드에서만 DEV 표시를 그린다', (tester) async {
      await tester.pumpWidget(MaterialApp(home: DevBuildBadge(enabled: true, child: const SizedBox())));
      expect(find.textContaining('DEV'), findsOneWidget);

      await tester.pumpWidget(MaterialApp(home: DevBuildBadge(enabled: false, child: const SizedBox())));
      expect(find.textContaining('DEV'), findsNothing);
    });

    testWidgets('기본값은 빌드 플레이버를 따른다 (테스트 빌드는 FLAVOR 없음 → 표시 안 함)', (tester) async {
      await tester.pumpWidget(MaterialApp(home: DevBuildBadge(child: const SizedBox())));
      expect(find.textContaining('DEV'), findsNothing);
    });
  });
}

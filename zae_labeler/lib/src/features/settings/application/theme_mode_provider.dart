// lib/src/features/settings/application/theme_mode_provider.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';

/// 앱 테마 모드(시스템·라이트·다크). 바꾸면 바로 반영하고 저장합니다.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.values.firstWhere((m) => m.name == ref.watch(userPreferenceServiceProvider).themeMode, orElse: () => ThemeMode.system);

  Future<void> set(ThemeMode mode) async {
    if (state == mode) return;
    state = mode;
    await ref.read(userPreferenceServiceProvider).setThemeMode(mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

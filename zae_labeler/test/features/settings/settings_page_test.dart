// test/features/settings/settings_page_test.dart
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/features/auth/application/auth_provider.dart';
import 'package:zae_labeler/src/features/locale/application/locale_provider.dart';
import 'package:zae_labeler/src/features/settings/application/labeling_prefs_provider.dart';
import 'package:zae_labeler/src/features/settings/application/theme_mode_provider.dart';
import 'package:zae_labeler/src/features/settings/presentation/settings_page.dart';

import '../../support/fake_auth.dart';

void main() {
  testWidgets('설정: 언어·테마·자동 다음을 바꾸면 바로 반영되고 저장된다', (tester) async {
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        systemLocaleProvider.overrideWithValue(const Locale('en')),
        authProvider.overrideWith(FakeAuth.new),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            locale: ref.watch(localeProvider),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const SettingsPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Not signed in'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(container.read(themeModeProvider), ThemeMode.dark);
    expect(prefs.getString('theme_mode'), 'dark');

    expect(tester.widget<SwitchListTile>(find.byKey(const ValueKey('sync-switch'))).onChanged, isNull, reason: '로그아웃 상태에서는 동기화를 켤 수 없음');
    expect(find.text('Sign in to use cloud sync.'), findsOneWidget);

    await tester.tap(find.widgetWithText(SwitchListTile, 'Go to next after labeling'));
    await tester.pumpAndSettle();
    expect(container.read(autoAdvanceProvider), isFalse);

    await tester.tap(find.text('한국어'));
    await tester.pumpAndSettle();
    expect(container.read(localeProvider).languageCode, 'ko');
    expect(find.text('설정'), findsOneWidget, reason: '화면이 바로 한국어로 바뀜');
  });
}

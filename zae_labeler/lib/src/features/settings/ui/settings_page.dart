// lib/src/features/settings/ui/settings_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/common/common_widgets.dart';
import 'package:zae_labeler/common/i18n.dart';

import '../../../../env.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/ui/account_actions.dart';
import '../../locale/providers/locale_provider.dart';
import '../../auth/session/session_settings.dart';
import '../../autolabel/logic/claude_labeler.dart';
import '../../autolabel/providers/auto_label_provider.dart';
import '../../sync/sync_ui.dart';
import '../providers/labeling_prefs_provider.dart';
import '../providers/theme_mode_provider.dart';

/// 설정: 계정, 화면(언어·테마), 라벨링, 정보.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  static const _languageNames = {'en': 'English', 'ko': '한국어'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final auth = ref.watch(authProvider);
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final aiSettings = ref.watch(autoLabelSettingsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l.settings_title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              _Section(l.account_menu),
              ListTile(
                leading: AccountAvatar(auth: auth, radius: 20),
                title: Text(auth.isSignedIn ? (auth.userName.isNotEmpty ? auth.userName : auth.userEmail) : l.account_signedOut),
                subtitle: Text(auth.isSignedIn ? auth.userEmail : l.account_syncInfo),
                trailing: auth.isSignedIn
                    ? OutlinedButton(onPressed: () => confirmSignOut(context, ref), child: Text(l.account_signOut))
                    : FilledButton(onPressed: () => showSignInDialog(context, ref), child: Text(l.account_signIn)),
              ),
              if (auth.isSignedIn) const SessionSettings(),
              _Section(l.sync_title),
              const SyncSettingsSection(),
              _Section(l.settings_appearance),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(l.settings_language),
                trailing: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [for (final code in supportedLanguageCodes) ButtonSegment(value: code, label: Text(_languageNames[code] ?? code))],
                  selected: {locale.languageCode},
                  onSelectionChanged: (s) => ref.read(localeProvider.notifier).changeLocale(s.first),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.brightness_6_outlined),
                title: Text(l.appbar_theme),
                trailing: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: ThemeMode.system, label: Text(l.theme_system)),
                    ButtonSegment(value: ThemeMode.light, label: Text(l.theme_light)),
                    ButtonSegment(value: ThemeMode.dark, label: Text(l.theme_dark)),
                  ],
                  selected: {themeMode},
                  onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).set(s.first),
                ),
              ),
              _Section(l.settings_labeling),
              SwitchListTile(
                secondary: const Icon(Icons.skip_next_outlined),
                title: Text(l.labeling_autoAdvance),
                value: ref.watch(autoAdvanceProvider),
                onChanged: (v) => ref.read(autoAdvanceProvider.notifier).set(v),
              ),
              _Section(l.ai_autoLabel),
              ListTile(
                key: const Key('settings-ai-model'),
                leading: const Icon(Icons.auto_awesome_outlined),
                title: Text(l.ai_defaultModel),
                subtitle: Text(l.ai_modelHint),
                trailing: DropdownButton<String>(
                  value: aiSettings.model,
                  underline: const SizedBox.shrink(),
                  items: [for (final m in autoLabelModels) DropdownMenuItem(value: m, child: Text(autoLabelModelName(m)))],
                  onChanged: (v) {
                    if (v != null) ref.read(autoLabelSettingsProvider.notifier).setModel(v);
                  },
                ),
              ),
              ListTile(
                leading: const Icon(Icons.key_outlined),
                title: Text(aiSettings.apiKey.isEmpty ? l.ai_keyNone : l.ai_keySaved),
                trailing: aiSettings.apiKey.isEmpty
                    ? null
                    : TextButton(onPressed: () => ref.read(autoLabelSettingsProvider.notifier).forgetKey(), child: Text(l.ai_forgetKey)),
              ),
              _Section(l.settings_about),
              ListTile(leading: const Icon(Icons.info_outline), title: const Text('ZAE Labeler'), subtitle: Text(l.app_title)),
              if (isDev) ListTile(leading: const Icon(Icons.build_outlined), title: Text(l.settings_build), subtitle: Text(DevBuildBadge.label)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  const _Section(this.title);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(title, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
    );
  }
}

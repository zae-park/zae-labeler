// lib/src/features/auth/presentation/session_settings.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../core/di/providers.dart';
import '../application/session_hooks.dart';
import '../application/session_policy.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

String sessionLengthLabel(AppLocalizations l, SessionLength v) => switch (v) {
  SessionLength.browser => l.session_browser,
  SessionLength.days1 => l.session_days1,
  SessionLength.days7 => l.session_days7,
  SessionLength.days30 => l.session_days30,
  SessionLength.forever => l.session_forever,
};

/// 설정 › 계정: 로그인 유지 기간, 로그아웃할 때 이 기기 데이터 지우기.
class SessionSettings extends ConsumerStatefulWidget {
  const SessionSettings({super.key});

  @override
  ConsumerState<SessionSettings> createState() => _SessionSettingsState();
}

class _SessionSettingsState extends ConsumerState<SessionSettings> {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final prefs = ref.read(userPreferenceServiceProvider);
    final length = SessionLength.parse(prefs.sessionLength);
    final canClear = ref.watch(canClearOnSignOutProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(LucideIcons.timer),
          title: Text(l.session_title),
          subtitle: Text(l.session_hint),
          trailing: MenuChip<SessionLength>(
            key: const ValueKey('session-length'),
            value: length,
            items: {for (final v in SessionLength.available()) v: sessionLengthLabel(l, v)},
            onChanged: (v) async {
              await setSessionLength(ref, v);
              if (mounted) setState(() {});
            },
          ),
        ),
        SwitchListTile(
          key: const ValueKey('clear-on-sign-out'),
          secondary: const Icon(LucideIcons.eraser),
          title: Text(l.session_clearOnSignOut),
          subtitle: Text(canClear ? l.session_clearHint : l.session_clearNeedsSync),
          value: canClear && prefs.clearOnSignOut,
          onChanged: canClear
              ? (v) async {
                  await prefs.setClearOnSignOut(v);
                  if (mounted) setState(() {});
                }
              : null,
        ),
      ],
    );
  }
}

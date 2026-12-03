// lib/src/features/auth/session/session_settings.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/common/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../core/di/providers.dart';
import '../../sync/cloud_sync_provider.dart';
import 'session_policy.dart';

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
    final canClear = ref.watch(cloudSyncProvider).active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(Icons.timer_outlined),
          title: Text(l.session_title),
          subtitle: Text(l.session_hint),
          trailing: DropdownButton<SessionLength>(
            key: const ValueKey('session-length'),
            value: length,
            underline: const SizedBox.shrink(),
            items: [for (final v in SessionLength.available()) DropdownMenuItem(value: v, child: Text(sessionLengthLabel(l, v)))],
            onChanged: (v) async {
              if (v == null) return;
              await setSessionLength(ref, v);
              if (mounted) setState(() {});
            },
          ),
        ),
        SwitchListTile(
          key: const ValueKey('clear-on-sign-out'),
          secondary: const Icon(Icons.cleaning_services_outlined),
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

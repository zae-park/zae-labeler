// app.dart
//
// 앱의 **스켈레톤**을 정의합니다.
// - bootstrap() 완료 후 루트 ProviderScope에 런타임 핸들을 override로 주입
// - MaterialApp (테마, 로케일, 로컬라이제이션, 라우팅)
// - 라우팅은 AppRouter로 위임
//
// 저장은 항상 로컬(기기)이고, 로그인 + 클라우드 동기화가 켜져 있으면 authStorageSyncProvider·cloudSyncLifecycleProvider가 동기화합니다.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';

import 'app_router.dart';
import 'bootstrap.dart';
import '../core/di/providers.dart';
import '../features/agent/agent.dart' show AgentProposalHost;
import '../features/agent/application/agent_bridge_provider.dart';
import '../features/auth/application/auth_provider.dart';
import '../features/locale/application/locale_provider.dart';
import '../features/settings/application/theme_mode_provider.dart';
import '../features/auth/application/session_policy.dart';
import '../features/cloud/application/cloud_sync_provider.dart';
import '../features/cloud/cloud.dart' show FeedbackKind, FeedbackTopic, showFeedbackDialog;
import '../features/cloud/application/drive_auto_backup.dart';
import '../shared/ui/widgets/dev_build_badge.dart';
import '../shared/ui/widgets/global_alert.dart';
import '../shared/ui/widgets/font_warmup.dart';
import '../shared/ui/theme/app_theme.dart';
import '../shared/text/keep_words_l10n.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class ZaeLabeler extends StatefulWidget {
  final Locale systemLocale;
  const ZaeLabeler({super.key, required this.systemLocale});

  @override
  State<ZaeLabeler> createState() => _ZaeLabelerState();
}

class _ZaeLabelerState extends State<ZaeLabeler> {
  late Future<BootstrapResult> _boot;

  @override
  void initState() {
    super.initState();
    _boot = bootstrap(systemLocale: widget.systemLocale);
    // 오류 알림에서 바로 문제를 알릴 수 있게(의견 창, 오류 문장을 채워서)
    GlobalAlertManager.reportProblem = (ctx, message) =>
        showFeedbackDialog(ctx, kind: FeedbackKind.problem, topic: FeedbackTopic.error, initialText: AppLocalizations.of(ctx)!.feedback_errorText(message));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<BootstrapResult>(
      future: _boot,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            home: const Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        }
        if (snap.hasError) {
          return MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            locale: widget.systemLocale,
            supportedLocales: [for (final code in supportedLanguageCodes) Locale(code)],
            localizationsDelegates: const [KeepWordsLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
            home: _StartFailed(
              error: snap.error!,
              onRetry: () => setState(() => _boot = bootstrap(systemLocale: widget.systemLocale)),
            ),
          );
        }
        return ProviderScope(overrides: snap.data!.overrides, child: const _App());
      },
    );
  }
}

/// 화면 어디서든(예: PC 에이전트 제안 카드) 화면을 열 때 씁니다.
final _navigatorKey = GlobalKey<NavigatorState>();

class _App extends ConsumerWidget {
  const _App();

  static Route<dynamic> _route(WidgetRef ref, RouteSettings settings) =>
      AppRouter.onGenerateRoute(settings, isSignedIn: ref.read(authProvider).isSignedIn, isGuest: ref.read(userPreferenceServiceProvider).guestMode);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 로그인 시 동기화 + 탭 숨김 시 올리기
    ref.watch(authStorageSyncProvider);
    ref.watch(cloudSyncLifecycleProvider);
    ref.watch(driveAutoBackupProvider);
    ref.watch(sessionGuardProvider);
    // 에이전트 연결(켜 두면 화면과 상관없이 유지)
    ref.watch(agentBridgeProvider);
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'ZAE Labeler',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      navigatorKey: _navigatorKey,
      builder: (context, child) {
        // 오류 알림의 "알리기" 버튼 글(언어가 바뀌면 다시 씀)
        GlobalAlertManager.reportLabel = AppLocalizations.of(context)?.feedback_report ?? GlobalAlertManager.reportLabel;
        return FontWarmup(
          child: DevBuildBadge(
            child: AgentProposalHost(navigatorKey: _navigatorKey, child: child ?? const SizedBox.shrink()),
          ),
        );
      },

      // 🌐 로케일
      locale: locale,
      supportedLocales: [for (final code in supportedLanguageCodes) Locale(code)],
      localizationsDelegates: const [
        KeepWordsLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      // 🧭 라우팅 (가드 판단 시점의 로그인 상태를 읽음)
      onGenerateRoute: (settings) => _route(ref, settings),
      onUnknownRoute: (settings) => _route(ref, settings),
    );
  }
}

/// 부팅 실패 화면: 원인과 다시 시도 버튼.
class _StartFailed extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const _StartFailed({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.circleAlert, size: 48, color: theme.colorScheme.error),
                const SizedBox(height: 16),
                Text(l.app_startFailed, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                SelectableText('$error', style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
                const SizedBox(height: 24),
                FilledButton.icon(onPressed: onRetry, icon: const Icon(LucideIcons.refreshCw), label: Text(l.common_retry)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

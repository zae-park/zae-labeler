// lib/src/views/pages/splash_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/common/i18n.dart';

import '../../core/di/providers.dart';
import '../../features/auth/providers/auth_provider.dart';

/// 시작 화면(운영 빌드에서 로그인 전): 로고와 로그인 카드를 바로 보여 줍니다.
/// - Google / GitHub 로그인 → 프로젝트 목록
/// - 로그인 없이 시작 → 이 브라우저에만 저장하며 앱 안에서 바로 사용(선택은 기억)
/// - 다른 경로로 로그인이 복원되면(새로고침 등) 자동으로 목록으로 이동
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _busy = false;

  void _goHome() {
    if (mounted) Navigator.pushReplacementNamed(context, '/project_list');
  }

  Future<void> _signIn(Future<void> Function() signIn) async {
    setState(() => _busy = true);
    try {
      await signIn();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (ref.read(authProvider).isSignedIn) _goHome();
  }

  Future<void> _continueAsGuest() async {
    await ref.read(userPreferenceServiceProvider).setGuestMode(true);
    _goHome();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.isSignedIn != true && next.isSignedIn && !_busy) _goHome();
    });
    final l = context.l10n;
    final auth = ref.watch(authProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: ColoredBox(
                        color: Colors.black,
                        child: Image.asset('assets/zae-splash2.gif', width: 160, height: 160, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'ZAE Labeler',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l.splash_tagline,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 32),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (auth.conflictingEmail != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: scheme.errorContainer, borderRadius: BorderRadius.circular(8)),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.info_outline, color: scheme.onErrorContainer),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(l.splash_conflict(auth.conflictingEmail!), style: TextStyle(color: scheme.onErrorContainer)),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          Text(l.account_syncInfo, style: theme.textTheme.bodyMedium),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
                            label: Text(l.account_google),
                            onPressed: _busy ? null : () => _signIn(ref.read(authProvider.notifier).signInWithGoogle),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.code_rounded),
                            label: Text(l.account_github),
                            onPressed: _busy ? null : () => _signIn(ref.read(authProvider.notifier).signInWithGitHub),
                          ),
                          if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
                          const Divider(height: 32),
                          TextButton(onPressed: _busy ? null : _continueAsGuest, child: Text(l.splash_continueGuest)),
                          Text(
                            l.splash_guestInfo,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

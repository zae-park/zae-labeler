// lib/src/views/pages/splash_page.dart
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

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
    final note = theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: SoftBackdrop()),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Rise(order: 0, child: Center(child: _LogoTile())),
                      const SizedBox(height: 24),
                      _Rise(
                        order: 1,
                        child: Text(
                          'ZAE Labeler',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _Rise(
                        order: 2,
                        child: Text(
                          l.splash_tagline,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _Rise(
                        order: 2,
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _Pill(icon: Icons.label_outline_rounded, text: l.splash_featClassify),
                            _Pill(icon: Icons.crop_free_rounded, text: l.splash_featBox),
                            _Pill(icon: Icons.brush_outlined, text: l.splash_featSeg),
                            _Pill(icon: Icons.smart_toy_outlined, text: l.splash_featAgent),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      _Rise(
                        order: 3,
                        child: _GlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (auth.conflictingEmail != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(color: scheme.errorContainer, borderRadius: BorderRadius.circular(14)),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.info_outline_rounded, color: scheme.onErrorContainer),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(l.splash_conflict(auth.conflictingEmail!), style: TextStyle(color: scheme.onErrorContainer)),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              FilledButton.icon(
                                style: _big,
                                icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
                                label: Text(l.account_google),
                                onPressed: _busy ? null : () => _signIn(ref.read(authProvider.notifier).signInWithGoogle),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                style: _big,
                                icon: const Icon(Icons.code_rounded),
                                label: Text(l.account_github),
                                onPressed: _busy ? null : () => _signIn(ref.read(authProvider.notifier).signInWithGitHub),
                              ),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 200),
                                child: _busy
                                    ? const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator())
                                    : const SizedBox(width: double.infinity),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 1),
                                    child: Icon(Icons.sync_rounded, size: 15, color: scheme.onSurfaceVariant),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(child: Text(l.account_syncInfo, style: note)),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                child: Row(
                                  children: [
                                    const Expanded(child: Divider()),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      child: Text(l.splash_or, style: note),
                                    ),
                                    const Expanded(child: Divider()),
                                  ],
                                ),
                              ),
                              FilledButton.tonal(style: _big, onPressed: _busy ? null : _continueAsGuest, child: Text(l.splash_continueGuest)),
                              const SizedBox(height: 10),
                              Text(l.splash_guestInfo, textAlign: TextAlign.center, style: note),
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
        ],
      ),
    );
  }

  static final _big = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
    shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
  );
}

/// 로고: 붓으로 Z를 그리는 애니메이션. 그림이 진한 색이라 다크 모드에서도 밝은 타일 위에 둡니다.
class _LogoTile extends StatelessWidget {
  const _LogoTile();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 128,
      height: 128,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(36),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark ? const [Color(0xFFF4F3FF), Color(0xFFE6E3FF)] : const [Colors.white, Color(0xFFF1EFFF)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: dark ? 0.2 : 0.9), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: dark ? 0.35 : 0.22),
            blurRadius: 40,
            spreadRadius: -4,
            offset: const Offset(0, 16),
          ),
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      alignment: Alignment.center,
      child: Image.asset('assets/zae-splash2.gif', width: 112, height: 90, fit: BoxFit.contain, gaplessPlayback: true),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Pill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.primary),
          const SizedBox(width: 5),
          Text(text, style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// 반투명 카드: 뒤의 색 번짐이 은은하게 비칩니다.
class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.35 : 0.07),
            blurRadius: 40,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: (dark ? scheme.surfaceContainer : Colors.white).withValues(alpha: dark ? 0.72 : 0.78),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: (dark ? Colors.white : Colors.white).withValues(alpha: dark ? 0.08 : 0.9)),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// 순서대로 아래에서 살짝 떠오르며 나타납니다.
class _Rise extends StatelessWidget {
  final int order;
  final Widget child;
  const _Rise({required this.order, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 520 + order * 110),
      curve: Interval(order * 0.12, 1, curve: Curves.easeOutCubic),
      builder: (_, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: c),
      ),
      child: child,
    );
  }
}

/// 브랜드 색(보라·분홍·노랑)이 천천히 떠다니는 부드러운 배경.
class SoftBackdrop extends StatefulWidget {
  const SoftBackdrop({super.key});

  @override
  State<SoftBackdrop> createState() => _SoftBackdropState();
}

class _SoftBackdropState extends State<SoftBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 18))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final a = dark ? 0.22 : 0.30;
    final blobs = [
      (const Color(0xFF6D5DF6), const Alignment(-0.9, -0.8), 0.0),
      (const Color(0xFFF472B6), const Alignment(0.95, -0.35), 2.1),
      (const Color(0xFFFBBF24), const Alignment(-0.6, 0.95), 4.2),
    ];
    return RepaintBoundary(
      child: ColoredBox(
        color: theme.colorScheme.surface,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) {
            final t = _c.value * 2 * math.pi;
            return Stack(
              children: [
                for (final (color, at, phase) in blobs)
                  Align(
                    alignment: Alignment(at.x + 0.12 * math.sin(t + phase), at.y + 0.1 * math.cos(t + phase)),
                    child: FractionallySizedBox(
                      widthFactor: 0.9,
                      heightFactor: 0.7,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [
                              color.withValues(alpha: a),
                              color.withValues(alpha: 0),
                            ],
                            stops: const [0, 0.7],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

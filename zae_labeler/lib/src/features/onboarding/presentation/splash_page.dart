// lib/src/features/onboarding/presentation/splash_page.dart
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../core/di/providers.dart';
import '../../../shared/ui/widgets/brand_icons.dart';
import '../../../shared/ui/widgets/zae_logo.dart';
import '../../auth/auth.dart';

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
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Rise(order: 0, child: Center(child: ZaeLogo())),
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
                        child: Column(
                          children: [
                            Text(
                              l.splash_tagline,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l.splash_subline,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _Rise(
                        order: 2,
                        child: _FeaturePills(
                          items: [
                            (Icons.label_outline_rounded, l.splash_featClassify),
                            (Icons.crop_free_rounded, l.splash_featBox),
                            (Icons.pentagon_outlined, l.splash_featPolygon),
                            (Icons.scatter_plot_outlined, l.splash_featKeypoint),
                            (Icons.brush_outlined, l.splash_featSeg),
                            (Icons.show_chart_rounded, l.splash_featTimeseries),
                            (Icons.group_outlined, l.splash_featCollab),
                            (Icons.fact_check_outlined, l.splash_featReview),
                            (Icons.smart_toy_outlined, l.splash_featAgent),
                            (Icons.ios_share_rounded, l.splash_featExport),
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
                              _BrandButton(
                                key: const ValueKey('signin-google'),
                                brand: _Brand.google,
                                label: l.account_google,
                                onPressed: _busy ? null : () => _signIn(ref.read(authProvider.notifier).signInWithGoogle),
                              ),
                              const SizedBox(height: 10),
                              _BrandButton(
                                key: const ValueKey('signin-github'),
                                brand: _Brand.github,
                                label: l.account_github,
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
                              _Springy(
                                enabled: !_busy,
                                child: FilledButton.tonalIcon(
                                  style: _big,
                                  onPressed: _busy ? null : _continueAsGuest,
                                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                                  label: Text(l.splash_continueGuest),
                                ),
                              ),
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

/// 기능 알약 목록. 좁은 화면(모바일)에서는 앞의 몇 개만 보이고 "+N"으로 펼칩니다.
class _FeaturePills extends StatefulWidget {
  final List<(IconData, String)> items;
  const _FeaturePills({required this.items});

  @override
  State<_FeaturePills> createState() => _FeaturePillsState();
}

class _FeaturePillsState extends State<_FeaturePills> {
  static const _collapsedCount = 5;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 480;
    final items = widget.items;
    final shown = narrow && !_expanded ? items.take(_collapsedCount).toList() : items;
    final hidden = items.length - shown.length;
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (i, (icon, text)) in shown.indexed) _Pill(order: i, icon: icon, text: text),
          if (narrow && hidden > 0) _Pill(order: shown.length, icon: Icons.add_rounded, text: '$hidden', onTap: () => setState(() => _expanded = true)),
          if (narrow && _expanded && items.length > _collapsedCount)
            _Pill(order: 0, icon: Icons.expand_less_rounded, text: '', onTap: () => setState(() => _expanded = false)),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final int order;
  final IconData icon;
  final String text;
  final VoidCallback? onTap;
  const _Pill({required this.order, required this.icon, required this.text, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // 하나씩 톡톡 튀어나옵니다.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 800 + order * 70),
      curve: Interval((350 + order * 70) / (800 + order * 70), 1, curve: Curves.easeOutBack),
      builder: (_, t, c) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.scale(scale: 0.6 + 0.4 * t, child: c),
      ),
      child: onTap == null
          ? _pill(theme, scheme)
          : Material(
              type: MaterialType.transparency,
              child: InkWell(borderRadius: BorderRadius.circular(999), onTap: onTap, child: _pill(theme, scheme)),
            ),
    );
  }

  Widget _pill(ThemeData theme, ColorScheme scheme) {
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
          if (text.isNotEmpty) ...[
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          ],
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

enum _Brand { google, github }

/// 각 회사의 로그인 버튼 안내를 따른 버튼.
/// - Google: 라이트=흰 바탕·회색 테두리, 다크=#131314 바탕
/// - GitHub: 라이트=#24292F 바탕·흰 글자, 다크=밝은 바탕·검은 글자
class _BrandButton extends StatelessWidget {
  final _Brand brand;
  final String label;
  final VoidCallback? onPressed;
  const _BrandButton({super.key, required this.brand, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (Color bg, Color fg, Color edge) = switch ((brand, dark)) {
      (_Brand.google, false) => (Colors.white, const Color(0xFF1F1F1F), const Color(0xFFDADCE0)),
      (_Brand.google, true) => (const Color(0xFF131314), const Color(0xFFE3E3E3), const Color(0xFF8E918F)),
      (_Brand.github, false) => (const Color(0xFF24292F), Colors.white, const Color(0xFF24292F)),
      (_Brand.github, true) => (const Color(0xFFF0F3F6), const Color(0xFF1F2328), const Color(0xFFF0F3F6)),
    };
    final icon = brand == _Brand.google ? const GoogleLogo(size: 20) : GitHubMark(size: 20, color: fg);
    return _Springy(
      enabled: onPressed != null,
      child: OutlinedButton(
        onPressed: onPressed,
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? bg.withValues(alpha: 0.5) : bg),
          foregroundColor: WidgetStatePropertyAll(fg),
          overlayColor: WidgetStatePropertyAll(fg.withValues(alpha: 0.06)),
          side: WidgetStatePropertyAll(BorderSide(color: edge)),
          textStyle: const WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(width: 10),
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}

/// 마우스를 올리면 살짝 떠오르고, 누르면 살짝 눌립니다.
class _Springy extends StatefulWidget {
  final Widget child;
  final bool enabled;
  const _Springy({required this.child, this.enabled = true});

  @override
  State<_Springy> createState() => _SpringyState();
}

class _SpringyState extends State<_Springy> {
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final on = widget.enabled;
    final scale = on && _down ? 0.97 : 1.0;
    final lift = on && _hover && !_down ? -2.0 : 0.0;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = _down = false),
      child: Listener(
        onPointerDown: (_) => setState(() => _down = true),
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, lift, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [if (on && _hover && !_down) BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: AnimatedScale(scale: scale, duration: const Duration(milliseconds: 110), child: widget.child),
        ),
      ),
    );
  }
}

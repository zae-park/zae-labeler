// lib/src/shared/ui/widgets/zae_logo.dart
//
// ZAE 로고: 붓으로 Z를 그리는 벡터 애니메이션(Lottie)을 브랜드 그라데이션으로 칠합니다.
// 타일은 테마를 따라갑니다(라이트=흰색, 다크=검은색). 누르면 다시 그립니다.
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

/// 로고 그라데이션: 보라 → 분홍 → 노랑
const zaeBrandGradient = [Color(0xFF6D5DF6), Color(0xFFE85AAD), Color(0xFFF7B733)];

class ZaeLogo extends StatefulWidget {
  final double size;
  const ZaeLogo({super.key, this.size = 128});

  @override
  State<ZaeLogo> createState() => _ZaeLogoState();
}

class _ZaeLogoState extends State<ZaeLogo> with TickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(vsync: this);

  /// 다 그린 뒤: 살짝 떠 있고, 가끔 빛이 훑고 지나갑니다.
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));

  @override
  void initState() {
    super.initState();
    _draw.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) _idle.repeat();
    });
  }

  @override
  void dispose() {
    _draw.dispose();
    _idle.dispose();
    super.dispose();
  }

  void _replay() {
    _idle.stop();
    _idle.value = 0;
    _draw.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final s = widget.size;
    final tile = dark ? const [Color(0xFF1E1D2B), Color(0xFF121219)] : const [Colors.white, Color(0xFFF3F1FF)];

    final lottie = Lottie.asset(
      'assets/zae-splash.json',
      controller: _draw,
      fit: BoxFit.contain,
      delegates: LottieDelegates(
        values: [
          ValueDelegate.color(const ['**'], value: Colors.white),
        ],
      ),
      onLoaded: (c) {
        _draw.duration = c.duration * 1.4; // 붓질이 눈에 보이도록 조금 천천히
        _draw.forward();
      },
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: _replay,
        child: AnimatedBuilder(
          animation: _idle,
          builder: (_, child) {
            final t = _idle.value;
            // 위아래로 아주 살짝 떠 있음
            final bob = -3 * Curves.easeInOut.transform(t < 0.5 ? t * 2 : 2 - t * 2);
            return Transform.translate(offset: Offset(0, bob), child: child);
          },
          child: Container(
            width: s,
            height: s,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(s * 0.28),
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: tile),
              border: Border.all(color: dark ? Colors.white.withValues(alpha: 0.09) : Colors.white, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: dark ? 0.38 : 0.22),
                  blurRadius: s * 0.32,
                  spreadRadius: -4,
                  offset: Offset(0, s * 0.12),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.4 : 0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(s * 0.28),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // 원본 화면(2500×2000)에서 Z는 가운데 일부라, 키워서 타일을 채우고 그라데이션도 Z 범위에 맞춥니다.
                  ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (r) =>
                        const LinearGradient(begin: Alignment(-0.42, -0.5), end: Alignment(0.42, 0.5), colors: zaeBrandGradient).createShader(r),
                    child: Transform.scale(scale: 2.05, child: lottie),
                  ),
                  // 빛 한 줄기가 비스듬히 지나감
                  AnimatedBuilder(
                    animation: _idle,
                    builder: (_, _) {
                      final t = (_idle.value - 0.55) / 0.3; // 주기의 일부에서만
                      if (t <= 0 || t >= 1) return const SizedBox.shrink();
                      return IgnorePointer(
                        child: FractionalTranslation(
                          translation: Offset(-1.2 + 2.4 * Curves.easeInOut.transform(t), 0),
                          child: Transform.rotate(
                            angle: 0.35,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.white.withValues(alpha: 0),
                                    Colors.white.withValues(alpha: dark ? 0.12 : 0.55),
                                    Colors.white.withValues(alpha: 0),
                                  ],
                                  stops: const [0.35, 0.5, 0.65],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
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

// lib/src/shared/ui/guide/guide_dialog.dart
//
// 사용법 안내 창: 몇 장의 단계(움직이는 그림 + 짧은 설명)를 넘겨 봅니다.
// 터치 환경이면 터치 설명, 아니면 마우스 설명과 단축키를 함께 보여 줍니다.
import 'package:material_ui/material_ui.dart';

import '../i18n.dart';
import '../platform.dart';
import '../widgets/key_cap.dart';
import 'guide_painter.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 진행도 [t]와 입력 환경으로 그림을 만듭니다.
typedef GuideSceneBuilder = GuidePainter Function(double t, bool touch, ThemeData theme);

/// 안내 한 장. [keys]는 마우스·키보드 환경에서만 보여 줍니다.
class GuideStep {
  /// 그림 이름(테스트·키에 씁니다)
  final String id;
  final GuideSceneBuilder scene;
  final String title;
  final String body;
  final String? bodyDesktop;
  final List<String> keys;
  const GuideStep(this.id, this.scene, this.title, this.body, {this.bodyDesktop, this.keys = const []});
}

/// 사용법 안내를 엽니다.
Future<void> showGuide(BuildContext context, {required List<GuideStep> steps, String? title}) {
  return showDialog<void>(
    context: context,
    builder: (context) => GuideDialog(steps: steps, title: title),
  );
}

/// 화면 머리말에 두는 사용법(?) 버튼
class GuideButton extends StatelessWidget {
  final VoidCallback onPressed;
  const GuideButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) =>
      IconButton(key: const Key('guide-button'), icon: const Icon(LucideIcons.circleQuestionMark), tooltip: context.l10n.guide_title, onPressed: onPressed);
}

class GuideDialog extends StatefulWidget {
  final List<GuideStep> steps;
  final String? title;

  /// 테스트용: 터치 환경 여부를 정합니다(없으면 화면에서 판단).
  final bool? touch;

  const GuideDialog({super.key, required this.steps, this.title, this.touch});

  @override
  State<GuideDialog> createState() => _GuideDialogState();
}

class _GuideDialogState extends State<GuideDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat();
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _anim.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _go(int page) {
    _pages.animateToPage(page, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final touch = widget.touch ?? isTouchPlatform(context);
    final steps = widget.steps;
    final last = _page == steps.length - 1;
    final narrow = MediaQuery.sizeOf(context).width < 480;

    return Dialog(
      key: const Key('guide-dialog'),
      insetPadding: EdgeInsets.symmetric(horizontal: narrow ? 12 : 40, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 머리: 제목 + 단계 + 닫기
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              child: Row(
                children: [
                  Icon(LucideIcons.graduationCap, size: 20, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title ?? l.guide_title,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text('${_page + 1} / ${steps.length}', style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
                  IconButton(tooltip: l.common_close, icon: const Icon(LucideIcons.x), onPressed: () => Navigator.pop(context)),
                ],
              ),
            ),
            Flexible(
              child: SizedBox(
                height: narrow ? 330 : 436,
                child: PageView.builder(
                  controller: _pages,
                  itemCount: steps.length,
                  onPageChanged: (p) => setState(() => _page = p),
                  itemBuilder: (context, i) => _StepView(step: steps[i], anim: _anim, touch: touch),
                ),
              ),
            ),
            // 점 + 버튼
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 16, 14),
              child: Row(
                children: [
                  TextButton(
                    key: const Key('guide-back'),
                    onPressed: _page == 0 ? () => Navigator.pop(context) : () => _go(_page - 1),
                    child: Text(_page == 0 ? l.guide_skip : l.guide_prev),
                  ),
                  // 버튼 글이 긴 언어(스페인어·힌디어 등)에서는 점을 줄여 넣습니다.
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < steps.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == _page ? 18 : 6,
                              height: 6,
                              decoration: BoxDecoration(color: i == _page ? scheme.primary : scheme.outlineVariant, borderRadius: BorderRadius.circular(3)),
                            ),
                        ],
                      ),
                    ),
                  ),
                  FilledButton(
                    key: const Key('guide-next'),
                    onPressed: last ? () => Navigator.pop(context) : () => _go(_page + 1),
                    child: Text(last ? l.guide_done : l.guide_next),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepView extends StatelessWidget {
  final GuideStep step;
  final Animation<double> anim;
  final bool touch;

  const _StepView({required this.step, required this.anim, required this.touch});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final body = !touch && step.bodyDesktop != null ? step.bodyDesktop! : step.body;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: DecoratedBox(
              decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: anim,
                  builder: (context, _) => CustomPaint(key: ValueKey('guide-scene-${step.id}'), painter: step.scene(anim.value, touch, theme)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(step.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(body, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant, height: 1.45)),
          if (!touch && step.keys.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final k in step.keys) KeyCap(k)]),
          ],
        ],
      ),
    );
  }
}

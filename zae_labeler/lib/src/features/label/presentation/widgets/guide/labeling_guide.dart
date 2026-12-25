// lib/src/features/label/presentation/widgets/guide/labeling_guide.dart
//
// 라벨링 사용법 안내: 라벨링 종류마다 몇 장의 단계(움직이는 그림 + 짧은 설명)를 넘겨 봅니다.
// 터치 환경이면 손가락 그림과 터치 설명, 아니면 커서 그림과 단축키를 함께 보여 줍니다.
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/models/label/label_taxonomy.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../quick_menu.dart' show isTouchPlatform;
import '../shortcut_help_dialog.dart' show KeyCap;
import 'guide_scenes.dart';

/// 안내 한 장. [keys]는 마우스·키보드 환경에서만 보여 줍니다.
class GuideStep {
  final GuideScene scene;
  final String title;
  final String body;
  final String? bodyDesktop;
  final List<String> keys;
  const GuideStep(this.scene, this.title, this.body, {this.bodyDesktop, this.keys = const []});
}

/// 라벨링 종류별 안내 단계. 그림이 있는 종류는 끝에 "확대"와 "다음 항목" 단계를 붙입니다.
List<GuideStep> guideStepsFor(LabelKind kind, AppLocalizations l) {
  final zoom = GuideStep(GuideScene.zoom, l.guide_zoom_t, l.guide_zoom_bTouch, bodyDesktop: l.guide_zoom_bDesktop);
  final nav = GuideStep(GuideScene.nav, l.guide_nav_t, l.guide_nav_bTouch, bodyDesktop: l.guide_nav_bDesktop, keys: const ['←', '→', 'N', '?']);
  return switch (kind) {
    LabelKind.box => [
      GuideStep(GuideScene.boxDraw, l.guide_box1_t, l.guide_box1_b, keys: const ['1–9']),
      GuideStep(GuideScene.boxTag, l.guide_box2_t, l.guide_box2_b),
      GuideStep(GuideScene.boxSelect, l.guide_box3_t, l.guide_box3_b, keys: const ['Alt+←↑→↓', 'Del', 'Esc']),
      GuideStep(GuideScene.boxOverlap, l.guide_box4_t, l.guide_box4_b),
      GuideStep(GuideScene.boxReview, l.guide_box5_t, l.guide_box5_b, keys: const ['Tab', 'Shift+Tab']),
      zoom,
      nav,
    ],
    LabelKind.polygon => [
      GuideStep(GuideScene.polyDraw, l.guide_poly1_t, l.guide_poly1_b, keys: const ['Enter', 'Esc']),
      GuideStep(GuideScene.polyEdit, l.guide_poly2_t, l.guide_poly2_b, keys: const ['Del']),
      zoom,
      nav,
    ],
    LabelKind.point => [
      GuideStep(GuideScene.pointPlace, l.guide_point1_t, l.guide_point1_b, keys: const ['N']),
      GuideStep(GuideScene.pointMove, l.guide_point2_t, l.guide_point2_b, keys: const ['H', 'Del']),
      zoom,
      nav,
    ],
    LabelKind.mask => [
      GuideStep(GuideScene.brush, l.guide_mask1_t, l.guide_mask1_b, keys: const ['B', 'E', '[', ']']),
      GuideStep(GuideScene.fill, l.guide_mask2_t, l.guide_mask2_b, keys: const ['G', 'L', 'Enter']),
      zoom,
      nav,
    ],
    LabelKind.item || LabelKind.pair => [
      GuideStep(GuideScene.classify, l.guide_cls1_t, l.guide_cls1_b, keys: const ['1–9']),
      nav,
    ],
    LabelKind.textSpan => [
      GuideStep(GuideScene.textSelect, l.guide_text1_t, l.guide_text1_b, keys: const ['1–9', 'Enter']),
      GuideStep(GuideScene.textEdit, l.guide_text2_t, l.guide_text2_b, keys: const ['Del']),
      nav,
    ],
    LabelKind.timeSpan => [
      GuideStep(GuideScene.seriesSelect, l.guide_series1_t, l.guide_series1_b, keys: const ['1–9']),
      GuideStep(GuideScene.seriesEdit, l.guide_series2_t, l.guide_series2_b, keys: const ['Del']),
      nav,
    ],
  };
}

/// 사용법 안내를 엽니다.
Future<void> showLabelingGuide(BuildContext context, LabelKind kind) {
  return showDialog<void>(
    context: context,
    builder: (context) => LabelingGuideDialog(kind: kind),
  );
}

class LabelingGuideDialog extends StatefulWidget {
  final LabelKind kind;

  /// 테스트용: 터치 환경 여부를 정합니다(없으면 화면에서 판단).
  final bool? touch;

  const LabelingGuideDialog({super.key, required this.kind, this.touch});

  @override
  State<LabelingGuideDialog> createState() => _LabelingGuideDialogState();
}

class _LabelingGuideDialogState extends State<LabelingGuideDialog> with SingleTickerProviderStateMixin {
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
    final steps = guideStepsFor(widget.kind, l);
    final classes = l.guide_sampleClasses.split(',');
    final last = _page == steps.length - 1;
    final narrow = MediaQuery.sizeOf(context).width < 480;

    return Dialog(
      key: const Key('labeling-guide'),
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
                  Icon(Icons.school_outlined, size: 20, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(l.guide_title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  Text('${_page + 1} / ${steps.length}', style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
                  IconButton(tooltip: l.common_close, icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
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
                  itemBuilder: (context, i) => _StepView(step: steps[i], anim: _anim, touch: touch, classes: classes),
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
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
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
  final List<String> classes;

  const _StepView({required this.step, required this.anim, required this.touch, required this.classes});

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
              decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(14)),
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: anim,
                  builder: (context, _) => CustomPaint(
                    key: ValueKey('guide-scene-${step.scene.name}'),
                    painter: GuideScenePainter(
                      scene: step.scene,
                      t: anim.value,
                      touch: touch,
                      scheme: scheme,
                      classes: classes,
                      textStyle: theme.textTheme.labelSmall ?? const TextStyle(),
                    ),
                  ),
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

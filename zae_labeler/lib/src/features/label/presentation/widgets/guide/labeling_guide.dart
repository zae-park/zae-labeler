// lib/src/features/label/presentation/widgets/guide/labeling_guide.dart
//
// 라벨링 사용법 안내: 라벨링 종류마다 몇 장의 단계(움직이는 그림 + 짧은 설명)를 넘겨 봅니다.
import 'package:zae_labeler/src/shared/ui/guide/work_cycle_guide.dart' show workCycleGuideStep;
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/models/label/label_taxonomy.dart';
import 'package:zae_labeler/src/shared/ui/guide/guide_dialog.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import 'guide_scenes.dart';

/// 라벨링 종류별 안내 단계. 그림이 있는 종류는 끝에 "확대"와 "다음 항목" 단계를 붙입니다.
List<GuideStep> guideStepsFor(LabelKind kind, AppLocalizations l) {
  final classes = l.guide_sampleClasses.split(',');
  GuideStep step(GuideScene scene, String title, String body, {String? bodyDesktop, List<String> keys = const []}) => GuideStep(
    scene.name,
    (t, touch, theme) => GuideScenePainter(
      scene: scene,
      t: t,
      touch: touch,
      scheme: theme.colorScheme,
      classes: classes,
      textStyle: theme.textTheme.labelSmall ?? const TextStyle(),
    ),
    title,
    body,
    bodyDesktop: bodyDesktop,
    keys: keys,
  );
  final zoom = step(GuideScene.zoom, l.guide_zoom_t, l.guide_zoom_bTouch, bodyDesktop: l.guide_zoom_bDesktop);
  final nav = step(GuideScene.nav, l.guide_nav_t, l.guide_nav_bTouch, bodyDesktop: l.guide_nav_bDesktop, keys: const ['←', '→', 'N', '?']);
  // 마지막 장: 라벨링이 검수까지 어떻게 이어지는지(작업 흐름)
  final steps = switch (kind) {
    LabelKind.box => [
      step(GuideScene.boxDraw, l.guide_box1_t, l.guide_box1_b, keys: const ['1–9']),
      step(GuideScene.boxTag, l.guide_box2_t, l.guide_box2_b),
      step(GuideScene.boxSelect, l.guide_box3_t, l.guide_box3_b, keys: const ['Alt+←↑→↓', 'Del', 'Esc']),
      step(GuideScene.boxOverlap, l.guide_box4_t, l.guide_box4_b),
      step(GuideScene.boxReview, l.guide_box5_t, l.guide_box5_b, keys: const ['Tab', 'Shift+Tab']),
      zoom,
      nav,
    ],
    LabelKind.polygon => [
      step(GuideScene.polyDraw, l.guide_poly1_t, l.guide_poly1_b, keys: const ['Enter', 'Esc']),
      step(GuideScene.polyEdit, l.guide_poly2_t, l.guide_poly2_b, keys: const ['Del']),
      zoom,
      nav,
    ],
    LabelKind.point => [
      step(GuideScene.pointPlace, l.guide_point1_t, l.guide_point1_b, keys: const ['N']),
      step(GuideScene.pointMove, l.guide_point2_t, l.guide_point2_b, keys: const ['H', 'Del']),
      zoom,
      nav,
    ],
    LabelKind.mask => [
      step(GuideScene.brush, l.guide_mask1_t, l.guide_mask1_b, keys: const ['B', 'E', '[', ']']),
      step(GuideScene.fill, l.guide_mask2_t, l.guide_mask2_b, keys: const ['G', 'L', 'Enter']),
      zoom,
      nav,
    ],
    LabelKind.item || LabelKind.pair => [
      step(GuideScene.classify, l.guide_cls1_t, l.guide_cls1_b, keys: const ['1–9']),
      nav,
    ],
    LabelKind.textSpan => [
      step(GuideScene.textSelect, l.guide_text1_t, l.guide_text1_b, keys: const ['1–9', 'Enter']),
      step(GuideScene.textEdit, l.guide_text2_t, l.guide_text2_b, keys: const ['Del']),
      nav,
    ],
    LabelKind.timeSpan => [
      step(GuideScene.seriesSelect, l.guide_series1_t, l.guide_series1_b, keys: const ['1–9']),
      step(GuideScene.seriesEdit, l.guide_series2_t, l.guide_series2_b, keys: const ['Del']),
      nav,
    ],
  };
  return [...steps, workCycleGuideStep(l)];
}

/// 라벨링 사용법 안내를 엽니다.
Future<void> showLabelingGuide(BuildContext context, LabelKind kind) => showGuide(context, steps: guideStepsFor(kind, context.l10n));

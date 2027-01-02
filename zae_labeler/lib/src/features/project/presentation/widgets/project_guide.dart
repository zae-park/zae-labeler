// lib/src/features/project/presentation/widgets/project_guide.dart
//
// 새 프로젝트 만들기 사용법 안내: 이름·종류 → 데이터 → 클래스 → 라벨링 시작.
import 'package:zae_labeler/src/shared/ui/guide/overview_diagrams.dart' show projectOverviewStep;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/shared/ui/guide/guide_dialog.dart';
import 'package:zae_labeler/src/shared/ui/guide/guide_painter.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

enum ProjectGuideScene { basics, data, classes, start }

/// 그림 속 짧은 글자들(화면의 실제 문구를 그대로 씁니다)
class ProjectGuideTexts {
  final String name;
  final String files;
  final String folder;
  final String label;
  final List<String> classes;
  const ProjectGuideTexts({required this.name, required this.files, required this.folder, required this.label, required this.classes});
}

class ProjectGuidePainter extends GuidePainter {
  final ProjectGuideScene scene;
  final ProjectGuideTexts texts;

  ProjectGuidePainter({required this.scene, required this.texts, required super.t, required super.touch, required super.scheme, required super.textStyle});

  @override
  Object get sceneId => scene;

  static const _kindIcons = [LucideIcons.tag, LucideIcons.scan, LucideIcons.pentagon];

  Color _cls(int i) => const [Color(0xFFE53935), Color(0xFF1E88E5), Color(0xFF43A047)][i % 3];

  @override
  void paintScene(Canvas c) {
    drawSurface(c);
    switch (scene) {
      case ProjectGuideScene.basics:
        _basics(c);
      case ProjectGuideScene.data:
        _data(c);
      case ProjectGuideScene.classes:
        _classes(c);
      case ProjectGuideScene.start:
        _start(c);
    }
  }

  void _basics(Canvas c) {
    // 이름 칸: 글자가 한 자씩 써집니다
    final field = const Rect.fromLTWH(20, 14, 280, 30);
    drawCard(c, field, radius: 8);
    final n = (texts.name.length * GuidePainter.seg(t, 0.02, 0.3)).round();
    final typed = texts.name.substring(0, n);
    final sz = drawText(c, typed, Offset(field.left + 10, field.center.dy - 7), size: 11);
    if (t < 0.34 && (t * 12).floor().isEven) {
      c.drawLine(Offset(field.left + 12 + sz.width, field.top + 8), Offset(field.left + 12 + sz.width, field.bottom - 8), Paint()..color = scheme.primary);
    }
    // 종류 목록(실제 화면처럼 세로 카드): 둘째 줄(박스)을 고릅니다
    final chosen = t > 0.62;
    for (var i = 0; i < 3; i++) {
      final r = Rect.fromLTWH(20, 54 + i * 41.0, 280, 36);
      final sel = chosen ? i == 1 : i == 0;
      drawCard(c, r, color: sel ? scheme.primaryContainer.withValues(alpha: 0.7) : null);
      if (sel) {
        c.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(AppTheme.radiusSm)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = scheme.primary,
        );
        drawCheck(c, Offset(r.right - 16, r.center.dy), r: 7, color: scheme.primary);
      }
      final th = Rect.fromLTWH(r.left + 6, r.top + 5, 38, 26);
      c.drawRRect(RRect.fromRectAndRadius(th, const Radius.circular(5)), Paint()..color = scheme.surfaceContainerHigh);
      drawIcon(c, _kindIcons[i], th.center, size: 14, color: sel ? scheme.primary : scheme.onSurfaceVariant);
      drawBar(c, Rect.fromLTWH(r.left + 52, r.top + 10, 60, 5), color: sel ? scheme.primary.withValues(alpha: 0.6) : null);
      drawBar(c, Rect.fromLTWH(r.left + 52, r.top + 21, 140, 4), color: scheme.outlineVariant.withValues(alpha: 0.45));
    }
    pointerTap(c, const Offset(250, 175), const Offset(120, 115), a: 0.36, b: 0.56, press: 0.58);
  }

  void _data(Canvas c) {
    final zone = const Rect.fromLTWH(20, 14, 280, 70);
    // 점선 테두리
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = scheme.primary.withValues(alpha: 0.6);
    final path = Path()..addRRect(RRect.fromRectAndRadius(zone, const Radius.circular(AppTheme.radiusSm)));
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        c.drawPath(m.extractPath(d, d + 5), dash);
      }
    }
    final hover = !touch && t > 0.3 && t < 0.5;
    if (hover) c.drawRRect(RRect.fromRectAndRadius(zone, const Radius.circular(AppTheme.radiusSm)), Paint()..color = scheme.primary.withValues(alpha: 0.08));
    drawIcon(c, LucideIcons.cloudUpload, Offset(zone.center.dx, zone.top + 22), size: 18, color: scheme.primary);
    final files = Rect.fromLTWH(zone.center.dx - 100, zone.top + 40, 96, 22);
    final folder = Rect.fromLTWH(zone.center.dx + 4, zone.top + 40, 96, 22);
    drawButton(c, files, texts.files, filled: false, size: 8.5);
    drawButton(c, folder, texts.folder, filled: false, size: 8.5);

    // 추가된 파일 줄
    final added = GuidePainter.seg(t, 0.52, 0.8);
    for (var i = 0; i < 4; i++) {
      final a = (added * 4 - i).clamp(0.0, 1.0);
      if (a <= 0) continue;
      final r = Rect.fromLTWH(20, 92 + i * 21.0, 280, 18);
      c.save();
      c.translate(0, 6 * (1 - a));
      drawCard(c, r, radius: 5, outline: false, color: scheme.surfaceContainerLow);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left + 4, r.top + 3, 16, 12), const Radius.circular(2)), Paint()..color = _photoTint(i));
      drawBar(c, Rect.fromLTWH(r.left + 28, r.top + 7, 70 + 12.0 * i, 4));
      c.restore();
    }

    if (touch) {
      pointerTap(c, const Offset(250, 160), files.center, a: 0.05, b: 0.3, press: 0.34);
      return;
    }
    // 마우스: 바깥에서 파일 묶음을 끌고 들어와 놓기
    final from = const Offset(310, 170), to = zone.center.translate(10, 4);
    final k = GuidePainter.seg(t, 0.08, 0.45);
    final p = GuidePainter.lerp(from, to, k);
    if (t < 0.5) {
      for (var i = 2; i >= 0; i--) {
        final r = Rect.fromLTWH(p.dx - 22 + i * 3, p.dy - 16 + i * 3, 22, 16);
        c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(2)), Paint()..color = _photoTint(i));
        c.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(2)),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = Colors.white,
        );
      }
    }
    drawPointer(c, t < 0.5 ? p : to, pressed: t > 0.08 && t < 0.48);
  }

  Color _photoTint(int i) => const [Color(0xFFB9D8EE), Color(0xFFD9C9E8), Color(0xFFCBDDB0), Color(0xFFF2D7B5)][i % 4];

  void _classes(Canvas c) {
    // 후보 칩(데이터 폴더 이름에서 찾음) → 눌러서 아래 목록으로
    drawIcon(c, LucideIcons.sparkles, const Offset(28, 22), size: 12, color: scheme.primary);
    final classes = texts.classes.take(3).toList();
    final taps = [0.18, 0.38, 0.58];
    var x = 40.0;
    final chipRects = <Rect>[];
    for (var i = 0; i < classes.length; i++) {
      final used = t > taps[i] + 0.04;
      final r = drawChip(c, Offset(x, 13), used ? '✓ ${classes[i]}' : '+ ${classes[i]}', selected: used, size: 9.5);
      chipRects.add(r);
      x = r.right + 6;
    }
    // 목록
    for (var i = 0; i < classes.length; i++) {
      final a = GuidePainter.seg(t, taps[i] + 0.04, taps[i] + 0.12);
      if (a <= 0) continue;
      // 마지막에는 2·3번 순서를 바꿉니다(끌어서 순서 바꾸기)
      final swap = GuidePainter.seg(t, 0.8, 0.92);
      var slot = i.toDouble();
      if (i == 1) slot = 1 + swap;
      if (i == 2) slot = 2 - swap;
      final r = Rect.fromLTWH(20, 44 + slot * 30, 280, 26);
      c.save();
      c.translate(0, -8 * (1 - a));
      drawCard(c, r, radius: 7, shadow: i == 2 && swap > 0 && swap < 1);
      drawIcon(c, LucideIcons.gripVertical, Offset(r.left + 12, r.center.dy), size: 12);
      c.drawCircle(Offset(r.left + 28, r.center.dy), 4, Paint()..color = _cls(i));
      drawText(c, classes[i], Offset(r.left + 38, r.center.dy - 7), size: 10.5);
      final key = '${(slot + 0.5).floor() + 1}';
      final kr = Rect.fromLTWH(r.right - 26, r.center.dy - 8, 16, 16);
      c.drawRRect(RRect.fromRectAndRadius(kr, const Radius.circular(4)), Paint()..color = scheme.surfaceContainerHigh);
      drawText(c, key, kr.center, size: 9, bold: true, center: true);
      c.restore();
    }
    // 손가락·커서
    if (t < 0.66) {
      final i = t < taps[0] + 0.06 ? 0 : (t < taps[1] + 0.06 ? 1 : 2);
      final prev = i == 0 ? const Offset(250, 160) : chipRects[i - 1].center;
      final k = GuidePainter.seg(t, taps[i] - 0.12, taps[i] - 0.02);
      final p = GuidePainter.lerp(prev, chipRects[i].center, k);
      drawPointer(c, p, pressed: t > taps[i] && t < taps[i] + 0.05, ripple: GuidePainter.seg(t, taps[i], taps[i] + 0.12));
    } else {
      final from = Offset(32, 44 + 2 * 30 + 13), to = Offset(32, 44 + 1 * 30 + 13);
      final p = t < 0.8
          ? GuidePainter.lerp(chipRects[2].center, from, GuidePainter.seg(t, 0.66, 0.78))
          : GuidePainter.lerp(from, to, GuidePainter.seg(t, 0.8, 0.92));
      drawPointer(c, p, pressed: t > 0.79 && t < 0.93);
    }
  }

  void _start(Canvas c) {
    final card = const Rect.fromLTWH(40, 14, 240, 150);
    drawCard(c, card, shadow: true);
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(card.left + 12, card.top + 12, 26, 26), const Radius.circular(7)),
      Paint()..color = scheme.primaryContainer,
    );
    drawIcon(c, LucideIcons.scan, Offset(card.left + 25, card.top + 25), size: 14, color: scheme.primary);
    drawText(c, texts.name, Offset(card.left + 46, card.top + 12), size: 11, bold: true, maxWidth: 180);
    drawBar(c, Rect.fromLTWH(card.left + 46, card.top + 30, 90, 5), color: scheme.primary.withValues(alpha: 0.5));
    for (var i = 0; i < 5; i++) {
      final r = Rect.fromLTWH(card.left + 12 + i * 32.0, card.top + 48, 28, 28);
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), Paint()..color = _photoTint(i));
      c.drawCircle(r.center.translate(-4, 2), 5, Paint()..color = _cls(i).withValues(alpha: 0.6));
    }
    final progress = GuidePainter.seg(t, 0.5, 0.9);
    final bar = Rect.fromLTWH(card.left + 12, card.top + 90, 180, 5);
    drawBar(c, bar);
    drawBar(c, Rect.fromLTWH(bar.left, bar.top, math.max(5, bar.width * progress * 0.6), 5), color: Colors.green.shade600);
    drawText(c, '${(progress * 60).round()}%', Offset(bar.right + 8, bar.top - 5), size: 9, bold: true);
    final btn = Rect.fromLTWH(card.right - 82, card.bottom - 36, 70, 24);
    drawButton(c, btn, texts.label, icon: LucideIcons.play, size: 9);
    pointerTap(c, const Offset(100, 175), btn.center, a: 0.05, b: 0.32, press: 0.36);
  }
}

/// 새 프로젝트 만들기 안내 단계
List<GuideStep> projectGuideSteps(AppLocalizations l) {
  final texts = ProjectGuideTexts(
    name: l.guide_sampleProject,
    files: l.configPage_selectFiles,
    folder: l.configPage_selectDirectory,
    label: l.projectTile_label,
    classes: l.guide_sampleClasses.split(','),
  );
  GuideStep step(ProjectGuideScene scene, String title, String body, {String? bodyDesktop, List<String> keys = const []}) => GuideStep(
    'project-${scene.name}',
    (t, touch, theme) => ProjectGuidePainter(
      scene: scene,
      texts: texts,
      t: t,
      touch: touch,
      scheme: theme.colorScheme,
      textStyle: theme.textTheme.labelSmall ?? const TextStyle(),
    ),
    title,
    body,
    bodyDesktop: bodyDesktop,
    keys: keys,
  );
  return [
    // 첫 장: 만들기에서 내보내기까지 한눈에
    projectOverviewStep(l),
    step(ProjectGuideScene.basics, l.guide_pc1_t, l.guide_pc1_b),
    step(ProjectGuideScene.data, l.guide_pc2_t, l.guide_pc2_bTouch, bodyDesktop: l.guide_pc2_bDesktop),
    step(ProjectGuideScene.classes, l.guide_pc3_t, l.guide_pc3_b, keys: const ['Enter', 'Ctrl/⌘+Enter']),
    step(ProjectGuideScene.start, l.guide_pc4_t, l.guide_pc4_b),
  ];
}

Future<void> showProjectGuide(BuildContext context) => showGuide(context, steps: projectGuideSteps(context.l10n), title: context.l10n.guide_title_project);

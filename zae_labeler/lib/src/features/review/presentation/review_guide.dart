// lib/src/features/review/presentation/review_guide.dart
//
// 검수 화면 사용법 안내: 한눈에 보기 → 확인/수정 필요 → 가져온 라벨·AI 초벌 → 내보내기.
import 'package:zae_labeler/src/core/logic/item_stage.dart';
import 'package:zae_labeler/src/shared/ui/widgets/stage_dot.dart' show stageName;
import 'package:zae_labeler/src/shared/ui/guide/work_cycle_guide.dart' show workCycleGuideStep;
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/shared/ui/guide/guide_dialog.dart';
import 'package:zae_labeler/src/shared/ui/guide/guide_painter.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

enum ReviewGuideScene { overview, mark, imported, export }

class ReviewGuideTexts {
  final String complete;
  final String warning;
  final String incomplete;
  final String approve;
  final String needsFix;
  final String ai;
  final String export;
  final List<String> formats;
  const ReviewGuideTexts({
    required this.complete,
    required this.warning,
    required this.incomplete,
    required this.approve,
    required this.needsFix,
    required this.ai,
    required this.export,
    required this.formats,
  });
}

class ReviewGuidePainter extends GuidePainter {
  final ReviewGuideScene scene;
  final ReviewGuideTexts texts;

  ReviewGuidePainter({required this.scene, required this.texts, required super.t, required super.touch, required super.scheme, required super.textStyle});

  @override
  Object get sceneId => scene;

  // 앱의 단계 점과 같은 색: 라벨 있음(남색 회색), 승인(초록), 경고(주황), 빈칸(회색), 수정 필요(빨강), AI 초벌(보라)
  static const _labeled = Color(0xFF475569), _ok = Color(0xFF16A34A), _warn = Color(0xFFD97706), _none = Color(0xFFB0B5BF);
  static const _fix = Color(0xFFD92D20), _ai = Color(0xFF9333EA);
  static const _tints = [Color(0xFFB9D8EE), Color(0xFFD9C9E8), Color(0xFFCBDDB0), Color(0xFFF2D7B5), Color(0xFFC9D3E0)];

  @override
  void paintScene(Canvas c) {
    drawSurface(c);
    switch (scene) {
      case ReviewGuideScene.overview:
        _overview(c);
      case ReviewGuideScene.mark:
        _mark(c);
      case ReviewGuideScene.imported:
        _imported(c);
      case ReviewGuideScene.export:
        _export(c);
    }
  }

  /// 항목 한 줄: 상태 막대 + 썸네일 + 이름 막대
  void _row(Canvas c, Rect r, int i, Color status, {bool highlight = false, String? badge, Color? badgeColor}) {
    drawCard(c, r, radius: 6, outline: false, color: highlight ? scheme.primaryContainer.withValues(alpha: 0.6) : scheme.surfaceContainerLow);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left + 3, r.top + 4, 3, r.height - 8), const Radius.circular(2)), Paint()..color = status);
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(r.left + 11, r.top + 3, r.height - 6, r.height - 6), const Radius.circular(3)),
      Paint()..color = _tints[i % 5],
    );
    drawBar(c, Rect.fromLTWH(r.left + r.height + 12, r.top + r.height / 2 - 5, 70 + (i % 3) * 14.0, 4));
    drawBar(c, Rect.fromLTWH(r.left + r.height + 12, r.top + r.height / 2 + 2, 40, 3), color: scheme.outlineVariant.withValues(alpha: 0.4));
    if (badge != null) {
      final tp = textPainter(badge, badgeColor ?? scheme.primary, size: 8, bold: true);
      final br = Rect.fromLTWH(r.left + r.height + 130, r.center.dy - 7, tp.width + 10, 14);
      c.drawRRect(RRect.fromRectAndRadius(br, const Radius.circular(7)), Paint()..color = (badgeColor ?? scheme.primary).withValues(alpha: 0.14));
      tp.paint(c, Offset(br.left + 5, br.center.dy - tp.height / 2));
    }
  }

  void _overview(Canvas c) {
    // 숫자 상자 셋
    final stats = [(texts.complete, _labeled, 4), (texts.warning, _warn, 1), (texts.incomplete, _none, 3)];
    for (var i = 0; i < 3; i++) {
      final r = Rect.fromLTWH(12 + i * 62.0, 12, 56, 40);
      drawCard(c, r, radius: 7);
      drawText(c, '${stats[i].$3}', Offset(r.left + 7, r.top + 5), size: 13, bold: true);
      c.drawCircle(Offset(r.left + 10, r.bottom - 10), 3, Paint()..color = stats[i].$2);
      drawText(c, stats[i].$1, Offset(r.left + 16, r.bottom - 16), size: 8, color: scheme.onSurfaceVariant, maxWidth: 38);
    }
    // 클래스 분포 막대
    final dist = [0.8, 0.5, 0.25];
    const colors = [Color(0xFFE53935), Color(0xFF1E88E5), Color(0xFF43A047)];
    for (var i = 0; i < 3; i++) {
      final y = 66.0 + i * 16;
      c.drawCircle(Offset(18, y + 2), 3, Paint()..color = colors[i]);
      drawBar(c, Rect.fromLTWH(26, y, 150, 4));
      drawBar(c, Rect.fromLTWH(26, y, 150 * dist[i] * GuidePainter.seg(t, 0.02, 0.25), 4), color: colors[i]);
    }
    // 필터 칩 + 목록
    final filtered = t > 0.6;
    final chip = drawChip(c, const Offset(200, 14), '${texts.incomplete} ▾', selected: filtered, size: 8.5);
    final statuses = [_labeled, _none, _warn, _none, _labeled, _none];
    var y = 38.0;
    for (var i = 0; i < statuses.length; i++) {
      final show = !filtered || statuses[i] == _none;
      if (!show) continue;
      _row(c, Rect.fromLTWH(196, y, 114, 20), i, statuses[i]);
      y += 23;
    }
    pointerTap(c, const Offset(150, 160), chip.center, a: 0.3, b: 0.52, press: 0.56);
  }

  void _mark(Canvas c) {
    final rows = List.generate(5, (i) => Rect.fromLTWH(16, 14 + i * 32.0, 288, 28));
    // 1번: 확인, 2번: 수정 필요
    final approved = t > 0.42, flagged = t > 0.82;
    for (var i = 0; i < rows.length; i++) {
      var r = rows[i];
      double slide = 0;
      if (touch && i == 0) slide = 120 * GuidePainter.seg(t, 0.15, 0.38) * (1 - GuidePainter.seg(t, 0.4, 0.46));
      if (touch && i == 1) slide = -120 * GuidePainter.seg(t, 0.55, 0.78) * (1 - GuidePainter.seg(t, 0.8, 0.86));
      if (slide != 0) {
        final bg = slide > 0 ? _ok : _fix;
        c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)), Paint()..color = bg);
        drawIcon(
          c,
          slide > 0 ? LucideIcons.check : LucideIcons.flag,
          Offset(slide > 0 ? r.left + 20 : r.right - 20, r.center.dy),
          size: 15,
          color: Colors.white,
        );
        r = r.shift(Offset(slide, 0));
      }
      final selected = !touch && ((i == 0 && t > 0.1 && t < 0.5) || (i == 1 && t >= 0.5));
      _row(
        c,
        r,
        i,
        i == 2 ? _warn : _labeled,
        highlight: selected,
        badge: i == 0 && approved ? texts.approve : (i == 1 && flagged ? texts.needsFix : null),
        badgeColor: i == 0 ? _ok : _fix,
      );
      if (i == 0 && approved) drawCheck(c, Offset(r.right - 18, r.center.dy), r: 7, color: _ok);
      if (i == 1 && flagged) drawIcon(c, LucideIcons.flag, Offset(r.right - 18, r.center.dy), size: 14, color: _fix);
    }
    if (touch) {
      final p = t < 0.5
          ? GuidePainter.lerp(rows[0].center.translate(-40, 0), rows[0].center.translate(80, 0), GuidePainter.seg(t, 0.15, 0.38))
          : GuidePainter.lerp(rows[1].center.translate(40, 0), rows[1].center.translate(-80, 0), GuidePainter.seg(t, 0.55, 0.78));
      drawPointer(c, p, pressed: (t > 0.15 && t < 0.4) || (t > 0.55 && t < 0.8));
      return;
    }
    // 키보드: 누른 키를 잠깐 보여 줍니다
    final key = t > 0.3 && t < 0.45 ? 'A' : (t > 0.48 && t < 0.58 ? '↓' : (t > 0.7 && t < 0.85 ? 'F' : null));
    if (key != null) {
      final kr = Rect.fromCenter(center: const Offset(280, 160), width: 26, height: 22);
      c.drawRRect(RRect.fromRectAndRadius(kr.shift(const Offset(0, 2)), const Radius.circular(5)), Paint()..color = scheme.outline);
      c.drawRRect(RRect.fromRectAndRadius(kr, const Radius.circular(5)), Paint()..color = scheme.surfaceContainerHighest);
      drawText(c, key, kr.center, size: 11, bold: true, center: true);
    }
  }

  void _imported(Canvas c) {
    // 위: 가져오기 버튼 → 아래 목록에 AI 제안 표시가 차례로 붙습니다
    final btn = const Rect.fromLTWH(232, 10, 76, 22);
    drawButton(c, btn, 'COCO, YOLO', filled: false, icon: LucideIcons.download, size: 8);
    for (var i = 0; i < 4; i++) {
      final r = Rect.fromLTWH(16, 42 + i * 32.0, 288, 28);
      final shown = t > 0.4 + i * 0.07;
      _row(c, r, i, shown ? _ai.withValues(alpha: 0.7) : _none, badge: shown ? '✦ ${texts.ai}' : null, badgeColor: _ai);
      if (shown) {
        // 썸네일 위 상자
        final th = Rect.fromLTWH(r.left + 11, r.top + 3, r.height - 6, r.height - 6);
        c.drawRect(
          Rect.fromLTWH(th.left + 3, th.top + 4, th.width * 0.5, th.height * 0.55),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = const Color(0xFFE53935),
        );
      }
    }
    pointerTap(c, const Offset(150, 160), btn.center, a: 0.05, b: 0.28, press: 0.32);
  }

  void _export(Canvas c) {
    // 왼쪽: 형식 체크 목록, 오른쪽: 미리보기
    final checked = <int>{0};
    if (t > 0.34) checked.add(2);
    for (var i = 0; i < texts.formats.length && i < 5; i++) {
      final y = 14 + i * 24.0;
      final on = checked.contains(i);
      final box = Rect.fromLTWH(16, y + 3, 12, 12);
      c.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(3)), Paint()..color = on ? scheme.primary : scheme.surface);
      c.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(3)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = on ? scheme.primary : scheme.outline,
      );
      if (on) drawIcon(c, LucideIcons.check, box.center, size: 10, color: scheme.onPrimary);
      drawText(c, texts.formats[i], Offset(36, y + 2), size: 9.5, bold: on);
    }
    final pv = const Rect.fromLTWH(140, 12, 168, 124);
    drawCard(c, pv, radius: 8, color: scheme.surfaceContainerLow);
    final lines = checked.length > 1 ? 9 : 6;
    for (var i = 0; i < lines; i++) {
      drawBar(
        c,
        Rect.fromLTWH(pv.left + 10 + (i % 3) * 8.0, pv.top + 10 + i * 12.0, 60 + (i * 23 % 70).toDouble(), 4),
        color: i == 0 ? scheme.primary.withValues(alpha: 0.5) : null,
      );
    }
    if (checked.length > 1) {
      final zip = Rect.fromLTWH(pv.right - 40, pv.top + 8, 32, 14);
      c.drawRRect(RRect.fromRectAndRadius(zip, const Radius.circular(7)), Paint()..color = scheme.tertiaryContainer);
      drawText(c, 'ZIP', zip.center, size: 8, bold: true, center: true, color: scheme.onTertiaryContainer);
    }
    final btn = const Rect.fromLTWH(228, 146, 80, 24);
    drawButton(c, btn, texts.export, icon: LucideIcons.download, size: 9);
    final third = const Offset(22, 14 + 2 * 24.0 + 9);
    final p = t < 0.36
        ? GuidePainter.lerp(const Offset(120, 160), third, GuidePainter.seg(t, 0.05, 0.28))
        : GuidePainter.lerp(third, btn.center, GuidePainter.seg(t, 0.5, 0.72));
    drawPointer(
      c,
      p,
      pressed: (t > 0.3 && t < 0.36) || (t > 0.74 && t < 0.8),
      ripple: t < 0.5 ? GuidePainter.seg(t, 0.3, 0.44) : GuidePainter.seg(t, 0.74, 0.88),
    );
  }
}

/// 검수 화면 안내 단계
List<GuideStep> reviewGuideSteps(AppLocalizations l) {
  final texts = ReviewGuideTexts(
    complete: stageName(l, ItemStage.labeled),
    warning: l.status_warning,
    incomplete: stageName(l, ItemStage.empty),
    approve: l.review_approve,
    needsFix: l.review_needsFix,
    ai: stageName(l, ItemStage.aiDraft),
    export: l.export_run,
    formats: const ['COCO JSON', 'CSV', 'YOLO', 'Pascal VOC', 'Label Studio'],
  );
  GuideStep step(ReviewGuideScene scene, String title, String body, {String? bodyDesktop, List<String> keys = const []}) => GuideStep(
    'review-${scene.name}',
    (t, touch, theme) => ReviewGuidePainter(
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
    // 첫 장: 라벨링에서 승인까지 전체 흐름
    workCycleGuideStep(l),
    step(ReviewGuideScene.overview, l.guide_rv1_t, l.guide_rv1_b),
    step(ReviewGuideScene.mark, l.guide_rv2_t, l.guide_rv2_bTouch, bodyDesktop: l.guide_rv2_bDesktop, keys: const ['↑↓', 'J', 'K', 'A', 'F', 'Enter']),
    step(ReviewGuideScene.imported, l.guide_rv3_t, l.guide_rv3_b),
    step(ReviewGuideScene.export, l.guide_rv4_t, l.guide_rv4_b),
  ];
}

Future<void> showReviewGuide(BuildContext context) => showGuide(context, steps: reviewGuideSteps(context.l10n), title: context.l10n.guide_title_review);

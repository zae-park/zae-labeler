// lib/src/shared/ui/guide/work_cycle_guide.dart
//
// 작업 흐름 그림: 빈칸 → (AI 초벌) → 라벨 있음 → 검수 → 승인됨, 수정 필요면 고쳐서 다시 검수, 승인 뒤 바꾸면 다시 검수.
// 단계 점은 앱 곳곳의 StageDot과 같은 모양과 색입니다. 작은 점 하나가 흐름을 따라 움직입니다.
// 라벨링, 검수 사용법 안내와 첫 걸음 카드에서 같은 그림을 씁니다.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/logic/item_stage.dart';
import '../icons/lucide_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/stage_dot.dart' show stageName;
import 'guide_dialog.dart';
import 'guide_painter.dart';

/// 그림에 쓰는 글자(단계 이름과 화살표 설명)
class WorkCycleTexts {
  final String empty, aiDraft, labeled, review, needsFix, approved;
  final String byHand, fixAgain, changed;
  const WorkCycleTexts({
    required this.empty,
    required this.aiDraft,
    required this.labeled,
    required this.review,
    required this.needsFix,
    required this.approved,
    required this.byHand,
    required this.fixAgain,
    required this.changed,
  });

  factory WorkCycleTexts.of(AppLocalizations l) => WorkCycleTexts(
    empty: stageName(l, ItemStage.empty),
    aiDraft: stageName(l, ItemStage.aiDraft),
    labeled: stageName(l, ItemStage.labeled),
    review: l.cycle_review,
    needsFix: stageName(l, ItemStage.needsFix),
    approved: stageName(l, ItemStage.approved),
    byHand: l.cycle_byHand,
    fixAgain: l.cycle_fixAgain,
    changed: l.cycle_changed,
  );
}

enum _Node { empty, ai, labeled, review, needsFix, approved }

class WorkCyclePainter extends GuidePainter {
  final WorkCycleTexts texts;
  final AppTones tones;
  final StatusColors status;

  WorkCyclePainter({
    required this.texts,
    required this.tones,
    required this.status,
    required super.t,
    required super.touch,
    required super.scheme,
    required super.textStyle,
  });

  @override
  Object get sceneId => 'work-cycle';

  static const _r = 10.0;
  static const _pos = {
    _Node.empty: Offset(30, 62),
    _Node.ai: Offset(96, 62),
    _Node.labeled: Offset(162, 62),
    _Node.review: Offset(228, 62),
    _Node.approved: Offset(292, 62),
    _Node.needsFix: Offset(228, 136),
  };

  /// 움직이는 점이 지나는 길: AI 초벌 → 라벨 있음 → 검수 → 수정 필요 → 라벨 있음 → 검수 → 승인됨
  static const _route = [_Node.empty, _Node.ai, _Node.labeled, _Node.review, _Node.needsFix, _Node.labeled, _Node.review, _Node.approved];

  @override
  void paintScene(Canvas c) {
    drawSurface(c);
    final muted = scheme.onSurfaceVariant;
    final line = scheme.outline.withValues(alpha: 0.7);
    Offset p(_Node n) => _pos[n]!;

    // 화살표: 위 줄(흐름), 아래로(수정 필요), 왼쪽 위로(고쳐서 다시), 위로 휘는 점선(승인 뒤 바꾸면), 아래로 휘는(직접 라벨링)
    _arrow(c, p(_Node.empty), p(_Node.ai), line);
    _arrow(c, p(_Node.ai), p(_Node.labeled), line);
    _arrow(c, p(_Node.labeled), p(_Node.review), line);
    _arrow(c, p(_Node.review), p(_Node.approved), tones.success);
    // 검수 이름 아래에서 시작(글자를 가로지르지 않게)
    _arrow(c, p(_Node.review) + const Offset(0, 16), p(_Node.needsFix), scheme.error);
    // 라벨 있음의 이름 아래로 들어가게(글자를 가로지르지 않게)
    _curve(c, p(_Node.needsFix), const Offset(188, 138), const Offset(166, 90), scheme.error, toNode: false);
    drawText(c, texts.fixAgain, const Offset(146, 122), color: scheme.error, size: 7.5, center: true, maxWidth: 80);
    _curve(c, p(_Node.approved), const Offset(228, 4), p(_Node.labeled), tones.caution, dashed: true);
    drawText(c, texts.changed, const Offset(214, 20), color: tones.caution, size: 7.5, center: true, maxWidth: 196);
    _curve(c, p(_Node.empty), const Offset(96, 124), p(_Node.labeled), line);
    drawText(c, texts.byHand, const Offset(96, 102), color: muted, size: 7.5, center: true, maxWidth: 80);

    // 지금 점이 있는 곳
    final k = GuidePainter.seg(t, 0.04, 0.9) * (_route.length - 1);
    final at = _route[k.round().clamp(0, _route.length - 1)];

    for (final n in _Node.values) {
      final o = p(n);
      if (n == at) c.drawCircle(o, _r + 5, Paint()..color = scheme.primary.withValues(alpha: 0.16));
      _dot(c, n, o);
      final label = switch (n) {
        _Node.empty => texts.empty,
        _Node.ai => texts.aiDraft,
        _Node.labeled => texts.labeled,
        _Node.review => texts.review,
        _Node.needsFix => texts.needsFix,
        _Node.approved => texts.approved,
      };
      drawText(c, label, o + const Offset(0, _r + 9), size: 8, bold: n == at, center: true, maxWidth: 62, color: n == at ? scheme.onSurface : muted);
    }

    // 흐름을 따라 움직이는 점
    final i = k.floor().clamp(0, _route.length - 2);
    final from = p(_route[i]), to = p(_route[i + 1]);
    final f = (k - i).clamp(0.0, 1.0);
    final moving = Offset.lerp(from, to, f)!;
    if (f > 0.15 && f < 0.85) c.drawCircle(moving, 3.2, Paint()..color = scheme.primary);
  }

  void _dot(Canvas c, _Node n, Offset o) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    switch (n) {
      case _Node.empty:
        c.drawCircle(o, _r, Paint()..color = scheme.surface);
        c.drawCircle(o, _r - 1, stroke..color = tones.unknown);
      case _Node.ai:
        c.drawCircle(o, _r, Paint()..color = scheme.surface);
        final rect = Rect.fromCircle(center: o, radius: _r - 1);
        for (var i = 0; i < 8; i++) {
          c.drawArc(rect, i * math.pi / 4, math.pi / 4 * 0.6, false, stroke..color = tones.ai);
        }
        _glyph(c, LucideIcons.sparkles, o, tones.ai, 10);
      case _Node.labeled:
        c.drawCircle(o, _r, Paint()..color = status.complete);
      case _Node.review:
        c.drawCircle(o, _r, Paint()..color = scheme.surface);
        c.drawCircle(o, _r - 1, stroke..color = scheme.primary);
        _glyph(c, LucideIcons.clipboardCheck, o, scheme.primary, 11);
      case _Node.needsFix:
        c.drawCircle(o, _r, Paint()..color = scheme.error);
        _glyph(c, LucideIcons.flag, o, scheme.onError, 11);
      case _Node.approved:
        c.drawCircle(o, _r, Paint()..color = tones.success);
        _glyph(c, LucideIcons.check, o, scheme.surface, 12);
    }
  }

  void _glyph(Canvas c, IconData icon, Offset o, Color color, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(fontFamily: icon.fontFamily, fontSize: size, color: color, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
  }

  /// 두 점 사이 곧은 화살표(점 가장자리에서 시작하고 끝남)
  void _arrow(Canvas c, Offset a, Offset b, Color color) {
    final d = b - a;
    final u = d / d.distance;
    final s = a + u * (_r + 3), e = b - u * (_r + 3);
    c.drawLine(s, e, _linePaint(color));
    _head(c, e, u, color);
  }

  /// 굽은 화살표(2차 곡선, [ctrl]로 휨)
  void _curve(Canvas c, Offset a, Offset ctrl, Offset b, Color color, {bool dashed = false, bool toNode = true}) {
    Offset at(double k) => a * ((1 - k) * (1 - k)) + ctrl * (2 * (1 - k) * k) + b * (k * k);
    // 점 가장자리를 피해 조금 안쪽에서 시작하고 끝냅니다(점이 아닌 곳으로 가면 끝까지)
    const k0 = 0.09;
    final k1 = toNode ? 0.91 : 0.99;
    final path = Path()..moveTo(at(k0).dx, at(k0).dy);
    for (var i = 1; i <= 24; i++) {
      final k = k0 + (k1 - k0) * i / 24;
      path.lineTo(at(k).dx, at(k).dy);
    }
    final paint = _linePaint(color);
    if (dashed) {
      for (final m in path.computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 7) {
          c.drawPath(m.extractPath(d, math.min(d + 4, m.length)), paint);
        }
      }
    } else {
      c.drawPath(path, paint);
    }
    final end = at(k1), before = at(k1 - 0.03);
    final dir = end - before;
    _head(c, end, dir / dir.distance, color);
  }

  Paint _linePaint(Color color) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4
    ..strokeCap = StrokeCap.round;

  void _head(Canvas c, Offset tip, Offset u, Color color) {
    final n = Offset(-u.dy, u.dx);
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo((tip - u * 6 + n * 3.2).dx, (tip - u * 6 + n * 3.2).dy)
      ..lineTo((tip - u * 6 - n * 3.2).dx, (tip - u * 6 - n * 3.2).dy)
      ..close();
    c.drawPath(path, Paint()..color = color);
  }
}

/// 사용법 안내의 "작업 흐름" 한 장
GuideStep workCycleGuideStep(AppLocalizations l) {
  final texts = WorkCycleTexts.of(l);
  return GuideStep(
    'work-cycle',
    (t, touch, theme) => WorkCyclePainter(
      texts: texts,
      tones: theme.extension<AppTones>() ?? (theme.brightness == Brightness.dark ? AppTones.dark : AppTones.light),
      status: theme.extension<StatusColors>() ?? (theme.brightness == Brightness.dark ? StatusColors.dark : StatusColors.light),
      t: t,
      touch: touch,
      scheme: theme.colorScheme,
      textStyle: theme.textTheme.labelSmall ?? const TextStyle(),
    ),
    l.guide_cycle_t,
    l.guide_cycle_b,
  );
}

/// 작업 흐름만 보여 주는 안내(첫 걸음 카드의 "흐름 보기")
Future<void> showWorkCycleGuide(BuildContext context) {
  final l = AppLocalizations.of(context)!;
  return showGuide(context, steps: [workCycleGuideStep(l)], title: l.guide_cycle_t);
}

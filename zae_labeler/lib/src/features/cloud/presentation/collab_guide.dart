// lib/src/features/cloud/presentation/collab_guide.dart
//
// 공동 작업 사용법 안내: 초대 링크 → 권한 → 데이터 나누기 → 엇갈린 라벨 확정.
import 'package:zae_labeler/src/shared/ui/guide/overview_diagrams.dart' show collabOverviewStep;
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/shared/ui/guide/guide_dialog.dart';
import 'package:zae_labeler/src/shared/ui/guide/guide_painter.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

enum CollabGuideScene { invite, roles, data, dispute }

class CollabGuideTexts {
  final String createLink;
  final String copy;
  final String editor;
  final String reviewer;
  final String viewer;
  final String upload;
  final String disputed;
  final List<String> classes;
  const CollabGuideTexts({
    required this.createLink,
    required this.copy,
    required this.editor,
    required this.reviewer,
    required this.viewer,
    required this.upload,
    required this.disputed,
    required this.classes,
  });
}

class CollabGuidePainter extends GuidePainter {
  final CollabGuideScene scene;
  final CollabGuideTexts texts;

  CollabGuidePainter({required this.scene, required this.texts, required super.t, required super.touch, required super.scheme, required super.textStyle});

  @override
  Object get sceneId => scene;

  static const _people = [Color(0xFF5E60CE), Color(0xFF00897B), Color(0xFFF4511E), Color(0xFF8E24AA)];
  static const _red = Color(0xFFE53935), _blue = Color(0xFF1E88E5);

  @override
  void paintScene(Canvas c) {
    drawSurface(c);
    switch (scene) {
      case CollabGuideScene.invite:
        _invite(c);
      case CollabGuideScene.roles:
        _roles(c);
      case CollabGuideScene.data:
        _data(c);
      case CollabGuideScene.dispute:
        _dispute(c);
    }
  }

  void _invite(Canvas c) {
    final sheet = const Rect.fromLTWH(30, 12, 260, 156);
    drawCard(c, sheet, shadow: true);
    drawAvatar(c, Offset(sheet.left + 22, sheet.top + 22), _people[0], 'A');
    drawBar(c, Rect.fromLTWH(sheet.left + 40, sheet.top + 18, 80, 5));
    // 역할 칩: 편집 선택
    var x = sheet.left + 14;
    for (final (i, r) in [texts.editor, texts.reviewer, texts.viewer].indexed) {
      x = drawChip(c, Offset(x, sheet.top + 44), r, selected: i == 0, size: 8.5).right + 6;
    }
    final btn = Rect.fromLTWH(sheet.left + 14, sheet.top + 70, 232, 24);
    final made = t > 0.36;
    if (!made) {
      drawButton(c, btn, texts.createLink, icon: LucideIcons.link, size: 9);
    } else {
      // 만들어진 링크 + 복사
      drawCard(c, btn, radius: 8, color: scheme.surfaceContainerHigh, outline: false);
      drawIcon(c, LucideIcons.link, Offset(btn.left + 12, btn.center.dy), size: 12, color: scheme.primary);
      drawText(c, 'zae-labeler…/join/7f3a…', Offset(btn.left + 24, btn.center.dy - 6), size: 8.5, color: scheme.onSurfaceVariant, maxWidth: 150);
      final copy = Rect.fromLTWH(btn.right - 52, btn.top + 3, 48, 18);
      drawButton(c, copy, t > 0.6 ? '✓' : texts.copy, size: 8.5);
    }
    // 새 멤버가 들어옵니다
    final join = GuidePainter.seg(t, 0.7, 0.85);
    if (join > 0) {
      for (var i = 0; i < 2; i++) {
        final p = Offset(sheet.left + 26 + i * 26.0, sheet.bottom - 30 + 10 * (1 - join));
        c.save();
        drawAvatar(c, p, _people[i + 1].withValues(alpha: join), i == 0 ? 'B' : 'C');
        c.restore();
      }
      drawText(c, '+2', Offset(sheet.left + 78, sheet.bottom - 36), size: 9.5, bold: true, color: scheme.primary);
    }
    final copyAt = Offset(btn.right - 28, btn.center.dy);
    final p = t < 0.4
        ? GuidePainter.lerp(const Offset(250, 175), btn.center, GuidePainter.seg(t, 0.05, 0.28))
        : GuidePainter.lerp(btn.center, copyAt, GuidePainter.seg(t, 0.42, 0.54));
    drawPointer(
      c,
      p,
      pressed: (t > 0.3 && t < 0.36) || (t > 0.56 && t < 0.62),
      ripple: t < 0.5 ? GuidePainter.seg(t, 0.3, 0.44) : GuidePainter.seg(t, 0.56, 0.7),
    );
  }

  void _roles(Canvas c) {
    final roles = [texts.editor, texts.reviewer, texts.viewer];
    final icons = [LucideIcons.pencil, LucideIcons.clipboardCheck, LucideIcons.eye];
    // 세 번째 멤버 역할이 보기 → 검수로 바뀝니다
    final changed = t > 0.62;
    for (var i = 0; i < 3; i++) {
      final r = Rect.fromLTWH(20, 16 + i * 46.0, 280, 40);
      drawCard(c, r, radius: 8);
      drawAvatar(c, Offset(r.left + 22, r.center.dy), _people[i + 1], String.fromCharCode(66 + i), r: 11);
      drawBar(c, Rect.fromLTWH(r.left + 42, r.center.dy - 6, 70, 5));
      drawBar(c, Rect.fromLTWH(r.left + 42, r.center.dy + 3, 46, 4), color: scheme.outlineVariant.withValues(alpha: 0.4));
      final role = i == 2 && changed ? 1 : i;
      final chip = Rect.fromLTWH(r.right - 78, r.center.dy - 10, 66, 20);
      c.drawRRect(RRect.fromRectAndRadius(chip, const Radius.circular(AppTheme.radiusSm)), Paint()..color = scheme.secondaryContainer);
      drawIcon(c, icons[role], Offset(chip.left + 12, chip.center.dy), size: 11, color: scheme.onSecondaryContainer);
      drawText(c, '${roles[role]} ▾', Offset(chip.left + 22, chip.center.dy - 6), size: 9, bold: true, color: scheme.onSecondaryContainer);
    }
    // 역할 메뉴
    final chip3 = Offset(300 - 45, 16 + 2 * 46.0 + 20);
    if (t > 0.36 && t < 0.66) {
      final m = Rect.fromLTWH(196, 60, 100, 66);
      drawCard(c, m, radius: 8, shadow: true);
      for (var i = 0; i < 3; i++) {
        final row = Rect.fromLTWH(m.left + 4, m.top + 4 + i * 20.0, m.width - 8, 18);
        if ((i == 2 && t < 0.56) || (i == 1 && t >= 0.56)) {
          c.drawRRect(RRect.fromRectAndRadius(row, const Radius.circular(5)), Paint()..color = scheme.primaryContainer);
        }
        drawIcon(c, icons[i], Offset(row.left + 10, row.center.dy), size: 11);
        drawText(c, roles[i], Offset(row.left + 20, row.center.dy - 6), size: 9);
      }
    }
    final item = const Offset(240, 88);
    final p = t < 0.4
        ? GuidePainter.lerp(const Offset(120, 175), chip3, GuidePainter.seg(t, 0.05, 0.3))
        : GuidePainter.lerp(chip3, item, GuidePainter.seg(t, 0.42, 0.54));
    drawPointer(
      c,
      p,
      pressed: (t > 0.32 && t < 0.38) || (t > 0.56 && t < 0.62),
      ripple: t < 0.5 ? GuidePainter.seg(t, 0.32, 0.46) : GuidePainter.seg(t, 0.56, 0.7),
    );
  }

  void _data(Canvas c) {
    // 소유자(왼쪽) → 드라이브(가운데) → 멤버들(오른쪽)
    final owner = const Offset(46, 92), drive = const Offset(160, 70), members = [const Offset(272, 52), const Offset(272, 132)];
    drawAvatar(c, owner, _people[0], 'A', r: 16);
    for (var i = 0; i < 3; i++) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(24 + i * 16.0, 118, 13, 10), const Radius.circular(2)), Paint()..color = const Color(0xFFB9D8EE));
    }
    // 드라이브 모양(삼각형 셋)
    final path = Path()
      ..moveTo(drive.dx, drive.dy - 20)
      ..lineTo(drive.dx + 22, drive.dy + 16)
      ..lineTo(drive.dx - 22, drive.dy + 16)
      ..close();
    c.drawPath(path, Paint()..color = const Color(0xFF34A853).withValues(alpha: 0.18));
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF34A853),
    );
    drawText(c, 'Drive', drive.translate(0, 28), size: 9, bold: true, center: true, color: scheme.onSurfaceVariant);
    for (final (i, m) in members.indexed) {
      drawAvatar(c, m, _people[i + 1], i == 0 ? 'B' : 'C', r: 14);
    }
    final line = Paint()
      ..color = scheme.outlineVariant
      ..strokeWidth = 1.4;
    c.drawLine(owner.translate(18, -4), drive.translate(-20, 4), line);
    for (final m in members) {
      c.drawLine(drive.translate(20, 4), m.translate(-16, 0), line);
    }
    // 파일 조각이 움직입니다
    final up = GuidePainter.seg(t, 0.15, 0.45);
    if (up > 0 && up < 1) _file(c, GuidePainter.lerp(owner.translate(18, -4), drive.translate(-20, 4), up));
    final down = GuidePainter.seg(t, 0.55, 0.85);
    if (down > 0 && down < 1) {
      for (final m in members) {
        _file(c, GuidePainter.lerp(drive.translate(20, 4), m.translate(-16, 0), down));
      }
    }
    if (down >= 1) {
      for (final m in members) {
        drawCheck(c, m.translate(12, 10), r: 6);
      }
    }
    final btn = const Rect.fromLTWH(14, 146, 84, 22);
    drawButton(c, btn, texts.upload, icon: LucideIcons.cloudUpload, size: 8.5);
    pointerTap(c, const Offset(140, 175), btn.center, a: 0.0, b: 0.1, press: 0.12);
  }

  void _file(Canvas c, Offset p) {
    final r = Rect.fromCenter(center: p, width: 14, height: 11);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(2)), Paint()..color = const Color(0xFFB9D8EE));
    c.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = scheme.primary,
    );
  }

  void _dispute(Canvas c) {
    // 가운데 사진 하나, 양쪽 두 사람이 다른 클래스로 라벨링
    final img = const Rect.fromLTWH(110, 20, 100, 76);
    c.drawRRect(RRect.fromRectAndRadius(img, const Radius.circular(6)), Paint()..color = const Color(0xFFB9D8EE));
    c.drawCircle(img.center.translate(0, 4), 22, Paint()..color = const Color(0xFF3F7F86));
    final cls = texts.classes;
    final a = drawAvatar, l = Offset(40, 58), r = Offset(280, 58);
    a(c, l, _people[1], 'B', r: 14);
    a(c, r, _people[2], 'C', r: 14);
    final appear = GuidePainter.seg(t, 0.05, 0.2);
    if (appear > 0) {
      drawChip(c, l.translate(-18, 20), cls[0], dot: _red, size: 8.5);
      drawChip(c, r.translate(-22, 20), cls.length > 1 ? cls[1] : '2', dot: _blue, size: 8.5);
    }
    // 검수 대기 표시
    final pending = t > 0.25 && t < 0.78;
    if (t > 0.25) {
      final badge = Rect.fromCenter(center: img.topCenter.translate(0, -2), width: 70, height: 16);
      final color = pending ? Colors.amber.shade800 : Colors.green.shade700;
      c.drawRRect(RRect.fromRectAndRadius(badge, const Radius.circular(AppTheme.radiusXs)), Paint()..color = color);
      drawText(c, pending ? texts.disputed : '✓', badge.center, size: 8.5, bold: true, center: true, color: Colors.white);
    }
    // 아래: 검수자의 선택지 두 개
    final opts = [Rect.fromLTWH(60, 116, 96, 40), Rect.fromLTWH(164, 116, 96, 40)];
    final picked = t > 0.74;
    for (var i = 0; i < 2; i++) {
      final sel = picked && i == 0;
      drawCard(c, opts[i], radius: 8, color: sel ? scheme.primaryContainer : null);
      if (sel) {
        c.drawRRect(
          RRect.fromRectAndRadius(opts[i], const Radius.circular(AppTheme.radiusXs)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = scheme.primary,
        );
      }
      drawAvatar(c, Offset(opts[i].left + 16, opts[i].center.dy), _people[i + 1], i == 0 ? 'B' : 'C', r: 9);
      c.drawCircle(Offset(opts[i].left + 34, opts[i].center.dy), 3.5, Paint()..color = i == 0 ? _red : _blue);
      drawText(c, i == 0 ? cls[0] : (cls.length > 1 ? cls[1] : '2'), Offset(opts[i].left + 42, opts[i].center.dy - 7), size: 10, bold: sel);
    }
    if (t > 0.4) {
      drawAvatar(c, const Offset(160, 170), _people[3], 'D', r: 8);
      pointerTap(c, const Offset(160, 170), opts[0].center, a: 0.45, b: 0.66, press: 0.7);
    }
  }
}

/// 공동 작업 안내 단계
List<GuideStep> collabGuideSteps(AppLocalizations l) {
  final texts = CollabGuideTexts(
    createLink: l.collab_createLink,
    copy: l.collab_copy,
    editor: l.collab_roleEditor,
    reviewer: l.collab_roleReviewer,
    viewer: l.collab_roleViewer,
    upload: l.collabSetup_upload,
    disputed: l.review_disputed,
    classes: l.guide_sampleClasses.split(','),
  );
  GuideStep step(CollabGuideScene scene, String title, String body) => GuideStep(
    'collab-${scene.name}',
    (t, touch, theme) => CollabGuidePainter(
      scene: scene,
      texts: texts,
      t: t,
      touch: touch,
      scheme: theme.colorScheme,
      textStyle: theme.textTheme.labelSmall ?? const TextStyle(),
    ),
    title,
    body,
  );
  return [
    // 첫 장: 누가 무엇을 하는지 한눈에
    collabOverviewStep(l),
    step(CollabGuideScene.invite, l.guide_cb1_t, l.guide_cb1_b),
    step(CollabGuideScene.roles, l.guide_cb2_t, l.guide_cb2_b),
    step(CollabGuideScene.data, l.guide_cb3_t, l.guide_cb3_b),
    step(CollabGuideScene.dispute, l.guide_cb4_t, l.guide_cb4_b),
  ];
}

Future<void> showCollabGuide(BuildContext context) => showGuide(context, steps: collabGuideSteps(context.l10n), title: context.l10n.guide_title_collab);

// lib/src/shared/ui/widgets/stage_dot.dart
//
// 항목 단계([ItemStage])를 그리는 작은 점. 색만이 아니라 모양으로도 구분합니다:
// 빈칸은 빈 고리, AI 초벌은 점선 고리와 반짝이, 라벨 있음은 꽉 찬 점, 제출됨은 위 화살표, 수정 필요는 깃발, 승인됨은 체크.
// 승인 뒤 바뀜은 초록 점에 주황 테두리, 경고는 오른쪽 위 작은 주황 점으로 덧붙습니다.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/logic/item_stage.dart';
import '../../../../l10n/app_localizations.dart';
import '../icons/lucide_icons.dart';
import '../theme/app_theme.dart';

/// 단계의 대표 색(막대, 범례에 씀)
Color stageColor(BuildContext context, ItemStage stage) {
  final tones = context.tones;
  final scheme = Theme.of(context).colorScheme;
  return switch (stage) {
    ItemStage.empty => StatusColors.of(context).incomplete,
    ItemStage.aiDraft => tones.ai,
    ItemStage.labeled || ItemStage.submitted => StatusColors.of(context).complete,
    ItemStage.needsFix => scheme.error,
    ItemStage.approved => tones.success,
  };
}

class StageDot extends StatelessWidget {
  final ItemStage stage;

  /// 승인했지만 그 뒤 라벨이 바뀜
  final bool changed;

  /// 라벨 규칙 경고
  final bool warning;
  final double size;

  /// 화면 읽기 프로그램이 읽을 이름(없으면 그림으로만)
  final String? semanticLabel;

  /// 올리거나 길게 누르면 단계 이름을 보여 줄지
  final bool tooltip;

  const StageDot({super.key, required this.stage, this.changed = false, this.warning = false, this.size = 16, this.semanticLabel, this.tooltip = true});

  @override
  Widget build(BuildContext context) {
    final tones = context.tones;
    final scheme = Theme.of(context).colorScheme;
    final s = size;
    final icon = s * 0.6;
    final Widget dot;
    if (changed) {
      dot = Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          color: tones.success,
          shape: BoxShape.circle,
          border: Border.all(color: tones.caution, width: math.max(1.5, s / 8)),
        ),
      );
    } else {
      dot = switch (stage) {
        ItemStage.empty => Container(
          width: s,
          height: s,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: tones.unknown, width: math.max(1.5, s / 9)),
          ),
        ),
        ItemStage.aiDraft => CustomPaint(
          size: Size.square(s),
          painter: _DashedRing(tones.ai, math.max(1.5, s / 9)),
          child: SizedBox.square(
            dimension: s,
            child: Icon(LucideIcons.sparkles, size: s * 0.5, color: tones.ai),
          ),
        ),
        ItemStage.labeled => _filled(s, StatusColors.of(context).complete, null, scheme.surface),
        ItemStage.submitted => _filled(s, StatusColors.of(context).complete, Icon(LucideIcons.arrowUp, size: icon, color: scheme.surface), scheme.surface),
        ItemStage.needsFix => _filled(s, scheme.error, Icon(LucideIcons.flag, size: icon, color: scheme.onError), scheme.surface),
        ItemStage.approved => _filled(s, tones.success, Icon(LucideIcons.check, size: icon, color: scheme.surface), scheme.surface),
      };
    }
    final withWarning = !warning
        ? dot
        : Stack(
            clipBehavior: Clip.none,
            children: [
              dot,
              Positioned(
                right: -s * 0.15,
                top: -s * 0.15,
                child: Container(
                  key: const ValueKey('stage-warning'),
                  width: s * 0.5,
                  height: s * 0.5,
                  decoration: BoxDecoration(
                    color: tones.caution,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.surface, width: 1),
                  ),
                ),
              ),
            ],
          );
    final l = AppLocalizations.of(context);
    final name = semanticLabel ?? (l == null ? null : stageName(l, stage, changed: changed));
    final body = Semantics(
      label: name,
      excludeSemantics: name != null,
      child: KeyedSubtree(key: ValueKey('stage-${changed ? 'changed' : stage.name}'), child: withWarning),
    );
    return tooltip && name != null ? Tooltip(message: name, waitDuration: const Duration(milliseconds: 400), child: body) : body;
  }

  static Widget _filled(double s, Color color, Widget? child, Color ring) => Container(
    width: s,
    height: s,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: child,
  );
}

class _DashedRing extends CustomPainter {
  final Color color;
  final double stroke;
  const _DashedRing(this.color, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final r = (size.shortestSide - stroke) / 2;
    final c = size.center(Offset.zero);
    const n = 8;
    const sweep = 2 * math.pi / n;
    for (var i = 0; i < n; i++) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), i * sweep, sweep * 0.6, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedRing old) => old.color != color || old.stroke != stroke;
}

/// 단계 이름(툴팁, 범례, 화면 읽기)
String stageName(AppLocalizations l, ItemStage stage, {bool changed = false}) => changed
    ? l.stage_changed
    : switch (stage) {
        ItemStage.empty => l.stage_empty,
        ItemStage.aiDraft => l.stage_aiDraft,
        ItemStage.labeled => l.stage_labeled,
        ItemStage.submitted => l.stage_submitted,
        ItemStage.needsFix => l.stage_needsFix,
        ItemStage.approved => l.stage_approved,
      };

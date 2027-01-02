// lib/src/shared/ui/guide/work_cycle_guide.dart
//
// 작업 흐름 그림: 빈칸 → (AI 초벌) → 라벨 있음 → 검수 → 승인됨, 수정 필요면 고쳐서 다시 검수, 승인 뒤 바꾸면 다시 검수.
// 단계 점은 앱 곳곳의 StageDot과 같은 모양과 색입니다. 작은 점 하나가 흐름을 따라 움직입니다.
// 라벨링, 검수 사용법 안내와 첫 걸음 카드에서 같은 그림을 씁니다.
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/logic/item_stage.dart';
import '../icons/lucide_icons.dart';
import '../widgets/stage_dot.dart' show stageName;
import 'guide_dialog.dart';
import 'flow_diagram.dart';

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

/// 작업 흐름 그림(공용 흐름 그림 도구로 그림)
FlowDiagram workCycleDiagram(WorkCycleTexts texts, FlowColors c) {
  final s = c.scheme, tn = c.tones;
  return FlowDiagram(
    nodes: [
      FlowNode('empty', const Offset(30, 62), texts.empty, color: tn.unknown),
      FlowNode('ai', const Offset(96, 62), texts.aiDraft, shape: FlowShape.dashedRing, color: tn.ai, icon: LucideIcons.sparkles),
      FlowNode('labeled', const Offset(162, 62), texts.labeled, shape: FlowShape.filled, color: c.status.complete),
      FlowNode('review', const Offset(228, 62), texts.review, color: s.primary, icon: LucideIcons.clipboardCheck),
      FlowNode('approved', const Offset(292, 62), texts.approved, shape: FlowShape.filled, color: tn.success, icon: LucideIcons.check),
      FlowNode('needsFix', const Offset(228, 136), texts.needsFix, shape: FlowShape.filled, color: s.error, icon: LucideIcons.flag, iconColor: s.onError),
    ],
    edges: [
      FlowEdge('empty', 'ai', color: c.line),
      FlowEdge('ai', 'labeled', color: c.line),
      FlowEdge('labeled', 'review', color: c.line),
      FlowEdge('review', 'approved', color: tn.success),
      // 검수 이름 아래에서 시작(글자를 가로지르지 않게)
      FlowEdge('review', 'needsFix', color: s.error, fromShift: const Offset(0, 16)),
      // 라벨 있음의 이름 아래로 들어가게
      FlowEdge(
        'needsFix',
        'labeled',
        color: s.error,
        ctrl: const Offset(188, 138),
        toPoint: const Offset(166, 90),
        label: texts.fixAgain,
        labelAt: const Offset(146, 122),
        labelWidth: 80,
      ),
      FlowEdge(
        'approved',
        'labeled',
        color: tn.caution,
        ctrl: const Offset(228, 4),
        dashed: true,
        label: texts.changed,
        labelAt: const Offset(214, 20),
        labelWidth: 196,
      ),
      FlowEdge('empty', 'labeled', color: c.line, ctrl: const Offset(96, 124), label: texts.byHand, labelAt: const Offset(96, 102), labelWidth: 80),
    ],
    route: const ['empty', 'ai', 'labeled', 'review', 'needsFix', 'labeled', 'review', 'approved'],
  );
}

/// 사용법 안내의 "작업 흐름" 한 장
GuideStep workCycleGuideStep(AppLocalizations l) {
  final texts = WorkCycleTexts.of(l);
  return flowGuideStep('work-cycle', l.guide_cycle_t, l.guide_cycle_b, (c) => workCycleDiagram(texts, c));
}

/// 작업 흐름만 보여 주는 안내(첫 걸음 카드의 "흐름 보기")
Future<void> showWorkCycleGuide(BuildContext context) {
  final l = AppLocalizations.of(context)!;
  return showGuide(context, steps: [workCycleGuideStep(l)], title: l.guide_cycle_t);
}

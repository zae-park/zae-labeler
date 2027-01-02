// lib/src/shared/ui/guide/overview_diagrams.dart
//
// 사용법 안내 첫 장의 "한눈에 보기" 그림들: 프로젝트, 공동 작업, AI 초벌.
// 글 대신 점과 화살표로 흐름을 보여 줍니다(그림 도구는 flow_diagram.dart).
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/logic/item_stage.dart';
import '../icons/lucide_icons.dart';
import '../widgets/stage_dot.dart' show stageName;
import 'flow_diagram.dart';
import 'guide_dialog.dart';
import 'work_cycle_guide.dart' show workCycleGuideStep;

/// 프로젝트 한눈에: 이름과 종류 → 데이터 → 클래스 → 라벨링 → 검수 → 내보내기(AI 초벌이 라벨링을 도움)
GuideStep projectOverviewStep(AppLocalizations l) => flowGuideStep('project-overview', l.guide_pc0_t, l.guide_pc0_b, (c) {
  final s = c.scheme;
  return FlowDiagram(
    nodes: [
      FlowNode('kind', const Offset(30, 56), l.flow_kind, color: s.primary, icon: LucideIcons.tag),
      FlowNode('data', const Offset(100, 56), l.flow_data, color: s.primary, icon: LucideIcons.folderOpen),
      FlowNode('classes', const Offset(170, 56), l.flow_classes, color: s.primary, icon: LucideIcons.tags),
      FlowNode(
        'labeling',
        const Offset(240, 56),
        l.flow_labeling,
        shape: FlowShape.filled,
        color: s.primary,
        icon: LucideIcons.penLine,
        iconColor: s.onPrimary,
      ),
      FlowNode(
        'ai',
        const Offset(300, 56),
        stageName(l, ItemStage.aiDraft),
        shape: FlowShape.dashedRing,
        color: c.tones.ai,
        icon: LucideIcons.sparkles,
        labelWidth: 50,
      ),
      FlowNode('review', const Offset(240, 136), l.cycle_review, color: s.primary, icon: LucideIcons.clipboardCheck),
      FlowNode('export', const Offset(150, 136), l.export_run, shape: FlowShape.filled, color: c.tones.success, icon: LucideIcons.download),
    ],
    edges: [
      FlowEdge('kind', 'data', color: c.line),
      FlowEdge('data', 'classes', color: c.line, label: l.flow_suggest, labelAt: const Offset(135, 30), labelWidth: 90),
      FlowEdge('classes', 'labeling', color: c.line),
      FlowEdge('ai', 'labeling', color: c.tones.ai, dashed: true),
      FlowEdge('labeling', 'review', color: c.line, fromShift: const Offset(0, 18)),
      FlowEdge('review', 'export', color: c.tones.success),
    ],
    route: const ['kind', 'data', 'classes', 'labeling', 'review', 'export'],
  );
});

/// 공동 작업 한눈에: 소유자 →(초대 링크) 편집 →(제출) 검수 → 승인됨, 수정 필요면 되돌림, 보기는 읽기만
GuideStep collabOverviewStep(AppLocalizations l) => flowGuideStep('collab-overview', l.guide_cb0_t, l.guide_cb0_b, (c) {
  final s = c.scheme;
  return FlowDiagram(
    nodes: [
      FlowNode('owner', const Offset(32, 64), l.collab_roleOwner, shape: FlowShape.filled, color: s.primary, icon: LucideIcons.user, iconColor: s.onPrimary),
      FlowNode('editor', const Offset(122, 64), l.collab_roleEditor, color: s.primary, icon: LucideIcons.penLine),
      FlowNode('reviewer', const Offset(212, 64), l.collab_roleReviewer, color: s.primary, icon: LucideIcons.clipboardCheck),
      FlowNode('approved', const Offset(292, 64), stageName(l, ItemStage.approved), shape: FlowShape.filled, color: c.tones.success, icon: LucideIcons.check),
      FlowNode('viewer', const Offset(122, 146), l.collab_roleViewer, color: c.tones.unknown, icon: LucideIcons.eye),
    ],
    edges: [
      FlowEdge('owner', 'editor', color: c.line, label: l.flow_invite, labelAt: const Offset(77, 42), labelWidth: 80),
      FlowEdge('editor', 'reviewer', color: c.line, label: l.flow_submit, labelAt: const Offset(167, 42), labelWidth: 80),
      FlowEdge('reviewer', 'approved', color: c.tones.success),
      FlowEdge(
        'reviewer',
        'editor',
        color: s.error,
        fromShift: const Offset(-4, 32),
        ctrl: const Offset(167, 130),
        toPoint: const Offset(126, 96),
        label: stageName(l, ItemStage.needsFix),
        labelAt: const Offset(176, 122),
        labelWidth: 70,
      ),
      FlowEdge(
        'owner',
        'viewer',
        color: c.tones.unknown,
        fromShift: const Offset(0, 30),
        ctrl: const Offset(38, 146),
        label: l.flow_readOnly,
        labelAt: const Offset(64, 160),
        labelWidth: 70,
      ),
    ],
    route: const ['owner', 'editor', 'reviewer', 'approved'],
  );
});

/// AI 초벌 한눈에: 네 가지 길(기기 안 모델, Claude, PC 에이전트, 예측 가져오기) → AI 초벌 →(확인, 고치기) 라벨 있음 → 검수.
/// 사람 라벨 예시가 AI 초벌을 돕습니다.
GuideStep aiOverviewStep(AppLocalizations l) => flowGuideStep('ai-overview', l.guide_ai0_t, l.guide_ai0_b, (c) {
  final ai = c.tones.ai;
  FlowNode source(String id, double x, String label, IconData icon) =>
      FlowNode(id, Offset(x, 40), label, color: ai, icon: icon, side: FlowLabelSide.above, labelWidth: 58, radius: 9);
  return FlowDiagram(
    nodes: [
      source('local', 30, l.local_title, LucideIcons.cpu),
      source('claude', 90, 'Claude', LucideIcons.sparkles),
      source('agent', 150, l.flow_agent, LucideIcons.terminal),
      source('import', 210, l.flow_import, LucideIcons.fileUp),
      FlowNode(
        'examples',
        const Offset(286, 40),
        l.flow_examples,
        shape: FlowShape.filled,
        color: c.status.complete,
        side: FlowLabelSide.above,
        labelWidth: 62,
        radius: 9,
      ),
      FlowNode('draft', const Offset(90, 120), stageName(l, ItemStage.aiDraft), shape: FlowShape.dashedRing, color: ai, icon: LucideIcons.sparkles),
      FlowNode('labeled', const Offset(196, 120), stageName(l, ItemStage.labeled), shape: FlowShape.filled, color: c.status.complete),
      FlowNode('review', const Offset(290, 120), l.cycle_review, color: c.scheme.primary, icon: LucideIcons.clipboardCheck),
    ],
    edges: [
      for (final id in ['local', 'claude', 'agent', 'import']) FlowEdge(id, 'draft', color: ai.withValues(alpha: 0.55)),
      FlowEdge('examples', 'draft', color: c.status.complete, dashed: true),
      FlowEdge('draft', 'labeled', color: c.line, label: l.flow_checkFix, labelAt: const Offset(143, 139), labelWidth: 56),
      FlowEdge('labeled', 'review', color: c.line),
    ],
    route: const ['local', 'draft', 'labeled', 'review'],
  );
});

/// AI 초벌 사용법(모델 화면과 AI 자동 라벨링 창의 ? 버튼)
Future<void> showAiGuide(BuildContext context) {
  final l = AppLocalizations.of(context)!;
  // 둘째 장: AI 초벌이 승인까지 가는 전체 흐름
  return showGuide(context, steps: [aiOverviewStep(l), workCycleGuideStep(l)], title: l.guide_title_ai);
}

// lib/src/features/agent/presentation/agent_proposal_host.dart
//
// PC 에이전트가 보낸 제안 카드를 어느 화면에서든 오른쪽 아래에 띄웁니다.
// 사용자가 실행을 눌러야 검수 표시를 저장하거나 화면을 엽니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../cloud/cloud.dart' show FeedbackTopic, showFeedbackDialog;
import '../../label/label.dart';
import '../../review/review.dart';
import '../application/agent_proposals.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class AgentProposalHost extends ConsumerWidget {
  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;
  const AgentProposalHost({super.key, required this.child, required this.navigatorKey});

  Future<void> _run(WidgetRef ref, AgentProposal p) async {
    final n = ref.read(agentProposalsProvider.notifier);
    final a = p.action;
    switch (a.kind) {
      case AiActionKind.openItem:
        final project = ref.read(projectByIdProvider(p.projectId));
        if (project == null) return;
        final index = reviewUnitsOf(project).indexWhere((u) => u.$1 == a.itemIds.first);
        if (index < 0 || !await n.confirm(a.id)) return;
        await navigatorKey.currentState?.push(
          MaterialPageRoute<void>(
            builder: (_) => LabelingPage(project: project, initialIndex: index),
          ),
        );
      case AiActionKind.requestFeature:
        if (!await n.confirm(a.id)) return;
        final ctx = navigatorKey.currentContext;
        if (ctx != null && ctx.mounted) await showFeedbackDialog(ctx, topic: FeedbackTopic.ai, initialText: a.note);
      case _:
        await n.confirm(a.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(agentProposalsProvider);
    if (list.isEmpty) return child;
    final l = context.l10n;
    final shown = list.length > 3 ? list.sublist(list.length - 3) : list;
    final waiting = list.where((p) => p.action.state == AiActionState.pending).length;
    final width = MediaQuery.sizeOf(context).width;
    return Stack(
      children: [
        child,
        Positioned(
          right: 12,
          bottom: 12,
          width: width < 420 ? width - 24 : 380,
          child: Material(
            key: const Key('agent-proposals'),
            elevation: 6,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 6, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(LucideIcons.bot, size: 18),
                      const SizedBox(width: 6),
                      Expanded(child: Text(l.agentProposal_title(waiting), style: Theme.of(context).textTheme.titleSmall)),
                      // 이 카드는 화면(Navigator) 바깥에 있어 Tooltip(Overlay 필요)을 쓰지 않습니다.
                      IconButton(
                        key: const Key('agent-proposals-close'),
                        icon: Icon(LucideIcons.x, size: 18, semanticLabel: l.common_close),
                        onPressed: () {
                          final n = ref.read(agentProposalsProvider.notifier);
                          for (final p in n.pending) {
                            n.dismiss(p.id);
                          }
                          n.clearHandled();
                        },
                      ),
                    ],
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.6),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final p in shown)
                            AiActionCard(
                              key: ValueKey('agent-proposal-${p.id}'),
                              header: [if (p.agent.isNotEmpty) p.agent, p.projectName].join(' · '),
                              action: p.action,
                              onRun: () => _run(ref, p),
                              onDismiss: () => ref.read(agentProposalsProvider.notifier).dismiss(p.id),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

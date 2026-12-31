// lib/src/features/agent/presentation/widgets/agent_step_widgets.dart
//
// 연결 화면의 진행 막대와 단계 줄(번호 점·진행 중 맥박).
import 'package:material_ui/material_ui.dart';

import '../../../../shared/ui/theme/app_theme.dart';
import '../../domain/agent_progress.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 맨 위 진행 막대: "2/4 · 앱과 연결".
class AgentProgressHeader extends StatelessWidget {
  final int done;
  final int total;
  final String title;
  final Widget? trailing;
  const AgentProgressHeader({super.key, required this.done, required this.total, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ok = StatusColors.of(context).complete;
    final finished = done == total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              '$done/$total',
              key: const ValueKey('agent-progress'),
              style: theme.textTheme.labelLarge?.copyWith(color: finished ? ok : theme.colorScheme.primary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(
                  title,
                  key: ValueKey(title),
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 8),
        TweenAnimationBuilder<double>(
          tween: Tween(end: total == 0 ? 0 : done / total),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (_, v, _) => ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: v, minHeight: 6, color: finished ? ok : null),
          ),
        ),
      ],
    );
  }
}

/// 단계 한 줄: 왼쪽 표시(번호·진행 중·체크·오류)와 잇는 선, 지금 단계만 내용을 펼칩니다.
class AgentStepTile extends StatelessWidget {
  final String id;
  final int index;
  final String title;
  final String summary;
  final AgentStepState state;
  final bool expanded;
  final bool last;
  final List<Widget> children;
  const AgentStepTile({
    super.key,
    required this.id,
    required this.index,
    required this.title,
    required this.summary,
    required this.state,
    required this.expanded,
    required this.last,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ok = StatusColors.of(context).complete;
    final color = switch (state) {
      AgentStepState.done => ok,
      AgentStepState.active => scheme.primary,
      AgentStepState.error => scheme.error,
      AgentStepState.todo => scheme.outline,
    };
    final indicator = AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      transitionBuilder: (child, a) => ScaleTransition(
        scale: CurvedAnimation(parent: a, curve: Curves.elasticOut, reverseCurve: Curves.easeIn),
        child: child,
      ),
      child: switch (state) {
        AgentStepState.done => _Dot(
          key: ValueKey('agent-step-$id-done'),
          color: ok,
          filled: true,
          child: const Icon(LucideIcons.check, size: 18, color: Colors.white),
        ),
        AgentStepState.error => _Dot(
          key: ValueKey('agent-step-$id-error'),
          color: scheme.error,
          filled: true,
          child: const Icon(LucideIcons.circleAlert, size: 18, color: Colors.white),
        ),
        AgentStepState.active => _Pulse(key: ValueKey('agent-step-$id-active'), color: scheme.primary, label: '$index'),
        AgentStepState.todo => _Dot(
          key: ValueKey('agent-step-$id-todo'),
          color: scheme.outline,
          filled: false,
          child: Text('$index', style: theme.textTheme.labelMedium),
        ),
      },
    );
    final content = Padding(
      padding: EdgeInsets.only(left: 44, bottom: last ? 0 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 5),
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: expanded ? FontWeight.w700 : FontWeight.w500,
              color: state == AgentStepState.todo ? scheme.onSurfaceVariant : null,
            ),
          ),
          const SizedBox(height: 2),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              summary,
              key: ValueKey('agent-step-$id-summary-$summary'),
              style: theme.textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topLeft,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
    // 왼쪽 선은 내용 높이만큼(내용이 Stack 크기를 정함).
    return Stack(
      children: [
        if (!last)
          Positioned(
            left: 15,
            top: 36,
            bottom: 4,
            child: AnimatedContainer(duration: const Duration(milliseconds: 450), width: 2, color: state == AgentStepState.done ? ok : scheme.outlineVariant),
          ),
        content,
        Positioned(
          left: 0,
          top: 0,
          child: SizedBox.square(dimension: 32, child: Center(child: indicator)),
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  final bool filled;
  final Widget child;
  const _Dot({super.key, required this.color, required this.filled, required this.child});

  @override
  Widget build(BuildContext context) => Container(
    width: 28,
    height: 28,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: filled ? color : null,
      border: filled ? null : Border.all(color: color, width: 1.5),
    ),
    child: child,
  );
}

/// 지금 단계: 번호 둘레가 은은하게 퍼집니다.
class _Pulse extends StatefulWidget {
  final Color color;
  final String label;
  const _Pulse({super.key, required this.color, required this.label});

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final t = Curves.easeOut.transform(_c.value);
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 28 + 8 * t,
              height: 28 + 8 * t,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: 0.28 * (1 - t)),
              ),
            ),
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color),
              child: Text(widget.label, style: style),
            ),
          ],
        );
      },
    );
  }
}

/// 데스크톱 자동 등록 결과(앱마다 한 줄).

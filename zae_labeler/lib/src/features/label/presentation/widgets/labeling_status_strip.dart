// lib/src/features/label/presentation/widgets/labeling_status_strip.dart
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

/// 항목별 상태를 번호 칸으로 한 줄에 보여 주고, 누르면 그 항목으로 이동합니다.
/// 현재 항목이 바뀌면 화면 가운데로 스크롤합니다.
class LabelingStatusStrip extends StatefulWidget {
  final int count;
  final int currentIndex;
  final LabelStatus Function(int index) statusAt;
  final ValueChanged<int> onTap;

  /// AI 초벌(확인 대기) 항목은 따로 색칠합니다.
  final bool Function(int index)? isAiDraft;

  const LabelingStatusStrip({super.key, required this.count, required this.currentIndex, required this.statusAt, required this.onTap, this.isAiDraft});

  static const double tileWidth = 36;
  static const double gap = 4;

  @override
  State<LabelingStatusStrip> createState() => _LabelingStatusStripState();
}

class _LabelingStatusStripState extends State<LabelingStatusStrip> {
  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _center(animate: false));
  }

  @override
  void didUpdateWidget(covariant LabelingStatusStrip old) {
    super.didUpdateWidget(old);
    if (old.currentIndex != widget.currentIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _center(animate: true));
    }
  }

  void _center({required bool animate}) {
    if (!mounted || !_controller.hasClients) return;
    final pos = _controller.position;
    const step = LabelingStatusStrip.tileWidth + LabelingStatusStrip.gap;
    final target = (widget.currentIndex * step - (pos.viewportDimension - LabelingStatusStrip.tileWidth) / 2).clamp(0.0, pos.maxScrollExtent);
    animate ? _controller.animateTo(target, duration: const Duration(milliseconds: 200), curve: Curves.easeOut) : _controller.jumpTo(target);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = StatusColors.of(context);
    return SizedBox(
      height: 32,
      child: ListView.separated(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: widget.count,
        separatorBuilder: (_, __) => const SizedBox(width: LabelingStatusStrip.gap),
        itemBuilder: (context, i) {
          final status = widget.statusAt(i);
          final current = i == widget.currentIndex;
          final ai = status != LabelStatus.incomplete && (widget.isAiDraft?.call(i) ?? false);
          final fill = ai
              ? scheme.tertiary
              : switch (status) {
                  LabelStatus.complete => colors.complete,
                  LabelStatus.warning => colors.warning,
                  LabelStatus.incomplete => colors.incomplete,
                };
          final onFill = status == LabelStatus.incomplete ? scheme.onSurfaceVariant : scheme.surface;
          return Semantics(
            button: true,
            selected: current,
            label: '${i + 1}',
            child: InkWell(
              key: ValueKey('strip-$i'),
              onTap: () => widget.onTap(i),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                width: LabelingStatusStrip.tileWidth,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(6),
                  border: current ? Border.all(color: scheme.primary, width: 2.5) : null,
                ),
                child: Text(
                  '${i + 1}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: onFill, fontWeight: current ? FontWeight.w700 : null),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

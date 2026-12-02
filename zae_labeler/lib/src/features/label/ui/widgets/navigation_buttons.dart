// lib/src/features/label/ui/widgets/navigation_buttons.dart
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/common/i18n.dart';

/// 이전 / (가운데 위치 표시) / 다음 미완료 / 다음. 이동이 진행되는 동안 중복 입력을 막습니다.
class NavigationButtons extends StatefulWidget {
  final Future<void> Function() onPrevious;
  final Future<void> Function() onNext;
  final Future<void> Function()? onNextIncomplete;
  final bool hasPrevious;
  final bool hasNext;
  final Widget? center;

  const NavigationButtons({
    super.key,
    required this.onPrevious,
    required this.onNext,
    this.onNextIncomplete,
    this.hasPrevious = true,
    this.hasNext = true,
    this.center,
  });

  @override
  State<NavigationButtons> createState() => _NavigationButtonsState();
}

class _NavigationButtonsState extends State<NavigationButtons> {
  bool _isLoading = false;

  Future<void> _handle(Future<void> Function() action) async {
    setState(() => _isLoading = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        children: [
          OutlinedButton.icon(
            onPressed: _isLoading || !widget.hasPrevious ? null : () => _handle(widget.onPrevious),
            icon: const Icon(Icons.chevron_left),
            label: Text(l.navigation_prev),
          ),
          Expanded(child: Center(child: widget.center ?? const SizedBox.shrink())),
          if (widget.onNextIncomplete != null) ...[
            TextButton.icon(
              onPressed: _isLoading ? null : () => _handle(widget.onNextIncomplete!),
              icon: const Icon(Icons.skip_next_outlined),
              label: Text(l.labeling_nextIncomplete),
            ),
            const SizedBox(width: 8),
          ],
          FilledButton.icon(
            onPressed: _isLoading || !widget.hasNext ? null : () => _handle(widget.onNext),
            icon: const Icon(Icons.chevron_right),
            iconAlignment: IconAlignment.end,
            label: Text(l.navigation_next),
          ),
        ],
      ),
    );
  }
}

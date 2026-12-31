// lib/src/features/label/presentation/widgets/navigation_buttons.dart
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 이전 / (가운데 위치 표시) / 다음 미완료 / 다음. 이동이 진행되는 동안 중복 입력을 막습니다.
class NavigationButtons extends StatefulWidget {
  final Future<void> Function() onPrevious;
  final Future<void> Function() onNext;
  final Future<void> Function()? onNextIncomplete;
  final bool hasPrevious;
  final bool hasNext;
  final Widget? center;

  /// 휴대폰: 이전·다음 미완료는 아이콘만 쓰고 한 줄에 담습니다.
  final bool compact;

  const NavigationButtons({
    super.key,
    required this.onPrevious,
    required this.onNext,
    this.onNextIncomplete,
    this.hasPrevious = true,
    this.hasNext = true,
    this.center,
    this.compact = false,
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
    if (widget.compact) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
          child: Row(
            children: [
              IconButton.outlined(
                tooltip: l.navigation_prev,
                onPressed: _isLoading || !widget.hasPrevious ? null : () => _handle(widget.onPrevious),
                icon: const Icon(LucideIcons.chevronLeft),
              ),
              Expanded(child: widget.center ?? const SizedBox.shrink()),
              if (widget.onNextIncomplete != null)
                IconButton(
                  tooltip: l.labeling_nextIncomplete,
                  onPressed: _isLoading ? null : () => _handle(widget.onNextIncomplete!),
                  icon: const Icon(LucideIcons.skipForward),
                ),
              const SizedBox(width: 4),
              FilledButton.icon(
                onPressed: _isLoading || !widget.hasNext ? null : () => _handle(widget.onNext),
                icon: const Icon(LucideIcons.chevronRight),
                iconAlignment: IconAlignment.end,
                label: Text(l.navigation_next),
              ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        children: [
          OutlinedButton.icon(
            onPressed: _isLoading || !widget.hasPrevious ? null : () => _handle(widget.onPrevious),
            icon: const Icon(LucideIcons.chevronLeft),
            label: Text(l.navigation_prev),
          ),
          Expanded(child: Center(child: widget.center ?? const SizedBox.shrink())),
          if (widget.onNextIncomplete != null) ...[
            TextButton.icon(
              onPressed: _isLoading ? null : () => _handle(widget.onNextIncomplete!),
              icon: const Icon(LucideIcons.skipForward),
              label: Text(l.labeling_nextIncomplete),
            ),
            const SizedBox(width: 8),
          ],
          FilledButton.icon(
            onPressed: _isLoading || !widget.hasNext ? null : () => _handle(widget.onNext),
            icon: const Icon(LucideIcons.chevronRight),
            iconAlignment: IconAlignment.end,
            label: Text(l.navigation_next),
          ),
        ],
      ),
    );
  }
}

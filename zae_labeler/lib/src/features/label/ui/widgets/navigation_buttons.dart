// lib/src/features/label/ui/widgets/navigation_buttons.dart
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/common/i18n.dart';

/// 이전/다음 버튼. 이동이 진행되는 동안 중복 입력을 막습니다.
class NavigationButtons extends StatefulWidget {
  final Future<void> Function() onPrevious;
  final Future<void> Function() onNext;
  final bool hasPrevious;
  final bool hasNext;

  const NavigationButtons({super.key, required this.onPrevious, required this.onNext, this.hasPrevious = true, this.hasNext = true});

  @override
  State<NavigationButtons> createState() => _NavigationButtonsState();
}

class _NavigationButtonsState extends State<NavigationButtons> {
  bool _isLoading = false;

  static const _indicator = SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2));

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
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          OutlinedButton.icon(
            onPressed: _isLoading || !widget.hasPrevious ? null : () => _handle(widget.onPrevious),
            icon: const Icon(Icons.chevron_left),
            label: _isLoading ? _indicator : Text(context.l10n.navigation_prev),
          ),
          FilledButton.icon(
            onPressed: _isLoading || !widget.hasNext ? null : () => _handle(widget.onNext),
            icon: const Icon(Icons.chevron_right),
            iconAlignment: IconAlignment.end,
            label: _isLoading ? _indicator : Text(context.l10n.navigation_next),
          ),
        ],
      ),
    );
  }
}

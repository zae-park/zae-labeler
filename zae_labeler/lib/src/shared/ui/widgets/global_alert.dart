import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

enum AlertType { info, success, error }

/// 화면 상단 알림을 순서대로 하나씩 보여줍니다.
///
/// 요청 시점에 **루트 Overlay**를 잡아 두므로, 알림을 요청한 화면이 닫혀도(예: 저장 후 pop)
/// 대기 중인 알림이 안전하게 표시됩니다.
class GlobalAlertManager {
  static final _queue = <_AlertRequest>[];
  static bool _isShowing = false;

  /// 오류 알림의 "알리기" 버튼(앱이 시작할 때 의견 창을 연결). 없으면 버튼을 보이지 않습니다.
  static void Function(BuildContext context, String message)? reportProblem;

  /// 버튼 글
  static String reportLabel = 'Report';

  static void show(BuildContext context, String message, {AlertType type = AlertType.info, Duration duration = const Duration(seconds: 2)}) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    // 알리기 버튼이 있으면 누를 시간을 더 줍니다.
    if (type == AlertType.error && reportProblem != null && duration < const Duration(seconds: 5)) duration = const Duration(seconds: 5);
    _queue.add(_AlertRequest(message, type, duration, overlay));
    if (!_isShowing) _showNext();
  }

  static void _showNext() {
    // 그 사이 사라진 Overlay(앱 재시작 등)에 대한 요청은 건너뜁니다.
    while (_queue.isNotEmpty && !_queue.first.overlay.mounted) {
      _queue.removeAt(0);
    }
    if (_queue.isEmpty) {
      _isShowing = false;
      return;
    }

    _isShowing = true;
    final current = _queue.removeAt(0);
    late final OverlayEntry entry;
    final report = reportProblem;
    entry = OverlayEntry(
      builder: (_) => _GlobalAlertWidget(
        message: current.message,
        type: current.type,
        onReport: current.type == AlertType.error && report != null
            ? () {
                if (entry.mounted) entry.remove();
                report(current.overlay.context, current.message);
              }
            : null,
      ),
    );
    current.overlay.insert(entry);

    Future.delayed(current.duration, () {
      if (entry.mounted) entry.remove();
      _showNext(); // 다음 알림
    });
  }
}

class _AlertRequest {
  final String message;
  final AlertType type;
  final Duration duration;
  final OverlayState overlay;

  _AlertRequest(this.message, this.type, this.duration, this.overlay);
}

class _GlobalAlertWidget extends StatelessWidget {
  final String message;
  final AlertType type;
  final VoidCallback? onReport;

  const _GlobalAlertWidget({required this.message, required this.type, this.onReport});

  Color backgroundColor(BuildContext context) => switch (type) {
    AlertType.success => context.tones.success,
    AlertType.error => Theme.of(context).colorScheme.error,
    AlertType.info => Colors.black87,
  };

  IconData get icon {
    switch (type) {
      case AlertType.success:
        return LucideIcons.circleCheck;
      case AlertType.error:
        return LucideIcons.circleAlert;
      case AlertType.info:
        return LucideIcons.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).viewPadding.top + 16,
      left: 20,
      right: 20,
      child: Material(
        color: Colors.transparent,
        child: AnimatedOpacity(
          opacity: 1,
          duration: const Duration(milliseconds: 250),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: backgroundColor(context),
              borderRadius: BorderRadius.circular(30),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onReport != null)
                  TextButton(
                    key: const Key('alert-report'),
                    style: TextButton.styleFrom(foregroundColor: Colors.white, visualDensity: VisualDensity.compact),
                    onPressed: onReport,
                    child: Text(GlobalAlertManager.reportLabel),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// lib/src/features/project/presentation/widgets/file_drop_area.dart
//
// 이 위젯이 화면에 있는 동안 파일·폴더를 페이지 어디에 끌어다 놓아도 받습니다(웹).
// 끄는 동안 화면 전체에 "놓으면 추가" 안내를 띄웁니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../../infra/drop/file_drop.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

final fileDropTargetProvider = Provider<FileDropTarget>((ref) => createFileDropTarget());

class FileDropArea extends ConsumerStatefulWidget {
  final Widget child;
  final Future<void> Function(DroppedItems items) onDrop;
  final bool enabled;

  const FileDropArea({super.key, required this.child, required this.onDrop, this.enabled = true});

  @override
  ConsumerState<FileDropArea> createState() => _FileDropAreaState();
}

class _FileDropAreaState extends ConsumerState<FileDropArea> {
  final _overlay = OverlayPortalController();
  void Function()? _stop;

  @override
  void initState() {
    super.initState();
    _stop = ref
        .read(fileDropTargetProvider)
        .listen(
          onHover: (on) {
            if (!mounted) return;
            on && widget.enabled ? _overlay.show() : _overlay.hide();
          },
          onDrop: (items) {
            if (mounted && widget.enabled) widget.onDrop(items);
          },
        );
  }

  @override
  void dispose() {
    _stop?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      controller: _overlay,
      overlayChildBuilder: (context) {
        final theme = Theme.of(context);
        return Positioned.fill(
          child: IgnorePointer(
            child: Container(
              margin: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                border: Border.all(color: theme.colorScheme.primary, width: 2),
              ),
              alignment: Alignment.center,
              child: Material(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.fileDown, color: theme.colorScheme.onPrimaryContainer),
                      const SizedBox(width: 8),
                      Text(context.l10n.data_dropHere, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

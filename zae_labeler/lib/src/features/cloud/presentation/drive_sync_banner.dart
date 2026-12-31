// lib/src/features/cloud/presentation/drive_sync_banner.dart
//
// 라벨링 화면 위 "Drive 자동 보관" 알림: 이 기기에 없는 파일 받기, 아직 올리지 않은 파일 올리기, 진행 표시.
// 자동 보관을 켠 개인 프로젝트에서만 보입니다. 검수 화면 위에도 같은 알림을 둡니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../core/models/project/project_model.dart';
import '../../datasource/datasource.dart';
import '../application/drive_auto_backup.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class DriveSyncBanner extends ConsumerStatefulWidget {
  final Project project;

  /// 받기 버튼을 누를 때 지금 보고 있는 항목(그 항목부터 받음)
  final String Function()? currentItemId;

  /// 파일을 받은 뒤(화면을 다시 그리게)
  final Future<void> Function()? onDownloaded;

  /// 보일 때만 두르는 바깥 여백(숨으면 자리를 차지하지 않음)
  final EdgeInsets padding;

  const DriveSyncBanner({super.key, required this.project, this.currentItemId, this.onDownloaded, this.padding = EdgeInsets.zero});

  @override
  ConsumerState<DriveSyncBanner> createState() => _DriveSyncBannerState();
}

class _DriveSyncBannerState extends ConsumerState<DriveSyncBanner> {
  bool _hidden = false;

  DriveAutoBackup get _ctl => ref.read(driveAutoBackupProvider.notifier);

  @override
  void initState() {
    super.initState();
    if (widget.project.driveBackup) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ctl.refresh(widget.project);
      });
    }
  }

  Future<void> _download() async {
    final n = await _ctl.download(widget.project, first: widget.currentItemId?.call());
    if (n > 0) await widget.onDownloaded?.call();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.project;
    if (_hidden || !p.driveBackup) return const SizedBox.shrink();
    final s = ref.watch(driveAutoBackupProvider.select((m) => m[p.id]));
    if (s == null || !_ctl.supports(p)) return const SizedBox.shrink();
    final l = context.l10n;
    final theme = Theme.of(context);

    final String text;
    Widget? action;
    if (s.busy) {
      final (d, t) = s.progress ?? (0, 0);
      text = s.uploading! ? l.driveAuto_uploading(d, t) : l.driveAuto_downloading(d, t);
    } else if (s.error != null) {
      text = '${l.driveAuto_failed}\n${s.error is DriveException ? driveProblemText(l, (s.error! as DriveException).problem) : '${s.error}'}';
      action = TextButton(key: const Key('drive-sync-retry'), onPressed: () => _ctl.connectAndSync(p), child: Text(l.common_retry));
    } else if (s.toDownload > 0) {
      text = l.driveAuto_missingHere(s.toDownload);
      action = FilledButton.tonal(key: const Key('drive-sync-download'), onPressed: _download, child: Text(l.driveAuto_download));
    } else if (s.toUpload > 0 && !s.connected) {
      text = l.driveAuto_notUploaded(s.toUpload);
      action = FilledButton.tonal(key: const Key('drive-sync-upload'), onPressed: () => _ctl.connectAndSync(p), child: Text(l.driveAuto_connectUpload));
    } else {
      return const SizedBox.shrink();
    }

    final banner = Material(
      key: const Key('drive-sync-banner'),
      elevation: 2,
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: LayoutBuilder(
          builder: (context, box) {
            // 좁으면(휴대폰 검수 화면) 버튼을 문구 아래로 내립니다.
            final stacked = action != null && box.maxWidth < 440;
            final close = s.busy
                ? null
                : IconButton(
                    tooltip: l.common_close,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(LucideIcons.x, size: 18),
                    onPressed: () => setState(() => _hidden = true),
                  );
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.hardDriveUpload, size: 20, color: theme.colorScheme.onSecondaryContainer),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSecondaryContainer)),
                    ),
                    if (!stacked) ?action,
                    ?close,
                  ],
                ),
                if (stacked)
                  Padding(
                    padding: const EdgeInsets.only(right: 8, top: 4),
                    child: Align(alignment: AlignmentDirectional.centerEnd, child: action),
                  ),
                if (s.busy) ...[
                  const SizedBox(height: 6),
                  LinearProgressIndicator(value: s.progress == null || s.progress!.$2 == 0 ? null : s.progress!.$1 / s.progress!.$2),
                  const SizedBox(height: 4),
                ],
              ],
            );
          },
        ),
      ),
    );
    return widget.padding == EdgeInsets.zero ? banner : Padding(padding: widget.padding, child: banner);
  }
}

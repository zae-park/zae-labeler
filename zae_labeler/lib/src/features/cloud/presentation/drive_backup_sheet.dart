// lib/src/features/cloud/presentation/drive_backup_sheet.dart
//
// 개인 프로젝트 데이터 파일을 내 Google Drive에 보관하고 다른 기기에서 받기(웹).
// Google 로그인 팝업은 버튼을 누를 때만 열 수 있어서, 처음에 "Google Drive 연결"을 누릅니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../core/models/project/project_model.dart';
import '../../datasource/datasource.dart';
import '../../project/project.dart';
import 'feedback_dialog.dart';
import '../application/feedback.dart' show FeedbackTopic;
import '../application/collab_data.dart';
import '../application/drive_auto_backup.dart';
import '../data/data_drive.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 이 기기에서 Drive 보관을 쓸 수 있는지(웹 + Drive 설정)
final driveBackupAvailableProvider = Provider<bool>((ref) => ref.watch(dataDriveProvider).available);

Future<void> showDriveBackupSheet(BuildContext context, Project project) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  constraints: const BoxConstraints(maxWidth: 560),
  builder: (_) => DriveBackupSheet(project: project),
);

class DriveBackupSheet extends ConsumerStatefulWidget {
  final Project project;
  const DriveBackupSheet({super.key, required this.project});

  @override
  ConsumerState<DriveBackupSheet> createState() => _DriveBackupSheetState();
}

class _DriveBackupSheetState extends ConsumerState<DriveBackupSheet> {
  DriveBackupStatus? _status;
  String? _email;
  bool _busy = false;
  (int, int)? _progress;

  CollabDataController get _ctl => ref.read(collabDataProvider);

  @override
  void initState() {
    super.initState();
    final drive = ref.read(dataDriveProvider);
    if (drive.available) drive.prepare().catchError((Object e) => debugPrint('⚠️ [DriveBackup] prepare: $e'));
  }

  void _onProgress(int d, int t) {
    if (mounted) setState(() => _progress = (d, t));
  }

  Future<void> _run(Future<String?> Function() job) async {
    setState(() {
      _busy = true;
      _progress = null;
    });
    try {
      final msg = await job();
      if (mounted && msg != null) GlobalAlertManager.show(context, msg, type: AlertType.success, duration: const Duration(seconds: 3));
    } catch (e) {
      if (mounted) {
        final l = context.l10n;
        final text = e is DriveException ? driveProblemText(l, e.problem) : '$e';
        GlobalAlertManager.show(context, '${l.collabSetup_storageFailed}\n$text', type: AlertType.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 연결하고 상태를 확인합니다. 버튼 처리 안에서 바로 불러야 팝업이 막히지 않습니다.
  Future<void> _check() => _run(() async {
    final s = await _ctl.driveStatus(widget.project, onProgress: _onProgress);
    if (mounted) {
      setState(() {
        _status = s;
        _email = ref.read(dataDriveProvider).email;
      });
    }
    return null;
  });

  Future<void> _upload(DriveBackupStatus s) => _run(() async {
    final r = await _ctl.backupToDrive(widget.project, s, onProgress: _onProgress);
    final next = await _ctl.driveStatus(widget.project);
    if (!mounted) return null;
    setState(() => _status = next);
    final l = context.l10n;
    final skipped = r.tooLarge + r.overQuota + r.failed;
    return skipped == 0
        ? l.collabSetup_uploaded(r.uploaded)
        : '${l.collabSetup_uploaded(r.uploaded)}\n${l.collabSetup_uploadSkipped(r.tooLarge, r.overQuota, r.failed)}';
  });

  Future<void> _download(DriveBackupStatus s) => _run(() async {
    final n = await _ctl.restoreFromDrive(widget.project, s, onProgress: _onProgress);
    final next = await _ctl.driveStatus(widget.project);
    if (!mounted) return null;
    setState(() => _status = next);
    return context.l10n.collabSetup_downloaded(n);
  });

  /// 최신 프로젝트(자동 보관 스위치를 바꾸면 목록에서 갱신됨)
  Project get _project => ref.read(projectListProvider).value?.where((p) => p.id == widget.project.id).firstOrNull ?? widget.project;

  /// 자동 보관 켜기·끄기. 켤 때는 연결 팝업이 뜰 수 있어 버튼 처리 안에서 바로 부릅니다.
  Future<void> _toggleAuto(bool on) => _run(() async {
    await ref.read(driveAutoBackupProvider.notifier).setEnabled(_project, on);
    if (on) {
      final next = await _ctl.driveStatus(_project);
      if (mounted) {
        setState(() {
          _status = next;
          _email = ref.read(dataDriveProvider).email;
        });
      }
    }
    return null;
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final available = ref.watch(driveBackupAvailableProvider);
    final auto =
        ref.watch(projectListProvider.select((v) => v.value?.where((p) => p.id == widget.project.id).firstOrNull?.driveBackup)) ?? widget.project.driveBackup;
    final s = _status;
    final a = s?.availability;
    final here = a?.ready ?? 0;
    final upload = a?.uploadable.length ?? 0;
    final download = s?.downloadable.length ?? 0;
    final missing = a?.count(DataSource.missing) ?? 0;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.driveBackup_title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 2),
            Text(widget.project.name, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 12),
            Text(l.driveBackup_intro, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            if (available)
              SwitchListTile(
                key: const Key('drive-auto-backup'),
                contentPadding: EdgeInsets.zero,
                value: auto,
                title: Text(l.driveAuto_switch),
                subtitle: Text(l.driveAuto_switchHint),
                onChanged: _busy ? null : _toggleAuto,
              ),
            const SizedBox(height: 8),
            if (!available) ...[
              Text(l.driveBackup_webOnly, key: const Key('drive-backup-web-only'), style: theme.textTheme.bodyMedium),
              // 데스크톱 Drive는 아직 없음: 필요한 사람이 요청하게(요청이 쌓이면 만듦)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('drive-backup-request-desktop'),
                  icon: const Icon(LucideIcons.megaphone, size: 18),
                  label: Text(l.feedback_wantDesktopDrive),
                  onPressed: () => showFeedbackDialog(context, topic: FeedbackTopic.desktopDrive, initialText: l.feedback_desktopDriveText),
                ),
              ),
            ] else if (s == null)
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  key: const Key('drive-backup-connect'),
                  icon: const Icon(LucideIcons.hardDriveUpload),
                  label: Text(l.driveBackup_connect),
                  onPressed: _busy ? null : _check,
                ),
              )
            else ...[
              if (_email != null && _email!.isNotEmpty) Text(_email!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              const SizedBox(height: 4),
              Text(l.driveBackup_status(here, s.entries.length, a!.total), key: const Key('drive-backup-status'), style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (download > 0)
                    FilledButton.icon(
                      key: const Key('drive-backup-download'),
                      icon: const Icon(LucideIcons.download),
                      label: Text(l.driveBackup_download(download)),
                      onPressed: _busy ? null : () => _download(s),
                    ),
                  if (upload > 0)
                    FilledButton.tonalIcon(
                      key: const Key('drive-backup-upload'),
                      icon: const Icon(LucideIcons.upload),
                      label: Text(l.driveBackup_upload(upload)),
                      onPressed: _busy ? null : () => _upload(s),
                    ),
                ],
              ),
              if (download == 0 && upload == 0 && missing == 0)
                Text(l.driveBackup_synced, key: const Key('drive-backup-synced'), style: theme.textTheme.bodyMedium),
              if (missing > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(l.driveBackup_missing(missing), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
                ),
            ],
            if (_busy) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(value: _progress == null || _progress!.$2 == 0 ? null : _progress!.$1 / _progress!.$2),
              if (_progress != null) ...[
                const SizedBox(height: 4),
                Text(l.collabSetup_progress(_progress!.$1, _progress!.$2), style: theme.textTheme.bodySmall),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

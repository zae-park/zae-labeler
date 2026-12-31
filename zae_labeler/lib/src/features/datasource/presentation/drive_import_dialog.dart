// lib/src/features/datasource/presentation/drive_import_dialog.dart
//
// Google Drive에서 파일 고르기 + 단계 점검.
// 설정 확인 → 구성 요소 불러오기 → Google 권한 → 파일 고르기 → 내려받기를 보여 주고,
// 막힌 단계에는 해결 버튼을 붙입니다.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../cloud/cloud.dart' show formatBytes;
import '../application/bucket_doctor.dart' show CheckState;
import '../data/drive_gateway.dart';
import '../application/drive_import.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

enum DriveStep { config, load, auth, pick, download }

/// 이 탭에서 받은 토큰(1시간 유효). 다시 고를 때 팝업을 줄입니다.
String? _cachedToken;
DateTime? _cachedAt;

/// 테스트용: 저장된 토큰을 지웁니다.
void clearDriveTokenCache() {
  _cachedToken = null;
  _cachedAt = null;
}

/// 드라이브 가져오기 창을 엽니다. 가져오기를 누르면 내려받은 파일을 돌려줍니다.
Future<List<DriveDownloaded>?> showDriveImportDialog(BuildContext context) =>
    showDialog<List<DriveDownloaded>>(context: context, builder: (_) => const DriveImportDialog());

class DriveImportDialog extends ConsumerStatefulWidget {
  const DriveImportDialog({super.key});

  @override
  ConsumerState<DriveImportDialog> createState() => _DriveImportDialogState();
}

class _StepState {
  final CheckState state;
  final DriveProblem? problem;
  final int? count;
  const _StepState(this.state, {this.problem, this.count});
}

class _DriveImportDialogState extends ConsumerState<DriveImportDialog> {
  final _steps = {for (final s in DriveStep.values) s: const _StepState(CheckState.waiting)};
  DriveDownloadResult? _result;
  int _done = 0, _total = 0;
  bool _busy = false;

  DriveConfig get _config => ref.read(driveConfigProvider);
  DriveGateway get _gateway => ref.read(driveGatewayProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
  }

  void _set(DriveStep s, CheckState st, {DriveProblem? problem, int? count}) {
    if (!mounted) return;
    setState(() => _steps[s] = _StepState(st, problem: problem, count: count));
  }

  void _resetFrom(DriveStep from) {
    for (final s in DriveStep.values.where((s) => s.index >= from.index)) {
      _steps[s] = const _StepState(CheckState.waiting);
    }
  }

  Future<void> _prepare() async {
    if (!_gateway.supported) return _set(DriveStep.config, CheckState.fail, problem: DriveProblem.unsupported);
    if (!_config.ready) return _set(DriveStep.config, CheckState.fail, problem: DriveProblem.notConfigured);
    _set(DriveStep.config, CheckState.ok);
    _set(DriveStep.load, CheckState.running);
    try {
      await _gateway.prepare(clientId: _config.clientId);
      _set(DriveStep.load, CheckState.ok);
    } on DriveException catch (e) {
      _set(DriveStep.load, CheckState.fail, problem: e.problem);
    } catch (_) {
      _set(DriveStep.load, CheckState.fail, problem: DriveProblem.scriptFailed);
    }
  }

  bool get _ready => _steps[DriveStep.load]!.state == CheckState.ok;

  Future<void> _pick({bool consent = false}) async {
    if (!_ready || _busy) return;
    setState(() {
      _busy = true;
      _result = null;
      _resetFrom(DriveStep.auth);
    });
    try {
      // 1) 권한 — 클릭 처리 안에서 바로 요청해야 팝업이 막히지 않습니다.
      String token;
      final fresh = _cachedToken != null && _cachedAt != null && DateTime.now().difference(_cachedAt!) < const Duration(minutes: 50);
      if (fresh && !consent) {
        token = _cachedToken!;
      } else {
        _set(DriveStep.auth, CheckState.running);
        token = await _gateway.requestToken(consent: consent);
        _cachedToken = token;
        _cachedAt = DateTime.now();
      }
      _set(DriveStep.auth, CheckState.ok);

      // 2) 고르기
      _set(DriveStep.pick, CheckState.running);
      final lang = mounted ? Localizations.localeOf(context).languageCode : null;
      final picked = await _gateway.pick(token: token, apiKey: _config.apiKey, appId: _config.appId, mimeTypes: driveMimeTypes, locale: lang);
      if (picked == null || picked.isEmpty) {
        _set(DriveStep.pick, CheckState.warn, problem: DriveProblem.cancelled);
        return;
      }
      _set(DriveStep.pick, CheckState.ok, count: picked.length);

      // 3) 내려받기
      _set(DriveStep.download, CheckState.running);
      final result = await ref
          .read(driveImporterProvider)
          .downloadAll(
            token,
            picked,
            onProgress: (d, t) => mounted
                ? setState(() {
                    _done = d;
                    _total = t;
                  })
                : null,
            // 창을 닫으면 남은 파일은 받지 않습니다.
            cancelled: () => !mounted,
          );
      if (!mounted) return;
      setState(() => _result = result);
      if (result.files.isEmpty) {
        if (result.problem == DriveProblem.noPermission) clearDriveTokenCache();
        _set(DriveStep.download, CheckState.fail, problem: result.problem ?? DriveProblem.cancelled, count: picked.length);
      } else {
        _set(
          DriveStep.download,
          result.failed > 0 || result.skipped > 0 || result.overBudget > 0 ? CheckState.warn : CheckState.ok,
          problem: result.failed > 0 ? result.problem : null,
          count: result.files.length,
        );
      }
    } on DriveException catch (e) {
      final step = _steps[DriveStep.auth]!.state == CheckState.ok ? DriveStep.pick : DriveStep.auth;
      _set(step, CheckState.fail, problem: e.problem);
    } catch (_) {
      _set(DriveStep.pick, CheckState.fail, problem: DriveProblem.network);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(Uri url) async {
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  String _title(AppLocalizations l, DriveStep s) => switch (s) {
    DriveStep.config => l.drive_step_config,
    DriveStep.load => l.drive_step_load,
    DriveStep.auth => l.drive_step_auth,
    DriveStep.pick => l.drive_step_pick,
    DriveStep.download => l.drive_step_download,
  };

  String _problem(AppLocalizations l, DriveProblem p, int? count) => driveProblemText(l, p, count: count);

  String _message(AppLocalizations l, DriveStep s, _StepState st) {
    if (s == DriveStep.download && st.state == CheckState.running) return l.drive_downloading(_done, _total);
    if (s == DriveStep.download && (st.state == CheckState.ok || st.state == CheckState.warn)) {
      final r = _result!;
      final bytes = r.files.fold<int>(0, (a, f) => a + f.bytes.length);
      return [
        '${l.drive_ok_download(r.files.length)} · ${formatBytes(bytes)}',
        if (r.skipped > 0) l.drive_skipped(r.skipped),
        if (r.overBudget > 0) l.drive_overBudget(r.overBudget, formatBytes(driveMaxTotalBytes)),
        if (r.failed > 0) '${l.drive_failedSome(r.failed)}${st.problem == null ? '' : ' — ${_problem(l, st.problem!, null)}'}',
      ].join('\n');
    }
    if (st.problem case final p?) return _problem(l, p, st.count);
    return switch (st.state) {
      CheckState.waiting || CheckState.skipped => l.bucket_waiting,
      CheckState.running => l.bucket_running,
      _ => switch (s) {
        DriveStep.config => l.drive_ok_config,
        DriveStep.load => l.drive_ok_load,
        DriveStep.auth => l.drive_ok_auth,
        DriveStep.pick => l.drive_ok_pick(st.count ?? 0),
        DriveStep.download => '',
      },
    };
  }

  List<Widget> _fixes(AppLocalizations l, DriveStep s, _StepState st) {
    final p = st.problem;
    if (st.state != CheckState.fail && !(s == DriveStep.download && p != null)) return const [];
    return [
      if (p == DriveProblem.scriptFailed)
        FilledButton.tonalIcon(
          key: const ValueKey('drive-retry-load'),
          icon: const Icon(LucideIcons.refreshCw, size: 18),
          label: Text(l.drive_fix_retry),
          onPressed: _prepare,
        ),
      if (p == DriveProblem.rateLimited || p == DriveProblem.network)
        FilledButton.tonalIcon(
          key: const ValueKey('drive-pick-again'),
          icon: const Icon(LucideIcons.refreshCw, size: 18),
          label: Text(l.drive_fix_pickAgain),
          onPressed: _busy ? null : () => _pick(),
        ),
      if (p == DriveProblem.consentDenied || p == DriveProblem.noPermission)
        FilledButton.tonalIcon(
          key: const ValueKey('drive-consent'),
          icon: const Icon(LucideIcons.shieldCheck, size: 18),
          label: Text(l.drive_fix_consent),
          onPressed: () => _pick(consent: true),
        ),
      if (p == DriveProblem.apiDisabled || p == DriveProblem.notConfigured) ...[
        if (p == DriveProblem.apiDisabled)
          OutlinedButton.icon(
            key: const ValueKey('drive-enable-api'),
            icon: const Icon(LucideIcons.externalLink, size: 16),
            label: Text(l.drive_fix_enableApi),
            onPressed: () => _open(_config.driveApiUrl),
          ),
        OutlinedButton.icon(
          key: const ValueKey('drive-enable-picker'),
          icon: const Icon(LucideIcons.externalLink, size: 16),
          label: Text(l.drive_fix_enablePicker),
          onPressed: () => _open(_config.pickerApiUrl),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final result = _result;
    final passed = _steps.values.where((s) => s.state == CheckState.ok || s.state == CheckState.warn).length;
    final failed = _steps.values.any((s) => s.state == CheckState.fail);
    final canImport = result != null && result.files.isNotEmpty && !_busy;
    final adminProblem = _steps.values.any((s) => s.problem == DriveProblem.apiDisabled || s.problem == DriveProblem.notConfigured);

    return AppDialog(
      title: Row(
        children: [
          Icon(LucideIcons.hardDriveDownload, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(l.drive_title)),
        ],
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.drive_intro, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  key: const ValueKey('drive-pick'),
                  icon: _busy
                      ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(LucideIcons.hardDriveDownload),
                  label: Text(_steps[DriveStep.pick]!.state == CheckState.waiting ? l.drive_pick : l.drive_pickAgain),
                  onPressed: _ready && !_busy ? () => _pick() : null,
                ),
              ),
              const SizedBox(height: 16),
              Text(l.bucket_progress(passed, DriveStep.values.length), style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                key: const ValueKey('drive-progress'),
                value: passed / DriveStep.values.length,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
                color: failed ? scheme.error : null,
              ),
              const SizedBox(height: 8),
              for (final s in DriveStep.values) _tile(l, theme, s, _steps[s]!),
              if (adminProblem) ...[
                const SizedBox(height: 4),
                Text(
                  l.drive_adminHint,
                  key: const ValueKey('drive-admin-hint'),
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.common_cancel)),
        FilledButton(
          key: const ValueKey('drive-import'),
          onPressed: canImport ? () => Navigator.pop(context, result.files) : null,
          child: Text(canImport ? l.drive_import(result.files.length) : l.bucket_importNone),
        ),
      ],
    );
  }

  Widget _tile(AppLocalizations l, ThemeData theme, DriveStep s, _StepState st) {
    final scheme = theme.colorScheme;
    final (icon, color) = switch (st.state) {
      CheckState.ok => (LucideIcons.circleCheck, context.tones.success),
      CheckState.warn => (LucideIcons.triangleAlert, context.tones.caution),
      CheckState.fail => (LucideIcons.circleAlert, scheme.error),
      CheckState.running => (null, scheme.primary),
      _ => (LucideIcons.circle, scheme.outline),
    };
    final fixes = _fixes(l, s, st);
    final downloading = s == DriveStep.download && st.state == CheckState.running && _total > 0;
    return Padding(
      key: ValueKey('drive-${s.name}-${st.state.name}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox.square(
            dimension: 22,
            child: icon == null
                ? Padding(
                    padding: const EdgeInsets.all(3),
                    child: CircularProgressIndicator(strokeWidth: 2, color: color),
                  )
                : Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_title(l, s), style: theme.textTheme.titleSmall),
                Text(_message(l, s, st), style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                if (downloading) ...[
                  const SizedBox(height: 6),
                  LinearProgressIndicator(value: _done / _total, minHeight: 4, borderRadius: BorderRadius.circular(2)),
                ],
                if (fixes.isNotEmpty) ...[const SizedBox(height: 8), Wrap(spacing: 8, runSpacing: 6, children: fixes)],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 드라이브 문제 → 안내 문구(가져오기·Drive 보관에서 함께 씀)
String driveProblemText(AppLocalizations l, DriveProblem p, {int? count}) => switch (p) {
  DriveProblem.notConfigured => l.drive_p_notConfigured,
  DriveProblem.unsupported => l.drive_p_unsupported,
  DriveProblem.scriptFailed => l.drive_p_scriptFailed,
  DriveProblem.popupBlocked => l.drive_p_popupBlocked,
  DriveProblem.popupClosed => l.drive_p_popupClosed,
  DriveProblem.consentDenied => l.drive_p_consentDenied,
  DriveProblem.cancelled => count != null ? l.drive_p_noUsable(count) : l.drive_p_cancelled,
  DriveProblem.apiDisabled => l.drive_p_apiDisabled,
  DriveProblem.noPermission => l.drive_p_noPermission,
  DriveProblem.notFound => l.drive_p_notFound,
  DriveProblem.network => l.drive_p_network,
  DriveProblem.rateLimited => l.drive_p_rateLimited,
  DriveProblem.quotaExceeded => l.drive_p_quotaExceeded,
};

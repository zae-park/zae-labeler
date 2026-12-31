// lib/src/features/datasource/presentation/bucket_connect_dialog.dart
//
// 클라우드 저장소 연결 마법사 + 연결 점검(doctor).
// 주소 한 줄을 넣으면 바로 점검하고, 막힌 단계마다 "명령 복사 + 터미널 열기" 같은 버튼으로 풀게 합니다.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../cloud/cloud.dart' show formatBytes;
import '../application/bucket_doctor.dart';
import '../domain/bucket_ref.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';

/// 저장소 종류 아이콘. S3·Cloud Storage는 각 회사의 공식 서비스 아이콘(변형 없이 사용, 상표는 각 소유자),
/// NAS·기타는 일반 아이콘.
class BucketKindIcon extends StatelessWidget {
  final BucketKind kind;
  final double size;
  const BucketKindIcon(this.kind, {super.key, this.size = 20});

  static const _assets = {BucketKind.s3: 'assets/brand/amazon_s3.png', BucketKind.gcs: 'assets/brand/google_cloud_storage.png'};

  @override
  Widget build(BuildContext context) {
    final asset = _assets[kind];
    if (asset == null) return Icon(Icons.dns_outlined, size: size);
    final image = Image.asset(asset, width: size, height: size, filterQuality: FilterQuality.medium, excludeFromSemantics: true);
    // S3 아이콘은 정사각형 배경이라 모서리만 살짝 둥글게(원본 비율·색은 그대로)
    return kind == BucketKind.s3 ? ClipRRect(borderRadius: BorderRadius.circular(size * 0.12), child: image) : image;
  }
}

/// 마법사 결과
class BucketConnectResult {
  /// 가져올 파일 주소
  final List<Uri> urls;

  /// 사용자가 "연결된 폴더로 가져오기"를 골랐는지
  final bool linkFolder;

  const BucketConnectResult({this.urls = const [], this.linkFolder = false});
}

/// 연결 마법사를 엽니다.
Future<BucketConnectResult?> showBucketConnectDialog(BuildContext context, {bool canLinkFolder = false}) => showDialog<BucketConnectResult>(
  context: context,
  builder: (_) => BucketConnectDialog(canLinkFolder: canLinkFolder),
);

/// 이미 등록된 URL 데이터를 점검합니다(가져오기 없이).
Future<void> showUrlDoctorDialog(BuildContext context, List<Uri> urls) => showDialog<void>(
  context: context,
  builder: (_) => BucketConnectDialog(checkOnly: urls),
);

const _regions = [
  'us-east-1', 'us-east-2', 'us-west-1', 'us-west-2', 'ap-northeast-2', 'ap-northeast-1', 'ap-northeast-3', 'ap-southeast-1', //
  'ap-southeast-2', 'ap-south-1', 'ca-central-1', 'eu-central-1', 'eu-west-1', 'eu-west-2', 'eu-west-3', 'eu-north-1', 'sa-east-1',
];

class BucketConnectDialog extends ConsumerStatefulWidget {
  final bool canLinkFolder;

  /// 주어지면 입력 없이 이 주소들만 점검합니다.
  final List<Uri>? checkOnly;

  const BucketConnectDialog({super.key, this.canLinkFolder = false, this.checkOnly});

  @override
  ConsumerState<BucketConnectDialog> createState() => _BucketConnectDialogState();
}

class _BucketConnectDialogState extends ConsumerState<BucketConnectDialog> {
  final _input = TextEditingController();
  BucketKind _kind = BucketKind.s3;
  DoctorReport? _report;
  StreamSubscription<DoctorReport>? _sub;
  String? _region;
  DoctorFix? _shownCommand;
  bool _guideOpen = false;
  String? _notice;

  bool get _checkOnly => widget.checkOnly != null;

  @override
  void initState() {
    super.initState();
    if (_checkOnly) WidgetsBinding.instance.addPostFrameCallback((_) => _start(UrlsTarget(widget.checkOnly!)));
  }

  @override
  void dispose() {
    _sub?.cancel();
    _input.dispose();
    super.dispose();
  }

  List<String> get _origins => appOrigins(kIsWeb ? Uri.base.origin : null);

  DoctorTarget? _targetFromInput() {
    final text = _input.text.trim();
    if (text.isEmpty) return null;
    if (looksLikeUrlList(text)) return UrlsTarget(extractUrls(text));
    final ref = parseBucketAddress(text, hint: _kind == BucketKind.compatible ? BucketKind.s3 : _kind);
    if (ref == null) {
      final urls = extractUrls(text);
      // 버킷이 아닌 파일 주소 하나
      return urls.isNotEmpty ? UrlsTarget(urls) : const UrlsTarget([]);
    }
    return BucketTarget(_region != null && ref.kind == BucketKind.s3 ? ref.copyWith(region: _region) : ref);
  }

  void _check() {
    if (_checkOnly) return _start(UrlsTarget(widget.checkOnly!));
    final t = _targetFromInput();
    if (t == null) return;
    if (t case BucketTarget(:final ref)) setState(() => _kind = ref.kind);
    _start(t);
  }

  void _start(DoctorTarget t) {
    _sub?.cancel();
    setState(() {
      _report = null;
      _shownCommand = null;
      _notice = null;
    });
    _sub = ref.read(bucketDoctorProvider).run(t).listen((r) {
      if (mounted) setState(() => _report = r);
    });
  }

  Future<void> _pasteAndCheck() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      setState(() => _notice = context.l10n.bucket_emptyClipboard);
      return;
    }
    _input.text = text;
    _check();
  }

  String _command(DoctorFix fix, BucketRef b) => switch (fix) {
    DoctorFix.cors => corsCommand(b, _origins),
    DoctorFix.makePublic => publicReadCommand(b),
    DoctorFix.signedUrls => signedUrlsCommand(b),
    _ => '',
  };

  Future<void> _runFix(DoctorFix fix, BucketRef b) async {
    final l = context.l10n;
    await Clipboard.setData(ClipboardData(text: _command(fix, b)));
    final shell = cloudShellUrl(b);
    setState(() {
      _shownCommand = fix;
      _notice = shell == null ? l.bucket_copiedNas : l.bucket_copied;
    });
    if (shell != null) await _open(shell);
  }

  Future<void> _open(Uri url) async {
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  static String _date(DateTime t) {
    final d = t.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }

  String _message(AppLocalizations l, DoctorCheck c, DoctorReport r) {
    if (c.problem case final p?) {
      return switch (p) {
        DoctorProblem.badAddress => l.bucket_p_badAddress,
        DoctorProblem.blocked => l.bucket_p_blocked,
        DoctorProblem.unreachable => l.bucket_p_unreachable,
        DoctorProblem.denied => l.bucket_p_denied,
        DoctorProblem.notFound => l.bucket_p_notFound,
        DoctorProblem.wrongRegion => l.bucket_p_wrongRegion,
        DoctorProblem.httpError => l.bucket_p_httpError(c.status ?? 0),
        DoctorProblem.badResponse => l.bucket_p_badResponse,
        DoctorProblem.noFiles => l.bucket_p_noFiles(c.count ?? 0),
        DoctorProblem.unsupported => l.bucket_p_unsupported(c.count ?? 0, c.status ?? 0),
        DoctorProblem.truncated => l.bucket_p_truncated(c.count ?? 0),
        DoctorProblem.expired => l.bucket_p_expired,
        DoctorProblem.expiresSoon => l.bucket_p_expiresSoon(_date(c.at!)),
      };
    }
    return switch (c.state) {
      CheckState.waiting => l.bucket_waiting,
      CheckState.running => l.bucket_running,
      CheckState.skipped => switch (c.step) {
        DoctorStep.list when _isUrls(r) => l.bucket_skip_list,
        DoctorStep.expiry when r.done && !r.failed => l.bucket_skip_expiry,
        _ => l.bucket_waiting,
      },
      _ => switch (c.step) {
        DoctorStep.address => c.count != null ? l.bucket_ok_urls(c.count!) : (r.ref?.display ?? ''),
        DoctorStep.list => l.bucket_ok_list(c.count ?? 0),
        DoctorStep.files => '${l.bucket_ok_files(c.count ?? 0)}${r.totalBytes > 0 ? ' · ${formatBytes(r.totalBytes)}' : ''}',
        DoctorStep.download => l.bucket_ok_download,
        DoctorStep.expiry => l.bucket_ok_expiry(_date(c.at!)),
      },
    };
  }

  bool _isUrls(DoctorReport r) => r.of(DoctorStep.address).count != null;

  String _title(AppLocalizations l, DoctorStep s) => switch (s) {
    DoctorStep.address => l.bucket_step_address,
    DoctorStep.list => l.bucket_step_list,
    DoctorStep.files => l.bucket_step_files,
    DoctorStep.download => l.bucket_step_download,
    DoctorStep.expiry => l.bucket_step_expiry,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final r = _report;
    final running = r != null && !r.done;
    final total = DoctorStep.values.length;

    return AppDialog(
      iconData: Icons.cloud_outlined,
      tone: DialogTone.primary,
      title: Text(_checkOnly ? l.bucket_checkTitle : l.bucket_title),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!_checkOnly) ..._inputSection(l, theme, running),
              if (r != null) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: Text(l.bucket_progress(r.passed, total), style: theme.textTheme.titleSmall)),
                    if (r.done)
                      TextButton.icon(
                        key: const ValueKey('bucket-recheck'),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(l.bucket_recheck),
                        onPressed: _check,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  key: const ValueKey('bucket-progress'),
                  value: r.passed / total,
                  color: r.failed ? theme.colorScheme.error : null,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
                const SizedBox(height: 8),
                for (final c in r.checks) _checkTile(l, theme, c, r),
              ],
              if (_notice != null) ...[
                const SizedBox(height: 8),
                Text(
                  _notice!,
                  key: const ValueKey('bucket-notice'),
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(_checkOnly ? l.common_close : l.common_cancel)),
        if (!_checkOnly)
          FilledButton(
            key: const ValueKey('bucket-import'),
            onPressed: r != null && r.ready ? () => Navigator.pop(context, BucketConnectResult(urls: r.urls)) : null,
            child: Text(r != null && r.ready ? l.bucket_import(r.urls.length) : l.bucket_importNone),
          ),
      ],
    );
  }

  List<Widget> _inputSection(AppLocalizations l, ThemeData theme, bool running) {
    final scheme = theme.colorScheme;
    return [
      LayoutBuilder(
        builder: (context, box) {
          // 좁은 화면: 아이콘 위, 이름 아래 한 줄
          final compact = box.maxWidth < 420;
          ButtonSegment<BucketKind> seg(BucketKind k, String name) => compact
              ? ButtonSegment(
                  value: k,
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        BucketKindIcon(k),
                        const SizedBox(height: 4),
                        Text(name, maxLines: 1, softWrap: false, overflow: TextOverflow.fade, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                )
              : ButtonSegment(value: k, label: Text(name), icon: BucketKindIcon(k));
          return SegmentedButton<BucketKind>(
            key: const ValueKey('bucket-kind'),
            showSelectedIcon: false,
            style: compact ? const ButtonStyle(padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 4))) : null,
            segments: [seg(BucketKind.s3, l.bucket_kindS3), seg(BucketKind.gcs, l.bucket_kindGcs), seg(BucketKind.compatible, l.bucket_kindNas)],
            selected: {_kind},
            onSelectionChanged: (s) => setState(() => _kind = s.first),
          );
        },
      ),
      const SizedBox(height: 12),
      TextField(
        key: const ValueKey('bucket-input'),
        controller: _input,
        minLines: 1,
        maxLines: 6,
        onSubmitted: (_) => _check(),
        decoration: InputDecoration(
          labelText: l.bucket_inputLabel,
          hintText: switch (_kind) {
            BucketKind.s3 => 's3://my-bucket/images/',
            BucketKind.gcs => 'gs://my-bucket/images/',
            BucketKind.compatible => 'https://nas.example.com:9000/photos/',
          },
          helperText: l.bucket_inputHint,
          helperMaxLines: 3,
        ),
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: const ValueKey('bucket-guide'),
          icon: Icon(_guideOpen ? Icons.expand_less_rounded : Icons.help_outline_rounded, size: 18),
          label: Text(l.bucket_guideToggle),
          onPressed: () => setState(() => _guideOpen = !_guideOpen),
        ),
      ),
      if (_guideOpen) _guide(l, theme),
      if (_kind == BucketKind.compatible) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.bucket_nasHint, style: theme.textTheme.bodySmall),
              if (widget.canLinkFolder) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const ValueKey('bucket-link-folder'),
                  icon: const Icon(Icons.folder_shared_outlined),
                  label: Text(l.bucket_fix_folder),
                  onPressed: () => Navigator.pop(context, const BucketConnectResult(linkFolder: true)),
                ),
              ],
            ],
          ),
        ),
      ],
      if (_kind == BucketKind.s3) ...[
        const SizedBox(height: 8),
        Row(
          children: [
            Flexible(child: _regionPicker(l)),
            Tooltip(
              key: const ValueKey('bucket-region-tip'),
              message: l.bucket_regionTip,
              triggerMode: TooltipTriggerMode.tap,
              showDuration: const Duration(seconds: 6),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(Icons.info_outline_rounded, size: 18, color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ],
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.tonalIcon(
            key: const ValueKey('bucket-paste'),
            icon: const Icon(Icons.content_paste_rounded),
            label: Text(l.bucket_paste),
            onPressed: running ? null : _pasteAndCheck,
          ),
          FilledButton.icon(
            key: const ValueKey('bucket-check'),
            icon: running
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.health_and_safety_outlined),
            label: Text(l.bucket_check),
            onPressed: running ? null : _check,
          ),
        ],
      ),
    ];
  }

  /// 콘솔의 어디에서 주소를 복사하는지 단계별 안내
  Widget _guide(AppLocalizations l, ThemeData theme) {
    final scheme = theme.colorScheme;
    final steps = switch (_kind) {
      BucketKind.s3 => [l.bucket_guideS3_1, l.bucket_guideS3_2, l.bucket_guideS3_3, l.bucket_guideS3_4],
      BucketKind.gcs => [l.bucket_guideGcs_1, l.bucket_guideGcs_2, l.bucket_guideGcs_3],
      BucketKind.compatible => [l.bucket_guideNas_1, l.bucket_guideNas_2, l.bucket_guideNas_3],
    };
    final console = consoleHomeUrl(_kind);
    return Container(
      key: const ValueKey('bucket-guide-panel'),
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: scheme.primaryContainer.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, step) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 10,
                    backgroundColor: scheme.primary,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(fontSize: 11, color: scheme.onPrimary, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(step, style: theme.textTheme.bodySmall)),
                ],
              ),
            ),
          if (console != null)
            OutlinedButton.icon(
              key: const ValueKey('bucket-open-console'),
              icon: BucketKindIcon(_kind, size: 16),
              label: Text(_kind == BucketKind.s3 ? l.bucket_guideConsoleS3 : l.bucket_guideConsoleGcs),
              onPressed: () => _open(console),
            ),
        ],
      ),
    );
  }

  Widget _regionPicker(AppLocalizations l) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 220),
    child: DropdownButton<String?>(
      key: const ValueKey('bucket-region'),
      isExpanded: true,
      value: _region,
      hint: Text(l.bucket_regionAuto),
      items: [
        DropdownMenuItem(value: null, child: Text(l.bucket_regionAuto)),
        for (final r in _regions) DropdownMenuItem(value: r, child: Text(r)),
      ],
      onChanged: (v) => setState(() => _region = v),
    ),
  );

  Widget _checkTile(AppLocalizations l, ThemeData theme, DoctorCheck c, DoctorReport r) {
    final scheme = theme.colorScheme;
    final (icon, color) = switch (c.state) {
      CheckState.ok => (Icons.check_circle_rounded, context.tones.success),
      CheckState.warn => (Icons.warning_amber_rounded, context.tones.caution),
      CheckState.fail => (Icons.error_rounded, scheme.error),
      CheckState.running => (null, scheme.primary),
      CheckState.skipped => (Icons.remove_circle_outline_rounded, scheme.outline),
      _ => (Icons.radio_button_unchecked_rounded, scheme.outline),
    };
    final ref = r.ref;
    return Padding(
      key: ValueKey('doctor-${c.step.name}-${c.state.name}'),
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
                Text(_title(l, c.step), style: theme.textTheme.titleSmall),
                Text(_message(l, c, r), style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                if (c.fixes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  for (final f in c.fixes) _fix(l, theme, f, ref),
                  if (ref != null && consolePermissionsUrl(ref) != null && c.fixes.any((f) => f != DoctorFix.folderLink && f != DoctorFix.region))
                    TextButton.icon(
                      key: const ValueKey('fix-console'),
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: Text(l.bucket_fix_console),
                      onPressed: () => _open(consolePermissionsUrl(ref)!),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fix(AppLocalizations l, ThemeData theme, DoctorFix f, BucketRef? ref) {
    final small = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    switch (f) {
      case DoctorFix.region:
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _regionPicker(l),
              FilledButton.tonal(key: const ValueKey('fix-region-check'), onPressed: _region == null ? null : _check, child: Text(l.bucket_recheck)),
            ],
          ),
        );
      case DoctorFix.folderLink:
        if (!widget.canLinkFolder || _checkOnly) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: OutlinedButton.icon(
            key: const ValueKey('fix-folder'),
            icon: const Icon(Icons.folder_shared_outlined),
            label: Text(l.bucket_fix_folder),
            onPressed: () => Navigator.pop(context, const BucketConnectResult(linkFolder: true)),
          ),
        );
      case DoctorFix.cors || DoctorFix.makePublic || DoctorFix.signedUrls:
        if (ref == null) return const SizedBox.shrink();
        final shell = cloudShellUrl(ref) != null;
        final name = switch (f) {
          DoctorFix.cors => l.bucket_fixName_cors,
          DoctorFix.makePublic => l.bucket_fixName_public,
          _ => l.bucket_fixName_signed,
        };
        final label = shell ? l.bucket_fix_copyShell(name) : l.bucket_fix_copy(name);
        final hint = switch (f) {
          DoctorFix.cors => l.bucket_fix_corsHint,
          DoctorFix.makePublic => l.bucket_fix_publicWarn,
          _ => ref.kind == BucketKind.gcs ? '${l.bucket_fix_signedHint} ${l.bucket_fix_gcsSignedHint}' : l.bucket_fix_signedHint,
        };
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.tonalIcon(
                    key: ValueKey('fix-${f.name}'),
                    icon: Icon(shell ? Icons.terminal_rounded : Icons.copy_rounded, size: 18),
                    label: Text(label),
                    onPressed: () => _runFix(f, ref),
                  ),
                  TextButton(
                    key: ValueKey('fix-${f.name}-show'),
                    onPressed: () => setState(() => _shownCommand = _shownCommand == f ? null : f),
                    child: Text(l.bucket_fix_showCommand),
                  ),
                  if (f == DoctorFix.signedUrls && !_checkOnly)
                    TextButton.icon(
                      key: const ValueKey('fix-signed-paste'),
                      icon: const Icon(Icons.content_paste_rounded, size: 16),
                      label: Text(l.bucket_paste),
                      onPressed: _pasteAndCheck,
                    ),
                ],
              ),
              Text(hint, style: small),
              if (_shownCommand == f)
                Container(
                  key: ValueKey('fix-${f.name}-command'),
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(AppTheme.radiusXs)),
                  child: SelectableText(_command(f, ref), style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                ),
            ],
          ),
        );
    }
  }
}

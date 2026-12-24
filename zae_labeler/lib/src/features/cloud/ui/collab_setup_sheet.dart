// lib/src/features/cloud/ui/collab_setup_sheet.dart
//
// 공동 작업 시작 준비(받은 프로젝트를 이 기기에서 작업할 수 있게): 진행 단계를 차례로 보여 줍니다.
// ① 프로젝트 받음 ② 라벨 받음 ③ 데이터 연결(받기·올리기·같은 파일/폴더 연결) ④ 이전 작업 가져오기(선택)
// 소유자도 같은 화면에서 데이터를 올리고 상태를 봅니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../infra/infra_providers.dart';

import '../../../core/models/project/project_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/ui/account_actions.dart';
import '../../project/providers/project_providers.dart';
import '../../review/providers/review_providers.dart';
import '../app_features.dart';
import '../collab/collab_data.dart';
import '../collab/collab_providers.dart';
import '../collab/shared_project.dart';
import '../collab/shared_remote.dart';

Future<void> showCollabSetupSheet(BuildContext context, String projectId) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  constraints: const BoxConstraints(maxWidth: 600),
  builder: (_) => CollabSetupSheet(projectId: projectId),
);

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB'];
  var v = bytes / 1024;
  var i = 0;
  while (v >= 1024 && i < units.length - 1) {
    v /= 1024;
    i++;
  }
  return '${v.toStringAsFixed(v >= 100 ? 0 : 1)} ${units[i]}';
}

class CollabSetupSheet extends ConsumerStatefulWidget {
  final String projectId;
  const CollabSetupSheet({super.key, required this.projectId});

  @override
  ConsumerState<CollabSetupSheet> createState() => _CollabSetupSheetState();
}

class _CollabSetupSheetState extends ConsumerState<CollabSetupSheet> {
  DataAvailability? _data;
  int? _labels;
  (int, int)? _scan;

  /// 진행 중인 작업(올리기·받기·연결)과 진행도
  String? _task;
  (int, int)? _taskProgress;

  String? _importSource;
  int? _imported;

  CollabDataController get _ctl => ref.read(collabDataProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    // 프로젝트 목록을 아직 읽는 중이면, 읽힌 뒤 확인합니다.
    ref.listenManual(projectByIdProvider(widget.projectId), (prev, next) {
      if (prev == null && next != null) _refresh();
    });
  }

  Project? get _project => ref.read(projectByIdProvider(widget.projectId));

  Future<void> _refresh() async {
    final p = _project;
    if (p == null || !mounted) return;
    final labels = (await ref.read(storageHelperProvider).loadAllLabelModels(p.id)).length;
    if (!mounted) return;
    setState(() {
      _labels = labels;
      _scan = (0, p.dataInfos.length);
    });
    final data = await _ctl.scan(p, onProgress: (d, t) => mounted ? setState(() => _scan = (d, t)) : null);
    if (mounted) setState(() => _data = data);
  }

  Future<void> _run(String task, Future<String?> Function() job) async {
    setState(() {
      _task = task;
      _taskProgress = null;
    });
    try {
      final msg = await job();
      if (mounted && msg != null) GlobalAlertManager.show(context, msg, type: AlertType.success, duration: const Duration(seconds: 3));
    } catch (e) {
      if (mounted) {
        final l = context.l10n;
        GlobalAlertManager.show(context, e is SharedAccessLost ? l.collab_failed('$e') : '${l.collabSetup_storageFailed}\n$e', type: AlertType.error);
      }
    } finally {
      if (mounted) setState(() => _task = null);
    }
    await _refresh();
  }

  void _progress(int d, int t) {
    if (mounted) setState(() => _taskProgress = (d, t));
  }

  Future<void> _download(Project p, DataAvailability a) => _run('download', () async {
    final n = await _ctl.downloadAll(p, a.idsOf(DataSource.cloud), onProgress: _progress);
    if (!mounted) return null;
    return context.l10n.collabSetup_downloaded(n);
  });

  Future<void> _upload(Project p, DataAvailability a) => _run('upload', () async {
    final r = await _ctl.uploadAll(p, a, onProgress: _progress);
    if (!mounted) return null;
    final l = context.l10n;
    final skipped = r.tooLarge + r.overQuota + r.failed;
    return skipped == 0
        ? l.collabSetup_uploaded(r.uploaded)
        : '${l.collabSetup_uploaded(r.uploaded)}\n${l.collabSetup_uploadSkipped(r.tooLarge, r.overQuota, r.failed)}';
  });

  Future<void> _linkFiles(Project p, DataAvailability a) => _run('link', () async {
    final n = await _ctl.linkPickedFiles(p, [...a.idsOf(DataSource.missing), ...a.idsOf(DataSource.cloud), ...a.idsOf(DataSource.folder)]);
    if (!mounted) return null;
    return context.l10n.collabSetup_linked(n);
  });

  Future<void> _linkFolder(Project p, DataAvailability a) => _run('folder', () async {
    final n = await _ctl.relinkFolders(p, a.idsOf(DataSource.folder));
    if (!mounted) return null;
    return n == 0 ? null : context.l10n.data_relinked(n);
  });

  Future<void> _import(Project target, Project source) => _run('import', () async {
    final n = await _ctl.importLabels(target: target, source: source);
    if (mounted) setState(() => _imported = n);
    if (!mounted) return null;
    return context.l10n.collabSetup_imported(n);
  });

  Future<void> _finish() async {
    await ref.read(collabSetupProvider.notifier).done(widget.projectId);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final project = ref.watch(projectByIdProvider(widget.projectId));
    final meta = ref.watch(sharedMetaProvider(widget.projectId));
    final uid = ref.watch(currentUidProvider);
    final signedIn = ref.watch(authProvider.select((a) => a.isSignedIn));

    Widget wrap(List<Widget> children) => SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      ),
    );

    if (!signedIn) {
      return wrap([
        Text(l.collabSetup_title, style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        Text(l.collab_needSignIn, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        FilledButton.icon(icon: const Icon(Icons.login_rounded), label: Text(l.collab_signIn), onPressed: () => showSignInDialog(context, ref)),
      ]);
    }
    if (project == null || meta == null) {
      return wrap([
        const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      ]);
    }

    final role = meta.roleOf(uid);
    final canEdit = role?.canEdit ?? false;
    final data = _data;
    final busy = _task != null;

    // 전체 진행도: 프로젝트·라벨은 받으면 끝, 데이터는 준비된 비율
    final dataRatio = data == null || data.total == 0 ? (data == null ? 0.0 : 1.0) : data.ready / data.total;
    final overall = (1 + (_labels == null ? 0 : 1) + dataRatio) / 3;

    final candidates = _ctl.importCandidates(project, ref.watch(projectListProvider).value ?? const []);
    final source = candidates.where((p) => p.id == _importSource).firstOrNull ?? candidates.firstOrNull;

    return wrap([
      Text(l.collabSetup_title, style: theme.textTheme.titleLarge),
      const SizedBox(height: 2),
      Text(project.name, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      const SizedBox(height: 12),
      Text(role == SharedRole.owner ? l.collabSetup_ownerIntro : l.collabSetup_intro, style: theme.textTheme.bodyMedium),
      const SizedBox(height: 12),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(key: const Key('collab-setup-progress'), value: overall, minHeight: 6),
      ),
      const SizedBox(height: 16),
      _Step(index: 1, done: true, title: l.collabSetup_stepProject),
      _Step(index: 2, done: _labels != null, title: _labels == null ? l.collabSetup_stepLabels(0) : l.collabSetup_stepLabels(_labels!), busy: _labels == null),
      _Step(
        index: 3,
        done: data?.complete ?? false,
        busy: data == null,
        title: l.collabSetup_stepData,
        subtitle: data == null
            ? '${l.collabSetup_scanning} ${_scan == null ? '' : l.collabSetup_progress(_scan!.$1, _scan!.$2)}'
            : l.collabSetup_dataReady(data.ready, data.total),
        child: data == null ? null : _dataBody(l, theme, project, meta, data, canEdit, busy),
      ),
      _Step(
        index: 4,
        done: _imported != null,
        optional: true,
        last: true,
        title: l.collabSetup_stepImport,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.collabSetup_importHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 8),
            if (!canEdit)
              Text(l.collabSetup_viewerImport, style: theme.textTheme.bodySmall)
            else if (candidates.isEmpty)
              Text(l.collabSetup_noCandidates, style: theme.textTheme.bodySmall)
            else
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: const Key('collab-import-source'),
                      initialValue: source?.id,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: l.collabSetup_importFrom, isDense: true),
                      items: [
                        for (final p in candidates)
                          DropdownMenuItem(
                            value: p.id,
                            child: Text(p.name, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: busy ? null : (v) => setState(() => _importSource = v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    key: const Key('collab-import'),
                    onPressed: busy || source == null ? null : () => _import(project, source),
                    child: Text(l.collabSetup_import),
                  ),
                ],
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(onPressed: busy ? null : () => Navigator.pop(context), child: Text(l.collabSetup_later)),
          const SizedBox(width: 8),
          FilledButton(key: const Key('collab-setup-done'), onPressed: busy ? null : _finish, child: Text(l.collabSetup_done)),
        ],
      ),
    ]);
  }

  Widget _dataBody(AppLocalizations l, ThemeData theme, Project project, SharedProjectMeta meta, DataAvailability a, bool canEdit, bool busy) {
    // 데이터 파일 공유(Storage)가 꺼져 있으면 올리기·받기 대신 요청 안내를 보여 줍니다.
    final enabled = ref.watch(collabDataEnabledProvider);
    final cloud = enabled ? a.count(DataSource.cloud) : 0;
    final folder = a.count(DataSource.folder);
    final missing = a.count(DataSource.missing) + (enabled ? 0 : a.count(DataSource.cloud));
    final uploadable = canEdit && enabled ? a.uploadable.length : 0;
    final wantsSharing = !enabled && (missing + folder > 0 || (canEdit && a.uploadable.isNotEmpty));
    final folders = ref.read(folderAccessProvider);

    Widget chip(String text, IconData icon, Color? color) => Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(text),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    final ok = theme.colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: a.total == 0 ? 1 : a.ready / a.total, minHeight: 4),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            if (a.count(DataSource.local) > 0) chip(l.collabSetup_srcLocal(a.count(DataSource.local)), Icons.check_circle_outline, ok),
            if (a.count(DataSource.url) > 0) chip(l.collabSetup_srcUrl(a.count(DataSource.url)), Icons.link_rounded, ok),
            if (cloud > 0) chip(l.collabSetup_srcCloud(cloud), Icons.cloud_download_outlined, theme.colorScheme.tertiary),
            if (folder > 0) chip(l.collabSetup_srcFolder(folder), Icons.folder_off_outlined, theme.colorScheme.error),
            if (missing > 0) chip(l.collabSetup_srcMissing(missing), Icons.help_outline_rounded, theme.colorScheme.error),
          ],
        ),
        if (_task != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: 8),
              Expanded(
                child: LinearProgressIndicator(
                  key: const Key('collab-task-progress'),
                  value: _taskProgress == null || _taskProgress!.$2 == 0 ? null : _taskProgress!.$1 / _taskProgress!.$2,
                ),
              ),
              if (_taskProgress != null) ...[const SizedBox(width: 8), Text(l.collabSetup_progress(_taskProgress!.$1, _taskProgress!.$2))],
            ],
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            if (cloud > 0)
              FilledButton.icon(
                key: const Key('collab-download'),
                icon: const Icon(Icons.download_rounded),
                label: Text(l.collabSetup_downloadAll),
                onPressed: busy ? null : () => _download(project, a),
              ),
            if (uploadable > 0)
              FilledButton.tonalIcon(
                key: const Key('collab-upload'),
                icon: const Icon(Icons.upload_rounded),
                label: Text(l.collabSetup_upload),
                onPressed: busy ? null : () => _upload(project, a),
              ),
            if (folder > 0 && folders.supported)
              OutlinedButton.icon(
                key: const Key('collab-link-folder'),
                icon: const Icon(Icons.folder_open_outlined),
                label: Text(l.collabSetup_linkFolder),
                onPressed: busy ? null : () => _linkFolder(project, a),
              ),
            if (missing + folder + cloud > 0)
              OutlinedButton.icon(
                key: const Key('collab-link-files'),
                icon: const Icon(Icons.attach_file_rounded),
                label: Text(l.collabSetup_linkFiles),
                onPressed: busy ? null : () => _linkFiles(project, a),
              ),
          ],
        ),
        if (uploadable > 0) _hint(theme, l.collabSetup_uploadHint(uploadable)),
        if (missing > 0 && enabled) _hint(theme, l.collabSetup_missingHint),
        if (wantsSharing) ...[const SizedBox(height: 10), _RequestCard(projectName: project.name)],
        if (meta.dataFiles.isNotEmpty || uploadable > 0)
          _hint(theme, l.collabSetup_usage(formatBytes(meta.dataBytes), formatBytes(SharedProjectsRemote.maxProjectBytes))),
      ],
    );
  }

  Widget _hint(ThemeData theme, String text) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
  );
}

/// 데이터 파일 공유가 아직 꺼져 있을 때: 다른 방법 안내 + 기능 요청.
class _RequestCard extends ConsumerStatefulWidget {
  final String projectName;
  const _RequestCard({required this.projectName});

  @override
  ConsumerState<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends ConsumerState<_RequestCard> {
  static const feature = 'collab_data';
  bool _busy = false;

  Future<void> _request() async {
    final auth = ref.read(authProvider);
    final uid = auth.user?.uid;
    if (uid == null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(featureRequestServiceProvider)
          .request(FeatureRequest(feature: feature, uid: uid, name: auth.userName, email: auth.userEmail, projectName: widget.projectName));
      ref.invalidate(hasRequestedProvider(feature));
      if (mounted) GlobalAlertManager.show(context, context.l10n.featureRequest_sent, type: AlertType.success, duration: const Duration(seconds: 3));
    } catch (e) {
      if (mounted) GlobalAlertManager.show(context, context.l10n.collab_failed('$e'), type: AlertType.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final requested = ref.watch(hasRequestedProvider(feature)).value ?? false;
    return Container(
      key: const Key('collab-data-soon'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_off_outlined, size: 18, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(child: Text(l.collabSetup_dataSoon, style: theme.textTheme.titleSmall)),
            ],
          ),
          const SizedBox(height: 4),
          Text(l.collabSetup_dataSoonHint, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: requested
                ? Row(
                    key: const Key('collab-requested'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_outline, size: 18, color: theme.colorScheme.primary),
                      const SizedBox(width: 6),
                      Text(l.featureRequest_already, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary)),
                    ],
                  )
                : FilledButton.tonalIcon(
                    key: const Key('collab-request'),
                    icon: const Icon(Icons.campaign_outlined),
                    label: Text(l.featureRequest_button),
                    onPressed: _busy ? null : _request,
                  ),
          ),
          if (!requested) ...[
            const SizedBox(height: 4),
            Text(l.featureRequest_privacy, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }
}

/// 진행 단계 한 줄(왼쪽 번호·체크, 오른쪽 내용). 단계 사이를 세로선으로 잇습니다.
class _Step extends StatelessWidget {
  final int index;
  final bool done;
  final bool busy;
  final bool optional;
  final bool last;
  final String title;
  final String? subtitle;
  final Widget? child;

  const _Step({
    required this.index,
    required this.done,
    required this.title,
    this.busy = false,
    this.optional = false,
    this.last = false,
    this.subtitle,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final Widget marker = busy
        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
        : done
        ? Icon(Icons.check_rounded, size: 18, color: cs.onPrimary)
        : Text('$index', style: theme.textTheme.labelMedium?.copyWith(color: optional ? cs.onSurfaceVariant : cs.onSecondaryContainer));
    return IntrinsicHeight(
      child: Row(
        key: ValueKey('collab-step-$index'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done && !busy ? cs.primary : (optional ? cs.surfaceContainerHighest : cs.secondaryContainer),
                ),
                child: marker,
              ),
              if (!last)
                Expanded(
                  child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 4), color: cs.outlineVariant),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 4, bottom: last ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  if (subtitle != null) Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  if (child != null) ...[const SizedBox(height: 8), child!],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// lib/src/features/project/presentation/configuration/data_section.dart
//
// 프로젝트 설정 3단계: 데이터 추가(파일·폴더·URL·버킷·드라이브), 받는 형식, 맞지 않는 데이터 안내.
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../../core/models/data/data_info.dart';
import '../../../../core/models/data/file_type.dart';
import '../../../../core/models/label/data_compatibility.dart';
import '../../../../core/models/label/label_model.dart';
import '../../../../core/models/label/label_taxonomy.dart';
import '../../../../infra/infra_providers.dart';
import '../../../../infra/drop/file_drop.dart' show DroppedFile, DroppedItems;
import '../../../../infra/folder/folder_access.dart';
import '../../../cloud/cloud.dart' show FeedbackRequestLink, FeedbackTopic;
import '../../../datasource/datasource.dart';
import '../../../label/label.dart' show LabelThumbnail, isTouchPlatform;
import '../widgets/mode_icon.dart';
import '../../application/project_editor_provider.dart';
import '../../domain/class_suggest.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class ConfigDataSection extends ConsumerWidget {
  final ProjectEditorState state;
  final ProjectEditorNotifier editor;

  const ConfigDataSection({super.key, required this.state, required this.editor});

  Future<void> _linkFolder(BuildContext context) async {
    final added = await editor.linkFolder();
    if (added > 0 && context.mounted) GlobalAlertManager.show(context, context.l10n.data_added(added), type: AlertType.success);
  }

  Future<void> _addUrls(BuildContext context) async {
    final l = context.l10n;
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (c) => AppDialog(
        iconData: LucideIcons.link,
        tone: DialogTone.primary,
        title: Text(l.data_urlsTitle),
        content: SizedBox(
          width: 520,
          child: TextField(
            key: const ValueKey('urls-input'),
            controller: controller,
            autofocus: true,
            minLines: 6,
            maxLines: 12,
            decoration: InputDecoration(hintText: 'https://example.com/images/0001.png', helperText: l.data_urlsHint, helperMaxLines: 3),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(l.common_cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, controller.text), child: Text(l.common_add)),
        ],
      ),
    );
    if (text == null || text.trim().isEmpty) return;
    final added = await editor.addUrls(text);
    if (context.mounted) GlobalAlertManager.show(context, l.data_added(added), type: added > 0 ? AlertType.success : AlertType.info);
  }

  Future<void> _connectBucket(BuildContext context, {required bool canLinkFolder}) async {
    final result = await showBucketConnectDialog(context, canLinkFolder: canLinkFolder);
    if (result == null || !context.mounted) return;
    if (result.linkFolder) return _linkFolder(context);
    if (result.urls.isEmpty) return;
    final added = await editor.addUrls(result.urls.join('\n'));
    if (context.mounted) GlobalAlertManager.show(context, context.l10n.data_added(added), type: added > 0 ? AlertType.success : AlertType.info);
  }

  Future<void> _importDrive(BuildContext context) async {
    final files = await showDriveImportDialog(context);
    if (files == null || files.isEmpty || !context.mounted) return;
    final added = await editor.addDropped(
      DroppedItems(
        files: [for (final f in files) DroppedFile(name: f.name, bytes: f.bytes, mimeType: f.mimeType)],
      ),
    );
    if (context.mounted) GlobalAlertManager.show(context, context.l10n.data_added(added), type: added > 0 ? AlertType.success : AlertType.info);
  }

  static bool _isUrl(DataInfo d) {
    final p = d.filePath ?? '';
    return p.startsWith('http://') || p.startsWith('https://');
  }

  /// 폴더 연결·URL이 아닌 데이터(파일을 골라 넣은 것)
  static bool _relinkable(DataInfo d) {
    final p = d.filePath ?? '';
    return parseFolderPath(p) == null && !p.startsWith('http://') && !p.startsWith('https://');
  }

  Future<void> _relink(BuildContext context) async {
    final n = await editor.relinkFiles();
    if (context.mounted) GlobalAlertManager.show(context, context.l10n.data_relinked(n), type: n > 0 ? AlertType.success : AlertType.info);
  }

  static IconData _sourceIcon(DataInfo d) {
    if (parseFolderPath(d.filePath) != null) return LucideIcons.folder;
    final p = d.filePath ?? '';
    if (p.startsWith('http://') || p.startsWith('https://')) return LucideIcons.link;
    return LucideIcons.save;
  }

  static FileType typeOf(DataInfo d) => dataFileTypeOf(d);
  static IconData iconOf(FileType t) => fileTypeIcon(t);
  static String nameOf(AppLocalizations l, FileType t) => fileTypeName(l, t);

  Future<void> _confirmClear(BuildContext context) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AppDialog(
        content: Text(l.configPage_clearDataConfirm(state.project.dataInfos.length)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.common_cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.configPage_clearData),
          ),
        ],
      ),
    );
    if (ok == true) await editor.clearDataInfos();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final infos = state.project.dataInfos;
    final folders = ref.watch(folderAccessProvider);
    final counts = <FileType, int>{};
    for (final d in infos) {
      counts.update(typeOf(d), (n) => n + 1, ifAbsent: () => 1);
    }

    final touch = isTouchPlatform(context);
    final pickFolder = kIsWeb && folders.supported;
    final busyIcon = state.isBusy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : null;
    final found = infos.isEmpty ? null : suggestClasses(infos);

    // 고르기: 폴더(복사 없이 연결)가 되면 폴더를 앞에, 파일(이 브라우저에 보관)은 그다음.
    final filesButton = Tooltip(
      message: kIsWeb ? l.data_filesHint : '',
      child: (pickFolder ? FilledButton.tonalIcon : FilledButton.icon)(
        key: const ValueKey('pick-files'),
        icon: (pickFolder ? null : busyIcon) ?? const Icon(LucideIcons.folderOpen),
        label: Text(kIsWeb ? l.data_pickFiles : l.configPage_selectDirectory),
        onPressed: state.isBusy ? null : editor.pickAndAddDataInfos,
      ),
    );
    final pickers = <Widget>[
      if (pickFolder)
        Tooltip(
          message: l.data_linkFolderHint,
          child: FilledButton.icon(
            key: const ValueKey('link-folder'),
            icon: busyIcon ?? const Icon(LucideIcons.folderInput),
            label: Text(l.data_pickFolder),
            onPressed: state.isBusy ? null : () => _linkFolder(context),
          ),
        ),
      filesButton,
      if (kIsWeb)
        MenuAnchor(
          menuChildren: [
            MenuItemButton(
              key: const ValueKey('add-urls'),
              leadingIcon: const Icon(LucideIcons.link),
              onPressed: state.isBusy ? null : () => _addUrls(context),
              child: Text(l.data_addUrls),
            ),
            MenuItemButton(
              key: const ValueKey('add-bucket'),
              leadingIcon: const Icon(LucideIcons.cloudDownload),
              onPressed: state.isBusy ? null : () => _connectBucket(context, canLinkFolder: folders.supported),
              child: Text(l.data_addBucket),
            ),
            // 운영자가 OAuth 클라이언트 ID를 넣기 전에는 숨깁니다.
            if (ref.watch(driveConfigProvider).ready)
              MenuItemButton(
                key: const ValueKey('add-drive'),
                leadingIcon: const Icon(LucideIcons.hardDriveUpload),
                onPressed: state.isBusy ? null : () => _importDrive(context),
                child: Text(l.data_addDrive),
              ),
          ],
          builder: (context, menu, _) => OutlinedButton.icon(
            key: const ValueKey('data-more-sources'),
            icon: const Icon(LucideIcons.cloud),
            label: Text(l.data_moreSources),
            onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          ),
        ),
    ];

    // 관리: 데이터가 있을 때만
    final manage = <Widget>[
      if (kIsWeb && infos.any(_isUrl))
        TextButton.icon(
          key: const ValueKey('url-doctor'),
          icon: const Icon(LucideIcons.shieldPlus),
          label: Text(l.data_checkUrls),
          onPressed: () => showUrlDoctorDialog(context, [
            for (final d in infos)
              if (_isUrl(d)) Uri.parse(d.filePath!),
          ]),
        ),
      if (state.isEditing && infos.any(_relinkable))
        Tooltip(
          message: l.data_relinkHint,
          child: TextButton.icon(
            key: const ValueKey('relink-files'),
            icon: const Icon(LucideIcons.link),
            label: Text(l.data_relink),
            onPressed: state.isBusy ? null : () => _relink(context),
          ),
        ),
      if (infos.isNotEmpty)
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
          icon: const Icon(LucideIcons.trash),
          label: Text(l.configPage_clearData),
          onPressed: () => _confirmClear(context),
        ),
    ];

    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 넣는 곳 하나: 끌어다 놓기(웹) + 고르기 + 다른 곳에서
        Container(
          key: const ValueKey('data-drop-zone'),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: infos.isEmpty ? 24 : 14),
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withValues(alpha: infos.isEmpty ? 0.22 : 0.12),
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: scheme.primary.withValues(alpha: 0.35), width: 1.5),
          ),
          child: Column(
            children: [
              if (infos.isEmpty) ...[
                Icon(LucideIcons.fileUp, size: 36, color: scheme.primary),
                const SizedBox(height: 10),
                Text(
                  kIsWeb && !touch ? l.data_dropTitle : l.data_addTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (kIsWeb) ...[
                  const SizedBox(height: 6),
                  Text(
                    pickFolder ? l.data_sourceBodyFolder : l.data_sourceBodyFiles,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
                const SizedBox(height: 16),
              ],
              Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: pickers),
              if (infos.isNotEmpty && kIsWeb && !touch) ...[
                const SizedBox(height: 8),
                Text(
                  l.data_dropMore,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        AcceptedFormats(mode: state.project.mode),
        if (state.skippedByFormat > 0)
          _Notice(
            key: const ValueKey('skipped-notice'),
            icon: LucideIcons.funnelX,
            text: l.data_skippedByFormat(state.skippedByFormat, kindLabel(l, state.project.mode.taxonomy.kind)),
            action: FeedbackRequestLink(
              topic: FeedbackTopic.dataFormat,
              label: l.feedback_wantFormat,
              initialText: l.feedback_dataFormatText(kindLabel(l, state.project.mode.taxonomy.kind)),
            ),
          ),
        IncompatibleDataNotice(state: state, editor: editor),
        if (found != null) _ClassHint(state: state, editor: editor, found: found),
        const SizedBox(height: 12),
        if (infos.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Chip(label: Text(l.projectTile_dataCount(infos.length))),
              for (final e in counts.entries) Chip(avatar: Icon(iconOf(e.key), size: 18), label: Text('${nameOf(l, e.key)} ${e.value}')),
              ...manage,
            ],
          ),
          const SizedBox(height: 8),
          // 편집할 때는 파일 목록을 접어 둡니다(클래스가 한참 아래로 밀리지 않게). 만들 때나 몇 개 안 되면 펼쳐 둡니다.
          _CollapsibleList(
            key: const ValueKey('data-list-toggle'),
            initiallyOpen: !state.isEditing || infos.length <= 5,
            count: infos.length,
            child: Container(
              constraints: const BoxConstraints(maxHeight: 360),
              decoration: BoxDecoration(
                border: Border.all(color: theme.colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: infos.length,
                itemBuilder: (context, i) {
                  final ok = state.project.mode.accepts(infos[i]);
                  return ListTile(
                    dense: true,
                    leading: ok
                        ? LabelThumbnail(key: ValueKey('data-thumb-${infos[i].id}'), info: infos[i], size: 36, borderRadius: BorderRadius.circular(6))
                        : Icon(iconOf(typeOf(infos[i])), color: theme.colorScheme.error),
                    title: Text(infos[i].fileName, overflow: TextOverflow.ellipsis),
                    subtitle: ok ? null : Text(l.data_incompatibleRow, style: TextStyle(color: theme.colorScheme.error)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_sourceIcon(infos[i]), size: 18, color: theme.colorScheme.onSurfaceVariant),
                        IconButton(
                          tooltip: l.projectTile_delete,
                          icon: Icon(LucideIcons.x, color: theme.colorScheme.error),
                          onPressed: () => editor.removeDataInfoAt(i),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 넣은 데이터의 폴더·파일 이름에서 찾은 클래스 후보: 바로 클래스로 넣거나, 이미 넣었으면 알려 줍니다.
/// 접었다 펼 수 있는 파일 목록.
class _CollapsibleList extends StatefulWidget {
  final bool initiallyOpen;
  final int count;
  final Widget child;
  const _CollapsibleList({super.key, required this.initiallyOpen, required this.count, required this.child});

  @override
  State<_CollapsibleList> createState() => _CollapsibleListState();
}

class _CollapsibleListState extends State<_CollapsibleList> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: _open ? widget.child : const SizedBox(width: double.infinity),
        ),
        TextButton.icon(
          onPressed: () => setState(() => _open = !_open),
          icon: Icon(_open ? LucideIcons.chevronUp : LucideIcons.chevronDown),
          label: Text(_open ? l.common_collapse : l.data_showFiles(widget.count)),
        ),
      ],
    );
  }
}

class _ClassHint extends StatelessWidget {
  final ProjectEditorState state;
  final ProjectEditorNotifier editor;
  final ClassSuggestions found;
  const _ClassHint({required this.state, required this.editor, required this.found});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final have = {for (final c in state.project.classes) c.toLowerCase()};
    final done = found.names.every((n) => have.contains(n.toLowerCase()));
    final n = found.items.length;
    return _Notice(
      key: const ValueKey('data-class-hint'),
      icon: done ? LucideIcons.circleCheck : LucideIcons.sparkles,
      text: done ? l.data_classesAdded(n) : (found.source == ClassSuggestionSource.folder ? l.data_classesFoundFolders(n) : l.data_classesFoundFiles(n)),
      action: done
          ? null
          : TextButton(
              key: const ValueKey('data-use-classes'),
              onPressed: state.isBusy ? null : () => editor.useSuggestedClasses(found.names),
              child: Text(l.data_useAsClasses),
            ),
    );
  }
}

/// 이 라벨링 종류에서 쓸 수 있는 데이터 형식과 확장자.
class AcceptedFormats extends StatelessWidget {
  final LabelingMode mode;
  const AcceptedFormats({super.key, required this.mode});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      key: const ValueKey('accepted-formats'),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(color: scheme.surfaceContainerLow, borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.data_acceptsTitle(kindLabel(l, mode.taxonomy.kind)), style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final t in mode.acceptedFileTypes)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusXs),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(fileTypeIcon(t), size: 14, color: scheme.primary),
                      const SizedBox(width: 4),
                      Text(fileTypeName(l, t), style: theme.textTheme.labelMedium),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          // 확장자는 칩 밖에 작은 글씨로: 좁은 화면에서도 칩이 커지지 않게
          Text(
            [for (final t in mode.acceptedFileTypes) displayExtensionsOf(t).join(', ')].join(' / '),
            style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// 지금 데이터 중 이 라벨링 종류에서 열 수 없는 것이 있으면 알리고, 한 번에 뺄 수 있게 합니다.
class IncompatibleDataNotice extends StatelessWidget {
  final ProjectEditorState state;
  final ProjectEditorNotifier editor;
  const IncompatibleDataNotice({super.key, required this.state, required this.editor});

  @override
  Widget build(BuildContext context) {
    final bad = state.incompatibleData;
    if (bad.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    return _Notice(
      key: const ValueKey('incompatible-notice'),
      icon: LucideIcons.triangleAlert,
      error: true,
      text: l.data_incompatible(bad.length, kindLabel(l, state.project.mode.taxonomy.kind)),
      action: TextButton(
        key: const ValueKey('remove-incompatible'),
        onPressed: state.isBusy
            ? null
            : () async {
                final n = await editor.removeIncompatibleData();
                if (n > 0 && context.mounted) GlobalAlertManager.show(context, l.data_removedIncompatible(n), type: AlertType.success);
              },
        child: Text(l.data_removeIncompatible),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool error;
  final Widget? action;
  const _Notice({super.key, required this.icon, required this.text, this.error = false, this.action});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = error ? scheme.onErrorContainer : scheme.onSecondaryContainer;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        decoration: BoxDecoration(
          color: error ? scheme.errorContainer.withValues(alpha: 0.6) : scheme.secondaryContainer.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: fg)),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

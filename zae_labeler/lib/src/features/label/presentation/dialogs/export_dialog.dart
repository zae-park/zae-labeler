// lib/src/features/label/presentation/dialogs/export_dialog.dart
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/core/di/first_steps_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../../core/di/providers.dart';

import '../../../../infra/infra_providers.dart';
import '../../application/label_di.dart';

import '../../../../core/models/project/project_model.dart';
import '../../../../infra/files/save_file.dart';
import '../../../cloud/cloud.dart';
import '../../../project/project.dart';
import '../../application/export/label_exporter.dart';
import '../../../../core/models/label/label_model.dart';
import 'export_preview.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 라벨 내보내기: 형식(여러 개)과 옵션을 고르면 파일을 만들어 내려받게 합니다.
/// 고른 형식·옵션은 기억해 두었다가 다음에 그대로 보여 줍니다.
Future<void> showExportDialog(BuildContext context, Project project) => showDialog<void>(
  context: context,
  builder: (_) => ExportDialog(project: project),
);

/// 만든 파일을 사용자에게 건네는 함수(테스트에서 바꿔 끼움).
typedef ExportSaver = Future<String?> Function(Uint8List bytes, String fileName, {String? mimeType});

String exportFormatName(AppLocalizations l, ExportFormat f) => switch (f) {
  ExportFormat.appJson => l.fmt_appJson,
  ExportFormat.csv => l.fmt_csv,
  ExportFormat.jsonl => l.fmt_jsonl,
  ExportFormat.oneHotCsv => l.fmt_oneHotCsv,
  ExportFormat.classFolders => l.fmt_classFolders,
  ExportFormat.pairCsv => l.fmt_pairCsv,
  ExportFormat.maskPng => l.fmt_maskPng,
  ExportFormat.coco => l.fmt_coco,
  ExportFormat.yolo => l.fmt_yolo,
  ExportFormat.vocXml => l.fmt_vocXml,
  ExportFormat.conll => l.fmt_conll,
  ExportFormat.labelStudio => l.fmt_labelStudio,
  ExportFormat.huggingFace => l.fmt_huggingFace,
};

String exportFormatDescription(AppLocalizations l, ExportFormat f) => switch (f) {
  ExportFormat.appJson => l.fmt_appJson_desc,
  ExportFormat.csv => l.fmt_csv_desc,
  ExportFormat.jsonl => l.fmt_jsonl_desc,
  ExportFormat.oneHotCsv => l.fmt_oneHotCsv_desc,
  ExportFormat.classFolders => l.fmt_classFolders_desc,
  ExportFormat.pairCsv => l.fmt_pairCsv_desc,
  ExportFormat.maskPng => l.fmt_maskPng_desc,
  ExportFormat.coco => l.fmt_coco_desc,
  ExportFormat.yolo => l.fmt_yolo_desc,
  ExportFormat.vocXml => l.fmt_vocXml_desc,
  ExportFormat.conll => l.fmt_conll_desc,
  ExportFormat.labelStudio => l.fmt_labelStudio_desc,
  ExportFormat.huggingFace => l.fmt_huggingFace_desc,
};

class ExportDialog extends ConsumerStatefulWidget {
  final Project project;
  final ExportSaver saver;
  const ExportDialog({super.key, required this.project, this.saver = saveFileToUser});

  @override
  ConsumerState<ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends ConsumerState<ExportDialog> {
  late final List<ExportFormat> _available = exportFormatsFor(widget.project.mode);
  late Set<ExportFormat> _selected;
  late bool _includeData;
  late bool _labeledOnly;
  bool _approvedOnly = false;

  int get _unreviewedAi => _project.review.marks.values.where((m) => m.status == ReviewStatus.aiSuggested && !m.edited).length;
  int get _needsFix => _project.review.count(ReviewStatus.needsFix);

  /// 공동 작업에서 검수 대기 중인 항목은 기본으로 뺍니다.
  bool _excludeDisputed = true;
  bool _busy = false;

  Set<String> get _disputed => ref.read(openDisputesProvider(widget.project.id)).keys.toSet();

  /// 검수 표시는 목록의 최신 프로젝트에 있습니다(라벨링 화면이 받은 프로젝트는 예전 값일 수 있음).
  Project get _project => ref.read(projectListProvider).value?.where((p) => p.id == widget.project.id).firstOrNull ?? widget.project;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(userPreferenceServiceProvider);
    final saved = prefs.exportFormats(widget.project.mode.name);
    _selected = {
      for (final f in _available)
        if (saved?.contains(f.name) ?? false) f,
    };
    if (_selected.isEmpty) _selected = {defaultExportFormat(widget.project.mode)};
    _includeData = prefs.exportIncludeData;
    _labeledOnly = prefs.exportLabeledOnly;
  }

  bool get _producesZip =>
      _selected.length > 1 ||
      _includeData ||
      _selected.any((f) => f.embedsData || f == ExportFormat.maskPng || f == ExportFormat.yolo || f == ExportFormat.vocXml);

  Future<void> _export() async {
    final l = context.l10n;
    setState(() => _busy = true);
    try {
      final prefs = ref.read(userPreferenceServiceProvider);
      await prefs.setExportFormats(widget.project.mode.name, [for (final f in _selected) f.name]);
      await prefs.setExportOptions(includeData: _includeData, labeledOnly: _labeledOnly);

      final labels = await ref.read(labelUseCasesProvider).loadMap(widget.project.id);
      final storage = ref.read(storageHelperProvider);
      final artifact = await LabelExporter(project: _project, labels: labels, readData: storage.readDataBytes).build(
        ExportOptions(
          formats: _selected,
          includeData: _includeData,
          labeledOnly: _labeledOnly,
          approvedOnly: _approvedOnly,
          excludeIds: _excludeDisputed ? _disputed : const {},
        ),
      );

      final saved = await widget.saver(artifact.bytes, artifact.fileName, mimeType: artifact.mimeType);
      if (!mounted) return;
      Navigator.pop(context);
      if (saved != null) {
        ref.read(firstStepsProvider.notifier).mark(FirstStep.export);
        GlobalAlertManager.show(context, l.export_done(artifact.fileName), type: AlertType.success);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      GlobalAlertManager.show(context, l.labeling_exportFailed('$e'), type: AlertType.error);
    }
  }

  /// 미리보기용 라벨(한 번만 읽음)
  late final Future<Map<String, LabelModel>> _labels = ref.read(labelUseCasesProvider).loadMap(widget.project.id);
  final Map<ExportFormat, Future<ExportPreview>> _previews = {};

  /// 오른쪽(좁으면 아래)에 미리 보여 줄 형식
  late ExportFormat _focused = _selected.first;

  Future<ExportPreview> _previewOf(ExportFormat f) => _previews[f] ??= () async {
    final labels = await _labels;
    return buildExportPreview(_project, labels, f, ref.read(storageHelperProvider).readDataBytes);
  }();

  void _toggle(ExportFormat f, bool? on) => setState(() {
    on == true ? _selected.add(f) : _selected.remove(f);
    _focused = f;
  });

  /// 원하는 형식이 없으면 바로 요청
  Widget _requestFormat(AppLocalizations l) => Align(
    alignment: Alignment.centerLeft,
    child: FeedbackRequestLink(topic: FeedbackTopic.exportFormat, label: l.feedback_noFormat, initialText: l.feedback_exportFormatText),
  );

  Widget _formatList(AppLocalizations l, ThemeData theme) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final f in _available)
        CheckboxListTile(
          key: ValueKey('fmt-${f.name}'),
          contentPadding: const EdgeInsets.only(left: 4, right: 8),
          dense: true,
          visualDensity: VisualDensity.compact,
          controlAffinity: ListTileControlAffinity.leading,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
          selected: f == _focused,
          selectedTileColor: theme.colorScheme.secondaryContainer.withValues(alpha: 0.5),
          value: _selected.contains(f),
          onChanged: _busy ? null : (v) => _toggle(f, v),
          title: Text(exportFormatName(l, f), style: theme.textTheme.bodyMedium?.copyWith(fontWeight: f == _focused ? FontWeight.w600 : null)),
        ),
    ],
  );

  List<Widget> _options(AppLocalizations l, ThemeData theme, TextStyle? muted) => [
    Text(l.export_options, style: theme.textTheme.titleSmall),
    SwitchListTile(
      key: const ValueKey('opt-labeled-only'),
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(l.export_labeledOnly),
      value: _labeledOnly || _approvedOnly,
      onChanged: _busy || _approvedOnly ? null : (v) => setState(() => _labeledOnly = v),
    ),
    if (_project.review.count(ReviewStatus.approved) > 0)
      SwitchListTile(
        key: const ValueKey('opt-approved-only'),
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(l.export_approvedOnly),
        subtitle: Text(l.export_approvedOnlyHint(_project.review.count(ReviewStatus.approved))),
        value: _approvedOnly,
        onChanged: _busy ? null : (v) => setState(() => _approvedOnly = v),
      ),
    // 승인된 것만이 아니면 검수 전 항목(확인하지 않은 AI 초벌, 수정 필요)도 나간다는 것을 알려 줍니다
    if (!_approvedOnly && (_unreviewedAi > 0 || _needsFix > 0))
      Container(
        key: const Key('export-unreviewed-warn'),
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: context.tones.cautionContainer, borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.triangleAlert, size: 16, color: context.tones.onCautionContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l.export_unreviewedWarn(_unreviewedAi, _needsFix),
                style: theme.textTheme.bodySmall?.copyWith(color: context.tones.onCautionContainer),
              ),
            ),
          ],
        ),
      ),
    if (ref.watch(openDisputesProvider(widget.project.id)).isNotEmpty)
      SwitchListTile(
        key: const ValueKey('opt-exclude-disputed'),
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(l.export_excludeDisputed(ref.watch(openDisputesProvider(widget.project.id)).length)),
        subtitle: Text(l.export_excludeDisputedHint),
        value: _excludeDisputed,
        onChanged: _busy ? null : (v) => setState(() => _excludeDisputed = v),
      ),
    SwitchListTile(
      key: const ValueKey('opt-include-data'),
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(l.export_includeData),
      subtitle: Text(l.export_includeDataHint),
      value: _includeData,
      onChanged: _busy ? null : (v) => setState(() => _includeData = v),
    ),
    const SizedBox(height: 8),
    _note(theme, _producesZip ? LucideIcons.folderArchive : LucideIcons.file, _producesZip ? l.export_resultZip : l.export_resultSingle, muted),
    if (kIsWeb) ...[const SizedBox(height: 4), _note(theme, LucideIcons.lock, l.export_browserNote, muted)],
  ];

  Widget _note(ThemeData theme, IconData icon, String text, TextStyle? muted) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: muted)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 760;
    final preview = ExportPreviewPanel(
      key: ValueKey('preview-${_focused.name}'),
      title: exportFormatName(l, _focused),
      description: exportFormatDescription(l, _focused),
      preview: _previewOf(_focused),
    );

    final Widget content;
    if (wide) {
      content = SizedBox(
        width: 860,
        height: (size.height * 0.72).clamp(360.0, 600.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 290,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l.export_formats, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(l.export_formatsHint, style: muted),
                    const SizedBox(height: 6),
                    _formatList(l, theme),
                    _requestFormat(l),
                    const Divider(height: 24),
                    ..._options(l, theme, muted),
                  ],
                ),
              ),
            ),
            const VerticalDivider(width: 32),
            Expanded(child: preview),
          ],
        ),
      );
    } else {
      content = SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.export_formats, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(l.export_formatsHint, style: muted),
              const SizedBox(height: 6),
              _formatList(l, theme),
              _requestFormat(l),
              const SizedBox(height: 10),
              SizedBox(height: 260, child: preview),
              const Divider(height: 24),
              ..._options(l, theme, muted),
            ],
          ),
        ),
      );
    }

    return AppDialog(
      iconData: LucideIcons.download,
      tone: DialogTone.primary,
      title: Text(l.export_title),
      insetPadding: EdgeInsets.symmetric(horizontal: wide ? 40 : 16, vertical: 24),
      content: content,
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: Text(l.common_cancel)),
        FilledButton.icon(
          onPressed: _busy || _selected.isEmpty ? null : _export,
          icon: _busy ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(LucideIcons.download),
          label: Text(_busy ? l.export_running : (_selected.isEmpty ? l.export_noFormat : l.export_run)),
        ),
      ],
    );
  }
}

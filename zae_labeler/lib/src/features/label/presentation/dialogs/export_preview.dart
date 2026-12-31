// lib/src/features/label/presentation/dialogs/export_preview.dart
//
// 내보내기 미리보기: 고른 형식으로 프로젝트의 앞쪽 라벨 몇 개만 실제로 만들어, 어떤 파일이 나오고 내용이 어떤지 보여 줍니다.
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../../core/models/label/label_model.dart';
import '../../../../core/models/project/project_model.dart';
import '../../application/export/label_exporter.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 미리보기 결과: 나오는 파일 이름들과, 첫 텍스트 파일의 앞부분
class ExportPreview {
  final List<String> files;
  final String? textFile;
  final String? text;

  /// 라벨이 하나도 없어 빈 예시인지
  final bool empty;
  const ExportPreview({required this.files, this.textFile, this.text, this.empty = false});
}

const _previewItems = 2;
const _previewLines = 24;
const _textExts = {'csv', 'tsv', 'json', 'jsonl', 'txt', 'xml', 'conll', 'yaml', 'yml', 'md'};

/// [format]으로 라벨 있는 앞쪽 항목 몇 개만 내보내 봅니다.
Future<ExportPreview> buildExportPreview(Project project, Map<String, LabelModel> labels, ExportFormat format, DataReader readData) async {
  final labeled = [
    for (final e in labels.entries)
      if (e.value.isLabeled) e.key,
  ];
  final cross = project.mode == LabelingMode.crossClassification;
  final keep = labeled.take(_previewItems).toSet();
  final ids = keep.isNotEmpty || cross ? keep : project.dataInfos.take(1).map((d) => d.id).toSet();
  final sample = cross
      ? project
      : project.copyWith(
          dataInfos: [
            for (final d in project.dataInfos)
              if (ids.contains(d.id)) d,
          ],
        );
  final artifact = await LabelExporter(
    project: sample,
    labels: {for (final id in keep) id: labels[id]!},
    readData: readData,
  ).build(ExportOptions(formats: {format}, labeledOnly: false));

  final files = <String, Uint8List>{};
  if (artifact.mimeType == 'application/zip') {
    for (final f in ZipDecoder().decodeBytes(artifact.bytes).files) {
      if (f.isFile) files[f.name] = Uint8List.fromList(f.content);
    }
  } else {
    files[artifact.fileName] = artifact.bytes;
  }
  final names = files.keys.toList()..sort((a, b) => _rank(a).compareTo(_rank(b)));
  final textName = names.where((n) => _textExts.contains(n.split('.').last.toLowerCase())).firstOrNull;
  return ExportPreview(files: names, textFile: textName, text: textName == null ? null : _excerpt(textName, files[textName]!), empty: keep.isEmpty);
}

/// 텍스트 파일을 앞쪽(주석 파일)으로, 데이터 파일(이미지)을 뒤로
int _rank(String name) => _textExts.contains(name.split('.').last.toLowerCase()) ? 0 : 1;

String _excerpt(String name, Uint8List bytes) {
  var t = utf8.decode(bytes, allowMalformed: true);
  if (t.startsWith('\uFEFF')) t = t.substring(1);
  if (name.toLowerCase().endsWith('.json') && t.length < 200000) {
    try {
      t = const JsonEncoder.withIndent('  ').convert(jsonDecode(t));
    } catch (_) {}
  }
  final lines = t.replaceAll('\r\n', '\n').split('\n');
  final cut = lines.length > _previewLines;
  return [for (final l in lines.take(_previewLines)) l.length > 160 ? '${l.substring(0, 160)}…' : l, if (cut) '…'].join('\n');
}

/// 미리보기 패널: 형식 이름·한 줄 설명·나오는 파일·내용 예시
class ExportPreviewPanel extends StatelessWidget {
  final String title;
  final String description;
  final Future<ExportPreview> preview;
  const ExportPreviewPanel({super.key, required this.title, required this.description, required this.preview});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final mono = theme.textTheme.bodySmall?.copyWith(fontSize: 12, height: 1.45, fontFeatures: const [FontFeature.tabularFigures()]);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: scheme.surfaceContainerLow, borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.eye, size: 16, color: scheme.primary),
              const SizedBox(width: 6),
              Text(l.export_preview, style: theme.textTheme.labelMedium?.copyWith(color: scheme.primary)),
            ],
          ),
          const SizedBox(height: 6),
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(description, style: muted),
          const SizedBox(height: 10),
          Expanded(
            child: FutureBuilder<ExportPreview>(
              future: preview,
              builder: (context, snap) {
                if (snap.hasError) return Text(l.export_previewFailed, style: muted);
                final p = snap.data;
                if (p == null) return const Center(child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)));
                final shownFiles = p.files.take(5).toList();
                return SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (p.empty) ...[Text(l.export_previewEmpty, style: muted), const SizedBox(height: 8)],
                      for (final f in shownFiles)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Row(
                            children: [
                              Icon(_iconOf(f), size: 15, color: scheme.onSurfaceVariant),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(f, style: mono, maxLines: 1, overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ),
                      if (p.files.length > shownFiles.length) Text(l.export_previewMoreFiles(p.files.length - shownFiles.length), style: muted),
                      if (p.text != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Text(p.text!, style: mono, softWrap: false),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static IconData _iconOf(String name) {
    final ext = name.split('.').last.toLowerCase();
    if (const {'png', 'jpg', 'jpeg', 'webp', 'gif', 'bmp', 'avif', 'tif', 'tiff'}.contains(ext)) return LucideIcons.image;
    if (const {'json', 'jsonl', 'xml'}.contains(ext)) return LucideIcons.braces;
    if (const {'csv', 'tsv'}.contains(ext)) return LucideIcons.table;
    return LucideIcons.fileText;
  }
}

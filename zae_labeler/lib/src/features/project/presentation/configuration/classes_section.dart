// lib/src/features/project/presentation/configuration/classes_section.dart
//
// 프로젝트 설정 2단계: 클래스, 태그, 데이터 기반 클래스 제안, 단축키 표시.
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../../core/models/label/label_model.dart';
import '../../../../core/models/label/label_taxonomy.dart';
import '../../../label/label.dart' show segmentationColorFor;
import '../../domain/class_suggest.dart';
import '../../application/project_editor_provider.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class ConfigClassesSection extends StatefulWidget {
  final ProjectEditorState state;
  final ProjectEditorNotifier editor;

  const ConfigClassesSection({super.key, required this.state, required this.editor});

  @override
  State<ConfigClassesSection> createState() => _ClassesSectionState();
}

class _ClassesSectionState extends State<ConfigClassesSection> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  /// 클래스가 많으면 앞의 몇 개만 보이고 '모두 보기'로 펼칩니다(모바일에서 화면을 다 차지하지 않게).
  static const _collapsedCount = 8;
  bool _showAll = false;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    if (await widget.editor.addClasses(text)) _controller.clear();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final classes = widget.state.project.classes;
    final collapsible = classes.length > _collapsedCount + 2;
    final shown = collapsible && !_showAll ? _collapsedCount : classes.length;
    // 세그멘테이션·바운딩 박스는 클래스마다 색이 있으므로 함께 보여 줍니다.
    final segmentation = const {
      LabelingMode.singleClassSegmentation,
      LabelingMode.multiClassSegmentation,
      LabelingMode.boundingBox,
      LabelingMode.polygon,
      LabelingMode.keypoint,
      LabelingMode.timeSeriesSpan,
    }.contains(widget.state.project.mode);
    final keypoint = widget.state.project.mode == LabelingMode.keypoint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('class-input'),
          controller: _controller,
          focusNode: _focus,
          decoration: InputDecoration(
            labelText: keypoint ? l.keypoint_nameLabel : l.configPage_className,
            helperText: keypoint ? l.keypoint_nameHint : l.configPage_classHint,
            helperMaxLines: 2,
            suffixIcon: IconButton(tooltip: l.add_class, icon: const Icon(LucideIcons.plus), onPressed: _submit),
          ),
          onSubmitted: (_) => _submit(),
        ),
        if (widget.state.error != null) ...[
          const SizedBox(height: 8),
          Text(widget.state.error!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
        ],
        if (_suggestable(widget.state.project.mode)) ...[const SizedBox(height: 12), _SuggestionPanel(state: widget.state, editor: widget.editor)],
        const SizedBox(height: 16),
        if (classes.isEmpty)
          _NoClasses(
            examples: widget.state.project.mode.defaultClasses,
            onUse: () => widget.editor.addClasses(widget.state.project.mode.defaultClasses.join('\n')),
          )
        else ...[
          Text(l.configPage_classOrderHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: shown,
            onReorderItem: widget.editor.reorderClass,
            itemBuilder: (context, i) => ListTile(
              key: ValueKey('class-${classes[i]}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ReorderableDragStartListener(index: i, child: const Icon(LucideIcons.gripVertical)),
                  const SizedBox(width: 8),
                  _ShortcutBadge(index: i, color: segmentation ? segmentationColorFor(i) : null),
                ],
              ),
              title: Text(classes[i]),
              trailing: IconButton(
                tooltip: l.projectTile_delete,
                icon: Icon(LucideIcons.x, color: theme.colorScheme.error),
                onPressed: () => widget.editor.removeClass(i),
              ),
            ),
          ),
          if (collapsible)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey('classes-toggle'),
                onPressed: () => setState(() => _showAll = !_showAll),
                icon: Icon(_showAll ? LucideIcons.chevronUp : LucideIcons.chevronDown),
                label: Text(_showAll ? l.common_collapse : l.common_showAllCount(classes.length)),
              ),
            ),
        ],
        if (widget.state.project.mode.taxonomy.attributes) ...[const SizedBox(height: 24), _TagsEditor(state: widget.state, editor: widget.editor)],
      ],
    );
  }
}

/// 표시마다 붙이는 태그(속성) 목록. 상자·다각형·구간 모드에서만 보입니다.
class _TagsEditor extends StatefulWidget {
  final ProjectEditorState state;
  final ProjectEditorNotifier editor;
  const _TagsEditor({required this.state, required this.editor});

  @override
  State<_TagsEditor> createState() => _TagsEditorState();
}

class _TagsEditorState extends State<_TagsEditor> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    if (await widget.editor.addTags(text)) _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final tags = widget.state.project.tags;
    return Column(
      key: const ValueKey('tags-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.tags_sectionTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(l.tags_sectionHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 8),
        TextField(
          key: const ValueKey('tag-input'),
          controller: _controller,
          decoration: InputDecoration(
            labelText: l.tags_inputHint,
            suffixIcon: IconButton(tooltip: l.tags_inputHint, icon: const Icon(LucideIcons.plus), onPressed: _submit),
          ),
          onSubmitted: (_) => _submit(),
        ),
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final t in tags)
                InputChip(
                  key: ValueKey('project-tag-$t'),
                  label: Text(t),
                  deleteButtonTooltipMessage: l.tags_remove(t),
                  onDeleted: () => widget.editor.removeTag(t),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// 폴더·파일 이름으로 클래스를 정하기 어려운 모드(쌍 비교, 점 이름, 대상 하나)는 후보를 보이지 않습니다.
bool _suggestable(LabelingMode mode) => !const {
  LabelingMode.crossClassification,
  LabelingMode.keypoint,
  LabelingMode.singleClassSegmentation,
  LabelingMode.textSpan,
  LabelingMode.timeSeriesSpan,
}.contains(mode);

/// 데이터에서 찾은 클래스 후보. 데이터가 없으면 먼저 넣으라고 안내합니다.
class _SuggestionPanel extends StatelessWidget {
  final ProjectEditorState state;
  final ProjectEditorNotifier editor;

  const _SuggestionPanel({required this.state, required this.editor});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final infos = state.project.dataInfos;
    final found = suggestClasses(infos);
    if (found == null) {
      if (infos.isNotEmpty) return const SizedBox.shrink();
      return Row(
        children: [
          Icon(LucideIcons.lightbulb, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(l.classSuggest_addDataFirst, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
          ),
        ],
      );
    }
    final have = {for (final c in state.project.classes) c.toLowerCase()};
    final missing = [
      for (final n in found.names)
        if (!have.contains(n.toLowerCase())) n,
    ];
    return Container(
      key: const ValueKey('class-suggestions'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: scheme.primaryContainer.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.sparkles, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  found.source == ClassSuggestionSource.folder ? l.classSuggest_fromFolders : l.classSuggest_fromFileNames,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              if (missing.isNotEmpty)
                TextButton(
                  key: const ValueKey('class-suggest-all'),
                  onPressed: state.isBusy ? null : () => editor.useSuggestedClasses(found.names),
                  child: Text(l.classSuggest_useAll),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final s in found.items)
                FilterChip(
                  key: ValueKey('class-suggest-${s.name}'),
                  selected: have.contains(s.name.toLowerCase()),
                  label: Text('${s.name} · ${s.count}'),
                  onSelected: have.contains(s.name.toLowerCase()) || state.isBusy ? null : (_) => editor.addClasses(s.name),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 단축키 번호(1~9). 세그멘테이션은 클래스 색을 함께 보여 줍니다.
class _ShortcutBadge extends StatelessWidget {
  final int index;
  final Color? color;
  const _ShortcutBadge({required this.index, this.color});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color ?? scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Text(
        index < 9 ? '${index + 1}' : '',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color != null ? Colors.white : scheme.onSurfaceVariant),
      ),
    );
  }
}

/// 클래스가 없을 때: 이 라벨링 종류의 예시를 흐리게 보여 주고, 원하면 한 번에 채웁니다.
class _NoClasses extends StatelessWidget {
  final List<String> examples;
  final VoidCallback onUse;
  const _NoClasses({required this.examples, required this.onUse});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Container(
      key: const Key('no-classes'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Column(
        children: [
          Text(l.configPage_noClasses, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
          if (examples.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              l.configPage_classExamples(examples.join(', ')),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
            TextButton(key: const Key('use-example-classes'), onPressed: onUse, child: Text(l.configPage_useExamples)),
          ],
        ],
      ),
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/common/common_widgets.dart';
import 'package:zae_labeler/common/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../../core/models/data/data_info.dart';
import '../../../../core/models/data/file_type.dart';
import '../../../../core/models/label/data_compatibility.dart';
import '../../../../core/models/label/label_model.dart';
import '../../../../core/models/label/label_taxonomy.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/models/project/project_model.dart';
import '../../../../platform_helpers/drop/file_drop.dart' show DroppedFile, DroppedItems;
import '../../../../platform_helpers/folder/folder_access.dart';
import '../../../data/bucket/ui/bucket_connect_dialog.dart';
import '../../../data/drive/drive_import.dart' show driveConfigProvider;
import '../../../data/drive/ui/drive_import_dialog.dart';
import '../../../label/ui/widgets/quick_menu.dart' show isTouchPlatform;
import '../../../label/ui/widgets/segmentation_grid.dart' show segmentationColorFor;
import '../../providers/project_providers.dart';
import '../widgets/file_drop_area.dart';
import '../widgets/mode_icon.dart';
import '../../logic/class_suggest.dart';

/// 프로젝트 생성/편집 페이지.
/// - [project]가 null이면 새 프로젝트: 3단계(이름·모드 → 클래스 → 데이터)로 진행합니다.
/// - 기존 프로젝트: 세 영역을 한 화면에 두고 필요한 곳만 고칩니다.
/// - 편집 상태는 [projectEditorProvider]가 보유하며 페이지를 벗어나면 정리됩니다.
class ConfigureProjectPage extends ConsumerStatefulWidget {
  final Project? project;

  const ConfigureProjectPage({super.key, required this.project});

  @override
  ConsumerState<ConfigureProjectPage> createState() => _ConfigureProjectPageState();
}

class _ConfigureProjectPageState extends ConsumerState<ConfigureProjectPage> {
  int _step = 0;

  ProjectEditorNotifier get _editor => ref.read(projectEditorProvider(widget.project).notifier);

  Future<void> _confirm(bool isNewProject) async {
    final saved = await _editor.confirm();
    if (!mounted) return;
    final l = context.l10n;
    if (saved == null) {
      GlobalAlertManager.show(context, ref.read(projectEditorProvider(widget.project)).error ?? l.configPage_saveFailed, type: AlertType.error);
      return;
    }
    GlobalAlertManager.show(context, isNewProject ? l.configPage_created(saved.name) : l.configPage_updated(saved.name), type: AlertType.success);
    Navigator.pop(context, saved);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(projectEditorProvider(widget.project));
    // 데이터를 먼저 넣으면 폴더·파일 이름에서 클래스 후보를 찾아 줍니다.
    final sections = [
      _BasicsSection(state: state, editor: _editor),
      FileDropArea(
        enabled: !state.isBusy,
        onDrop: (items) async {
          final added = await _editor.addDropped(items);
          if (mounted) GlobalAlertManager.show(context, context.l10n.data_added(added), type: added > 0 ? AlertType.success : AlertType.info);
        },
        child: _DataSection(state: state, editor: _editor),
      ),
      _ClassesSection(state: state, editor: _editor),
    ];
    final titles = [l.configPage_stepBasics, l.configPage_stepData, l.labeling_classes];

    final last = sections.length - 1;
    // Ctrl/⌘+Enter: 다음 단계 / 만들기 / 저장(입력 칸에 있어도 동작)
    void submit() {
      if (state.isBusy) return;
      if (state.isEditing) {
        _confirm(false);
      } else if (_step < last) {
        setState(() => _step++);
      } else {
        _confirm(true);
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(state.isEditing ? l.configPage_title_edit : l.configPage_title_create)),
      body: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.enter, control: true): submit, const SingleActivator(LogicalKeyboardKey.enter, meta: true): submit},
        child: FocusScope(
          autofocus: true,
          child: state.isEditing ? _editLayout(context, state, sections, titles) : _createLayout(context, state, sections, titles),
        ),
      ),
    );
  }

  /// 아래쪽 버튼 줄: 휴대폰 홈 표시줄에 가리지 않게 안전 영역을 둡니다.
  static Widget _bottomBar(Widget child) => SafeArea(
    top: false,
    child: Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 12), child: _centered(child)),
  );

  /// 데스크톱: 주 버튼에 단축키 안내를 붙입니다.
  Widget _withShortcutTip(BuildContext context, Widget button) =>
      isTouchPlatform(context) ? button : Tooltip(message: context.l10n.configPage_submitShortcut, child: button);

  /// 새 프로젝트: 단계별 진행
  Widget _createLayout(BuildContext context, ProjectEditorState state, List<Widget> sections, List<String> titles) {
    final l = context.l10n;
    final last = sections.length - 1;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: _StepHeader(titles: titles, current: _step, onTap: (i) => setState(() => _step = i)),
        ),
        const Divider(height: 24),
        Expanded(
          child: _centered(SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), child: sections[_step])),
        ),
        const Divider(height: 1),
        _bottomBar(
          Row(
            children: [
              if (_step > 0)
                OutlinedButton.icon(onPressed: () => setState(() => _step--), icon: const Icon(Icons.chevron_left_rounded), label: Text(l.common_back)),
              const Spacer(),
              _withShortcutTip(
                context,
                _step < last
                    ? FilledButton.icon(
                        key: const Key('config-next'),
                        onPressed: () => setState(() => _step++),
                        icon: const Icon(Icons.chevron_right_rounded),
                        iconAlignment: IconAlignment.end,
                        label: Text(l.navigation_next),
                      )
                    : FilledButton.icon(
                        key: const Key('config-create'),
                        onPressed: state.isBusy ? null : () => _confirm(true),
                        icon: const Icon(Icons.check_rounded),
                        label: Text(state.isBusy ? l.configPage_saving : l.configPage_create),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 기존 프로젝트: 영역별 카드
  Widget _editLayout(BuildContext context, ProjectEditorState state, List<Widget> sections, List<String> titles) {
    final l = context.l10n;
    return Column(
      children: [
        Expanded(
          child: _centered(
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (var i = 0; i < sections.length; i++) ...[
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(titles[i], style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 12),
                          sections[i],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        _bottomBar(
          Align(
            alignment: Alignment.centerRight,
            child: _withShortcutTip(
              context,
              FilledButton.icon(
                key: const Key('config-save'),
                onPressed: state.isBusy ? null : () => _confirm(false),
                icon: const Icon(Icons.check_rounded),
                label: Text(state.isBusy ? l.configPage_saving : l.configPage_confirm),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 가로 가운데, 세로는 위쪽 정렬(최대 폭 840).
  static Widget _centered(Widget child) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 840), child: child),
  );
}

/// 단계 표시: 번호 원 + 제목. 눌러서 이동할 수 있습니다.
class _StepHeader extends StatelessWidget {
  final List<String> titles;
  final int current;
  final ValueChanged<int> onTap;

  const _StepHeader({required this.titles, required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 840),
        child: Row(
          children: [
            for (var i = 0; i < titles.length; i++) ...[
              if (i > 0) Expanded(child: Divider(indent: 8, endIndent: 8, color: i <= current ? scheme.primary : scheme.outlineVariant)),
              InkWell(
                key: ValueKey('step-$i'),
                borderRadius: BorderRadius.circular(20),
                onTap: () => onTap(i),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 13,
                        backgroundColor: i <= current ? scheme.primary : scheme.surfaceContainerHighest,
                        foregroundColor: i <= current ? scheme.onPrimary : scheme.onSurfaceVariant,
                        child: i < current ? const Icon(Icons.check_rounded, size: 16) : Text('${i + 1}', style: const TextStyle(fontSize: 13)),
                      ),
                      const SizedBox(width: 8),
                      Text(titles[i], style: theme.textTheme.labelLarge?.copyWith(fontWeight: i == current ? FontWeight.w700 : null)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 1. 이름과 모드
// ─────────────────────────────────────────────────────────────────────────────

class _BasicsSection extends StatefulWidget {
  final ProjectEditorState state;
  final ProjectEditorNotifier editor;

  const _BasicsSection({required this.state, required this.editor});

  @override
  State<_BasicsSection> createState() => _BasicsSectionState();
}

class _BasicsSectionState extends State<_BasicsSection> {
  /// 수정 화면: 모드는 자주 바꾸지 않으므로 고른 것만 보이고, 눌러야 나머지를 펼칩니다.
  bool _showAllModes = false;

  ProjectEditorState get state => widget.state;
  ProjectEditorNotifier get editor => widget.editor;

  Future<void> _changeMode(BuildContext context, LabelingMode mode) async {
    if (mode == state.project.mode) return;
    final count = await editor.savedLabelCount();
    if (count > 0 && context.mounted) {
      final l = context.l10n;
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(l.configPage_modeChangeTitle),
          content: Text(l.configPage_modeChangeBody(count)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.common_cancel)),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error),
              onPressed: () => Navigator.pop(c, true),
              child: Text(l.configPage_modeChange),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await editor.setLabelingMode(mode);
    if (mounted) setState(() => _showAllModes = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: const ValueKey('project-name'),
          initialValue: state.project.name,
          decoration: InputDecoration(labelText: l.project_name, errorText: state.error, errorMaxLines: 3),
          onChanged: editor.setName,
        ),
        const SizedBox(height: 24),
        Text(l.taxo_kindTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 600 ? 2 : 1;
            final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
            final current = state.project.mode.taxonomy.kind;
            final collapsed = state.isEditing && !_showAllModes;
            final kinds = [
              for (final k in LabelKind.values)
                if (k.modes.isNotEmpty && (!collapsed || k == current)) k,
            ];
            final groups = <LabelTarget, List<LabelKind>>{};
            for (final k in kinds) {
              groups.putIfAbsent(k.target == LabelTarget.pair ? LabelTarget.item : k.target, () => []).add(k);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final g in groups.entries) ...[
                  if (!collapsed)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 6),
                      child: Text(_groupLabel(l, g.key), style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final kind in g.value)
                        SizedBox(
                          width: width,
                          child: _ModeCard(
                            key: ValueKey('kind-${kind.name}'),
                            icon: kind == current ? state.project.mode.icon : kind.modes.first.icon,
                            title: kindLabel(l, kind),
                            description: kindDesc(l, kind),
                            formats: kind.modes.first.acceptedFileTypes,
                            selected: kind == current,
                            onTap: collapsed
                                ? () => setState(() => _showAllModes = true)
                                : () => kind == current ? null : _changeMode(context, kind.modes.first),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                _CardinalityPicker(mode: state.project.mode, onChanged: (c) => _changeMode(context, modeFor(state.project.mode.taxonomy.kind, c))),
                IncompatibleDataNotice(state: state, editor: editor),
              ],
            );
          },
        ),
        if (state.isEditing)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('mode-toggle'),
              onPressed: () => setState(() => _showAllModes = !_showAllModes),
              icon: Icon(_showAllModes ? Icons.expand_less_rounded : Icons.swap_horiz_rounded),
              label: Text(_showAllModes ? l.configPage_hideModes : l.configPage_changeMode),
            ),
          ),
      ],
    );
  }
}

String _groupLabel(AppLocalizations l, LabelTarget t) => switch (t) {
  LabelTarget.item || LabelTarget.pair => l.taxo_group_item,
  LabelTarget.region => l.taxo_group_region,
  LabelTarget.span => l.taxo_group_span,
};

String cardinalityLabel(AppLocalizations l, ClassCardinality c) => switch (c) {
  ClassCardinality.exclusive => l.taxo_classes_exclusive,
  ClassCardinality.multiLabel => l.taxo_classes_multiLabel,
  ClassCardinality.binary => l.taxo_classes_binary,
};

String _cardinalityHint(AppLocalizations l, ClassCardinality c) => switch (c) {
  ClassCardinality.exclusive => l.taxo_classes_exclusive_hint,
  ClassCardinality.multiLabel => l.taxo_classes_multiLabel_hint,
  ClassCardinality.binary => l.taxo_classes_binary_hint,
};

/// 두 번째 축: 라벨 하나에 클래스를 몇 개 고르나(고를 수 있는 종류에서만 버튼)
class _CardinalityPicker extends StatelessWidget {
  final LabelingMode mode;
  final ValueChanged<ClassCardinality> onChanged;
  const _CardinalityPicker({required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final t = mode.taxonomy;
    final choices = [for (final m in t.kind.modes) m.taxonomy.classes];
    final hint = t.kind.hasCardinalityChoice ? _cardinalityHint(l, t.classes) : (t.attributes ? l.taxo_fixed_attrs : l.taxo_fixed);
    return Column(
      key: const Key('cardinality'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.taxo_classesTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        if (t.kind.hasCardinalityChoice)
          SegmentedButton<ClassCardinality>(
            segments: [
              for (final c in choices)
                ButtonSegment(
                  value: c,
                  label: Text(cardinalityLabel(l, c), key: ValueKey('cardinality-${c.name}')),
                ),
            ],
            selected: {t.classes},
            showSelectedIcon: false,
            onSelectionChanged: (s) => onChanged(s.first),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(hint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ),
      ],
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final List<FileType> formats;
  final bool selected;
  final VoidCallback onTap;

  const _ModeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.formats,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: selected ? scheme.onPrimaryContainer : scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleSmall?.copyWith(color: selected ? scheme.onPrimaryContainer : null)),
                      const SizedBox(height: 4),
                      Text(description, style: theme.textTheme.bodySmall?.copyWith(color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          for (final f in formats)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(fileTypeIcon(f), size: 14, color: selected ? scheme.onPrimaryContainer : scheme.primary),
                                const SizedBox(width: 4),
                                Text(
                                  fileTypeName(context.l10n, f),
                                  style: theme.textTheme.labelSmall?.copyWith(color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (selected) Icon(Icons.check_circle_rounded, color: scheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. 클래스
// ─────────────────────────────────────────────────────────────────────────────

class _ClassesSection extends StatefulWidget {
  final ProjectEditorState state;
  final ProjectEditorNotifier editor;

  const _ClassesSection({required this.state, required this.editor});

  @override
  State<_ClassesSection> createState() => _ClassesSectionState();
}

class _ClassesSectionState extends State<_ClassesSection> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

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
            suffixIcon: IconButton(tooltip: l.add_class, icon: const Icon(Icons.add_rounded), onPressed: _submit),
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
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(l.configPage_noClasses, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
          )
        else ...[
          Text(l.configPage_classOrderHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 8),
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: classes.length,
            onReorder: widget.editor.reorderClass,
            itemBuilder: (context, i) => ListTile(
              key: ValueKey('class-${classes[i]}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_indicator_rounded)),
                  const SizedBox(width: 8),
                  _ShortcutBadge(index: i, color: segmentation ? segmentationColorFor(i) : null),
                ],
              ),
              title: Text(classes[i]),
              trailing: IconButton(
                tooltip: l.projectTile_delete,
                icon: Icon(Icons.close_rounded, color: theme.colorScheme.error),
                onPressed: () => widget.editor.removeClass(i),
              ),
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
            suffixIcon: IconButton(tooltip: l.tags_inputHint, icon: const Icon(Icons.add_rounded), onPressed: _submit),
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
          Icon(Icons.tips_and_updates_outlined, size: 18, color: scheme.onSurfaceVariant),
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
      decoration: BoxDecoration(color: scheme.primaryContainer.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 18, color: scheme.primary),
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

// ─────────────────────────────────────────────────────────────────────────────
// 3. 데이터
// ─────────────────────────────────────────────────────────────────────────────

class _DataSection extends ConsumerWidget {
  final ProjectEditorState state;
  final ProjectEditorNotifier editor;

  const _DataSection({required this.state, required this.editor});

  Future<void> _linkFolder(BuildContext context) async {
    final added = await editor.linkFolder();
    if (added > 0 && context.mounted) GlobalAlertManager.show(context, context.l10n.data_added(added), type: AlertType.success);
  }

  Future<void> _addUrls(BuildContext context) async {
    final l = context.l10n;
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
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
    if (parseFolderPath(d.filePath) != null) return Icons.folder_outlined;
    final p = d.filePath ?? '';
    if (p.startsWith('http://') || p.startsWith('https://')) return Icons.link_rounded;
    return Icons.save_outlined;
  }

  static FileType typeOf(DataInfo d) => dataFileTypeOf(d);
  static IconData iconOf(FileType t) => fileTypeIcon(t);
  static String nameOf(AppLocalizations l, FileType t) => fileTypeName(l, t);

  Future<void> _confirmClear(BuildContext context) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (kIsWeb && folders.supported)
              Tooltip(
                message: l.data_linkFolderHint,
                child: FilledButton.icon(
                  key: const ValueKey('link-folder'),
                  icon: const Icon(Icons.folder_shared_outlined),
                  label: Text(l.data_linkFolder),
                  onPressed: state.isBusy ? null : () => _linkFolder(context),
                ),
              ),
            Tooltip(
              message: kIsWeb ? l.data_filesHint : '',
              child: FilledButton.tonalIcon(
                icon: state.isBusy
                    ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.folder_open_rounded),
                label: Text(kIsWeb ? l.configPage_selectFiles : l.configPage_selectDirectory),
                onPressed: state.isBusy ? null : editor.pickAndAddDataInfos,
              ),
            ),
            if (kIsWeb)
              OutlinedButton.icon(
                key: const ValueKey('add-urls'),
                icon: const Icon(Icons.link_rounded),
                label: Text(l.data_addUrls),
                onPressed: state.isBusy ? null : () => _addUrls(context),
              ),
            if (kIsWeb)
              Tooltip(
                message: l.data_addBucketHint,
                child: OutlinedButton.icon(
                  key: const ValueKey('add-bucket'),
                  icon: const Icon(Icons.cloud_download_outlined),
                  label: Text(l.data_addBucket),
                  onPressed: state.isBusy ? null : () => _connectBucket(context, canLinkFolder: folders.supported),
                ),
              ),
            // 운영자가 OAuth 클라이언트 ID를 넣기 전에는 숨깁니다.
            if (kIsWeb && ref.watch(driveConfigProvider).ready)
              Tooltip(
                message: l.data_addDriveHint,
                child: OutlinedButton.icon(
                  key: const ValueKey('add-drive'),
                  icon: const Icon(Icons.add_to_drive_rounded),
                  label: Text(l.data_addDrive),
                  onPressed: state.isBusy ? null : () => _importDrive(context),
                ),
              ),
            if (kIsWeb && infos.any(_isUrl))
              TextButton.icon(
                key: const ValueKey('url-doctor'),
                icon: const Icon(Icons.health_and_safety_outlined),
                label: Text(l.data_checkUrls),
                onPressed: () => showUrlDoctorDialog(context, [
                  for (final d in infos)
                    if (_isUrl(d)) Uri.parse(d.filePath!),
                ]),
              ),
            if (state.isEditing && infos.any(_relinkable))
              Tooltip(
                message: l.data_relinkHint,
                child: OutlinedButton.icon(
                  key: const ValueKey('relink-files'),
                  icon: const Icon(Icons.link_rounded),
                  label: Text(l.data_relink),
                  onPressed: state.isBusy ? null : () => _relink(context),
                ),
              ),
            if (infos.isNotEmpty)
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                icon: const Icon(Icons.delete_sweep_outlined),
                label: Text(l.configPage_clearData),
                onPressed: () => _confirmClear(context),
              ),
          ],
        ),
        const SizedBox(height: 16),
        AcceptedFormats(mode: state.project.mode),
        if (state.skippedByFormat > 0)
          _Notice(
            key: const ValueKey('skipped-notice'),
            icon: Icons.filter_alt_off_outlined,
            text: l.data_skippedByFormat(state.skippedByFormat, kindLabel(l, state.project.mode.taxonomy.kind)),
          ),
        IncompatibleDataNotice(state: state, editor: editor),
        const SizedBox(height: 12),
        if (infos.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                Icon(Icons.upload_file_outlined, size: 40, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(height: 8),
                Text(l.configPage_noData, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
                if (kIsWeb) ...[
                  const SizedBox(height: 4),
                  Text(
                    l.data_dropHint,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          )
        else ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(label: Text(l.projectTile_dataCount(infos.length))),
              for (final e in counts.entries) Chip(avatar: Icon(iconOf(e.key), size: 18), label: Text('${nameOf(l, e.key)} ${e.value}')),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 360),
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: infos.length,
              itemBuilder: (context, i) {
                final ok = state.project.mode.accepts(infos[i]);
                return ListTile(
                  dense: true,
                  leading: Icon(iconOf(typeOf(infos[i])), color: ok ? null : theme.colorScheme.error),
                  title: Text(infos[i].fileName, overflow: TextOverflow.ellipsis),
                  subtitle: ok ? null : Text(l.data_incompatibleRow, style: TextStyle(color: theme.colorScheme.error)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_sourceIcon(infos[i]), size: 18, color: theme.colorScheme.onSurfaceVariant),
                      IconButton(
                        tooltip: l.projectTile_delete,
                        icon: Icon(Icons.close_rounded, color: theme.colorScheme.error),
                        onPressed: () => editor.removeDataInfoAt(i),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ],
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
      decoration: BoxDecoration(color: scheme.surfaceContainerLow, borderRadius: BorderRadius.circular(12)),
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
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(fileTypeIcon(t), size: 16, color: scheme.primary),
                      const SizedBox(width: 6),
                      Text(fileTypeName(l, t), style: theme.textTheme.labelMedium),
                      const SizedBox(width: 6),
                      Text(
                        (kExtensionsByType[t] ?? const []).map((e) => e.toUpperCase()).join(' · '),
                        style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
            ],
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
      icon: Icons.warning_amber_rounded,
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
          borderRadius: BorderRadius.circular(12),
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

// lib/src/features/project/presentation/configuration/basics_section.dart
//
// 프로젝트 설정 1단계: 이름, 라벨링 종류(모드), 클래스 개수 방식.
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../../core/models/data/file_type.dart';
import '../../../../core/models/label/data_compatibility.dart';
import '../../../../core/models/label/label_model.dart';
import '../../../../core/models/label/label_taxonomy.dart';
import '../../../cloud/cloud.dart' show FeedbackRequestLink, FeedbackTopic;
import '../widgets/kind_illustration.dart';
import '../widgets/mode_icon.dart';
import 'data_section.dart';
import '../../application/project_editor_provider.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

class ConfigBasicsSection extends StatefulWidget {
  final ProjectEditorState state;
  final ProjectEditorNotifier editor;

  const ConfigBasicsSection({super.key, required this.state, required this.editor});

  @override
  State<ConfigBasicsSection> createState() => _BasicsSectionState();
}

class _BasicsSectionState extends State<ConfigBasicsSection> {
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
        builder: (c) => AppDialog(
          iconData: LucideIcons.arrowLeftRight,
          tone: DialogTone.caution,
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
          decoration: InputDecoration(
            labelText: l.project_name,
            hintText: l.configPage_defaultName,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            errorText: state.error,
            errorMaxLines: 3,
          ),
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
                            kind: kind,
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
                if (!collapsed)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FeedbackRequestLink(topic: FeedbackTopic.labelingMode, label: l.feedback_wantMode, initialText: l.feedback_labelingModeText),
                  ),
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
              icon: Icon(_showAllModes ? LucideIcons.chevronUp : LucideIcons.arrowLeftRight),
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
  final LabelKind kind;
  final String title;
  final String description;
  final List<FileType> formats;
  final bool selected;
  final VoidCallback onTap;

  const _ModeCard({
    super.key,
    required this.kind,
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
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          side: BorderSide(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KindIllustration(
                  kind: kind,
                  selected: selected,
                  width: MediaQuery.sizeOf(context).width < 360 ? 44 : (MediaQuery.sizeOf(context).width < 600 ? 56 : 64),
                ),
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
                                Flexible(
                                  child: Text(
                                    fileTypeName(context.l10n, f),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (selected) Icon(LucideIcons.circleCheck, color: scheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

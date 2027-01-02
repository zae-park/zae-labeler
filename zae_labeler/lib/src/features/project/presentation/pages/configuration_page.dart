import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/core/di/first_steps_provider.dart';
import 'package:zae_labeler/src/shared/ui/widgets/first_use_banner.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../../core/models/project/project_model.dart';
import '../../../label/label.dart' show isTouchPlatform;
import '../widgets/file_drop_area.dart';
import '../configuration/basics_section.dart';
import '../configuration/classes_section.dart';
import '../configuration/data_section.dart';
import '../../application/project_editor_provider.dart';
import '../../domain/class_suggest.dart' show suggestClasses;
import '../quick_start.dart';

import 'package:zae_labeler/src/shared/ui/guide/guide_dialog.dart' show GuideButton;

import '../widgets/project_guide.dart' show showProjectGuide;

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

export '../configuration/basics_section.dart' show cardinalityLabel;
export '../configuration/data_section.dart' show AcceptedFormats, IncompatibleDataNotice;

/// 프로젝트 생성/편집 페이지.
/// - [project]가 null이면 새 프로젝트: 3단계(이름·모드 → 클래스 → 데이터)로 진행합니다.
/// - 기존 프로젝트: 세 영역을 한 화면에 두고 필요한 곳만 고칩니다.
/// - 편집 상태는 [projectEditorProvider]가 보유하며 페이지를 벗어나면 정리됩니다.
class ConfigureProjectPage extends ConsumerStatefulWidget {
  final Project? project;

  /// 폴더 하나로 바로 시작: 새 프로젝트에 미리 넣을 데이터. 넣은 뒤 마지막(클래스) 단계로 바로 갑니다.
  final QuickStartSeed? seed;

  const ConfigureProjectPage({super.key, required this.project, this.seed});

  @override
  ConsumerState<ConfigureProjectPage> createState() => _ConfigureProjectPageState();
}

class _ConfigureProjectPageState extends ConsumerState<ConfigureProjectPage> {
  int _step = 0;

  /// 바로 시작으로 넣은 데이터 수와 채운 클래스 수(안내용). 바로 시작이 아니면 null.
  ({int added, int classes})? _quick;

  ProjectEditorNotifier get _editor => ref.read(projectEditorProvider(widget.project).notifier);

  @override
  void initState() {
    super.initState();
    final seed = widget.seed;
    if (seed != null && widget.project == null) {
      _step = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) => _applySeed(seed));
    }
  }

  /// 미리 고른 데이터를 넣고, 하위 폴더·파일 이름에서 찾은 클래스를 채운 뒤 마지막 단계로 갑니다.
  /// 넣을 수 있는 파일이 없으면 데이터 단계에 남아 다른 방법을 고르게 합니다.
  Future<void> _applySeed(QuickStartSeed seed) async {
    final editor = _editor;
    final added = switch (seed) {
      FolderSeed(:final folder) => await editor.addLinkedFolder(folder),
      FilesSeed(:final files) => await editor.addPickedFiles(files),
      DropSeed(:final items) => await editor.addDropped(items),
    };
    if (!mounted) return;
    if (added <= 0) {
      GlobalAlertManager.show(context, context.l10n.data_added(0), type: AlertType.info);
      return;
    }
    final state = ref.read(projectEditorProvider(widget.project));
    final found = suggestClasses(state.project.dataInfos);
    if (found != null && state.project.classes.isEmpty) await editor.useSuggestedClasses(found.names);
    if (!mounted) return;
    setState(() {
      _quick = (added: added, classes: ref.read(projectEditorProvider(widget.project)).project.classes.length);
      _step = 2;
    });
  }

  Future<void> _confirm(bool isNewProject) async {
    final saved = await _editor.confirm(defaultName: context.l10n.configPage_defaultName);
    if (!mounted) return;
    final l = context.l10n;
    if (saved == null) {
      GlobalAlertManager.show(context, ref.read(projectEditorProvider(widget.project)).error ?? l.configPage_saveFailed, type: AlertType.error);
      return;
    }
    GlobalAlertManager.show(context, isNewProject ? l.configPage_created(saved.name) : l.configPage_updated(saved.name), type: AlertType.success);
    Navigator.pop(context, saved);
  }

  /// 다음 단계로. 데이터 단계에서 데이터가 하나도 없으면 한 번 묻습니다(데이터 없는 프로젝트가 생기지 않게).
  Future<void> _next(ProjectEditorState state) async {
    if (_step == 1 && state.project.dataInfos.isEmpty) {
      final l = context.l10n;
      final skip = await showDialog<bool>(
        context: context,
        builder: (ctx) => AppDialog(
          iconData: LucideIcons.folderX,
          tone: DialogTone.caution,
          title: Text(l.configPage_noDataTitle),
          content: Text(l.configPage_noDataBody),
          actions: [
            TextButton(key: const Key('config-skip-data'), onPressed: () => Navigator.pop(ctx, true), child: Text(l.configPage_skipData)),
            FilledButton(key: const Key('config-add-data'), onPressed: () => Navigator.pop(ctx, false), child: Text(l.configPage_addDataNow)),
          ],
        ),
      );
      if (skip != true || !mounted) return;
    }
    setState(() => _step++);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(projectEditorProvider(widget.project));
    // 데이터를 먼저 넣으면 폴더·파일 이름에서 클래스 후보를 찾아 줍니다.
    final sections = [
      ConfigBasicsSection(state: state, editor: _editor),
      FileDropArea(
        enabled: !state.isBusy,
        onDrop: (items) async {
          final added = await _editor.addDropped(items);
          if (context.mounted) GlobalAlertManager.show(context, context.l10n.data_added(added), type: added > 0 ? AlertType.success : AlertType.info);
        },
        child: ConfigDataSection(state: state, editor: _editor),
      ),
      ConfigClassesSection(state: state, editor: _editor),
    ];
    final titles = [l.configPage_stepBasics, l.configPage_stepData, l.labeling_classes];

    final last = sections.length - 1;
    // Ctrl/⌘+Enter: 다음 단계 / 만들기 / 저장(입력 칸에 있어도 동작)
    void submit() {
      if (state.isBusy) return;
      if (state.isEditing) {
        _confirm(false);
      } else if (_step < last) {
        _next(state);
      } else if (state.project.classes.isNotEmpty) {
        _confirm(true);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(state.isEditing ? l.configPage_title_edit : l.configPage_title_create),
        actions: [
          GuideButton(onPressed: () => showProjectGuide(context)),
          const SizedBox(width: 4),
        ],
      ),
      body: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.enter, control: true): submit, const SingleActivator(LogicalKeyboardKey.enter, meta: true): submit},
        child: FocusScope(
          autofocus: true,
          child: state.isEditing
              ? _editLayout(context, state, sections, titles)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!ref.watch(firstStepsProvider).contains(FirstStep.tipProject))
                      FirstUseBanner(
                        key: const Key('project-first-tip'),
                        message: l.tip_project,
                        openLabel: l.guide_open,
                        closeTooltip: l.common_close,
                        onOpen: () {
                          ref.read(firstStepsProvider.notifier).mark(FirstStep.tipProject);
                          showProjectGuide(context);
                        },
                        onClose: () => ref.read(firstStepsProvider.notifier).mark(FirstStep.tipProject),
                      ),
                    Expanded(child: _createLayout(context, state, sections, titles)),
                  ],
                ),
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
          child: _centered(
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: _quick != null && _step == last
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _QuickStartSummary(added: _quick!.added, classes: _quick!.classes),
                        const SizedBox(height: 16),
                        sections[_step],
                      ],
                    )
                  : sections[_step],
            ),
          ),
        ),
        const Divider(height: 1),
        _bottomBar(
          Row(
            children: [
              if (_step > 0)
                OutlinedButton.icon(onPressed: () => setState(() => _step--), icon: const Icon(LucideIcons.chevronLeft), label: Text(l.common_back)),
              const SizedBox(width: 12),
              Expanded(
                child: _step == last && state.project.classes.isEmpty
                    ? Text(
                        l.configPage_needClass,
                        key: const Key('config-need-class'),
                        textAlign: TextAlign.end,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(width: 12),
              _withShortcutTip(
                context,
                _step < last
                    ? FilledButton.icon(
                        key: const Key('config-next'),
                        onPressed: () => _next(state),
                        icon: const Icon(LucideIcons.chevronRight),
                        iconAlignment: IconAlignment.end,
                        label: Text(l.navigation_next),
                      )
                    : FilledButton.icon(
                        key: const Key('config-create'),
                        onPressed: state.isBusy || state.project.classes.isEmpty ? null : () => _confirm(true),
                        icon: const Icon(LucideIcons.check),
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
                icon: const Icon(LucideIcons.check),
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
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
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
                        child: i < current ? const Icon(LucideIcons.check, size: 16) : Text('${i + 1}', style: const TextStyle(fontSize: 13)),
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

/// 바로 시작으로 채운 내용과 다음에 할 일.
class _QuickStartSummary extends StatelessWidget {
  final int added;
  final int classes;
  const _QuickStartSummary({required this.added, required this.classes});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      key: const Key('quick-start-summary'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: scheme.primaryContainer.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.circleCheck, size: 20, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              classes > 0 ? l.quick_ready(added, classes) : l.quick_readyNoClass(added),
              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

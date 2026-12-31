// lib/src/features/label/presentation/pages/sub_pages/text_span_labeling_page.dart
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../application/view_models/text_span_labeling_view_model.dart';
import '../../widgets/mark_tag_strip.dart';
import '../../widgets/quick_menu.dart';
import '../../widgets/segmentation_grid.dart' show segmentationColorFor;
import '../../widgets/shortcut_help_dialog.dart';
import '../../widgets/viewers/text_viewer.dart';
import 'base_labeling_page.dart';

import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 텍스트 구간(개체명) 라벨링.
/// 본문에서 글자를 끌어 고른 뒤 클래스 칩(또는 숫자 키·Enter)으로 구간을 만듭니다.
/// 구간을 누르면 골라지고, 다른 클래스를 누르면 바뀌며, Delete로 지웁니다.
class TextSpanLabelingPage extends BaseLabelingPage<TextSpanLabelingViewModel> {
  const TextSpanLabelingPage({super.key, required super.viewModel});

  @override
  bool get zoomable => false;

  Color _colorOf(TextSpanLabelingViewModel vm, String cls) {
    final i = vm.project.classes.indexOf(cls);
    return i < 0 ? Colors.grey : segmentationColorFor(i);
  }

  @override
  Widget buildViewer(BuildContext context, TextSpanLabelingViewModel vm) {
    if (vm.isRenderPending) return const Center(child: CircularProgressIndicator());
    if (!vm.hasText) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(context.l10n.textSpan_notText, textAlign: TextAlign.center),
        ),
      );
    }
    final style = textPageStyle(context);
    final text = vm.text;
    final children = <InlineSpan>[];
    var at = 0;
    final selected = vm.selectedSpan;
    for (var i = 0; i < vm.spans.length; i++) {
      final s = vm.spans[i];
      if (s.start < at || s.end > text.length) continue; // 깨진 구간은 건너뜀
      if (s.start > at) children.add(TextSpan(text: text.substring(at, s.start)));
      final c = _colorOf(vm, s.classLabel);
      children.add(
        TextSpan(
          text: text.substring(s.start, s.end),
          style: TextStyle(
            backgroundColor: c.withValues(alpha: i == selected ? 0.5 : 0.22),
            decoration: TextDecoration.underline,
            decorationColor: c,
            decorationThickness: i == selected ? 3 : 2,
          ),
        ),
      );
      at = s.end;
    }
    if (at < text.length) children.add(TextSpan(text: text.substring(at)));

    final l = context.l10n;
    return _AppContextMenu(
      child: TextPage(
        key: ValueKey('text-${vm.currentIndex}'),
        child: SelectableText.rich(
          key: const Key('text-span-body'),
          TextSpan(style: style, children: children),
          // 오른쪽 클릭(데스크톱)·선택 툴바(모바일)에 클래스 붙이기·구간 지우기를 함께 보여 줍니다.
          contextMenuBuilder: (menuContext, state) {
            final sel = state.textEditingValue.selection;
            final hasRange = sel.isValid && !sel.isCollapsed;
            void run(VoidCallback f) {
              state.hideToolbar();
              f();
            }

            final spanIndex = vm.selectedSpan;
            return AdaptiveTextSelectionToolbar.buttonItems(
              anchors: state.contextMenuAnchors,
              buttonItems: [
                if (hasRange)
                  for (final c in vm.project.classes)
                    ContextMenuButtonItem(
                      label: l.textSpan_tagAs(c),
                      onPressed: () => run(() {
                        vm.setSelection(sel.start, sel.end);
                        vm.tagSelection(c);
                      }),
                    ),
                if (!hasRange && spanIndex != null) ContextMenuButtonItem(label: l.textSpan_delete, onPressed: () => run(() => vm.deleteSpan(spanIndex))),
                ...state.contextMenuButtonItems,
              ],
            );
          },
          onSelectionChanged: (sel, cause) {
            if (!sel.isValid) return;
            if (sel.isCollapsed) {
              // 누르기 = 그 자리의 구간 고르기
              if (cause == SelectionChangedCause.tap) {
                vm.setSelection(0, 0);
                vm.selectSpan(vm.spanAt(sel.baseOffset));
              }
              return;
            }
            vm.setSelection(sel.start, sel.end);
          },
        ),
      ),
    );
  }

  @override
  Widget buildModeSpecificUI(BuildContext context, TextSpanLabelingViewModel vm, {required bool wide}) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final classes = vm.project.classes;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    final compact = MediaQuery.sizeOf(context).width < kLabelingCompactLayout;
    final chips = ChipStrip(
      wrap: !compact,
      children: [
        for (var i = 0; i < classes.length; i++)
          ChoiceChip(
            key: ValueKey('span-class-$i'),
            avatar: CircleAvatar(backgroundColor: segmentationColorFor(i)),
            label: Text(i < 9 ? '${i + 1}. ${classes[i]}' : classes[i]),
            selected: vm.selectedClass == classes[i],
            onSelected: (_) => vm.tagSelection(classes[i]),
          ),
      ],
    );

    final spans = vm.spans;
    final tools = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.center,
      spacing: 4,
      children: [
        if (!wide)
          ObjectListButton(
            label: l.canvas_objects,
            count: spans.length,
            onPressed: () => showObjectListSheet(context, listenable: vm, title: l.textSpan_count(vm.spans.length), build: (c) => _spanList(c, vm)),
          ),
        IconButton(tooltip: l.segmentation_undo, icon: const Icon(LucideIcons.undo2), onPressed: vm.canUndo ? vm.undo : null),
        IconButton(tooltip: l.segmentation_redo, icon: const Icon(LucideIcons.redo2), onPressed: vm.canRedo ? vm.redo : null),
        OutlinedButton.icon(
          icon: const Icon(LucideIcons.brushCleaning),
          label: Text(l.textSpan_clear),
          onPressed: spans.isEmpty ? null : () => _confirmClear(context, vm),
          style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: wide ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        chips,
        MarkTagStrip(vm: vm, wide: wide),
        const SizedBox(height: 8),
        Text(isTouchPlatform(context) ? l.textSpan_inputHintTouch : l.textSpan_hint, style: muted, textAlign: wide ? TextAlign.start : TextAlign.center),
        if (wide) ...[const SizedBox(height: 16), Text(l.textSpan_count(spans.length), style: theme.textTheme.titleSmall), _spanList(context, vm)],
        const SizedBox(height: 8),
        tools,
      ],
    );
  }

  Widget _spanList(BuildContext context, TextSpanLabelingViewModel vm) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final spans = vm.spans;
    return Column(
      children: [
        for (var i = 0; i < spans.length; i++)
          ListTile(
            key: ValueKey('span-row-$i'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            selected: vm.selectedSpan == i,
            leading: CircleAvatar(radius: 5, backgroundColor: _colorOf(vm, spans[i].classLabel)),
            title: Text('“${spans[i].text}”', maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(spans[i].classLabel),
            onTap: () => vm.selectSpan(i),
            trailing: IconButton(
              tooltip: l.textSpan_delete,
              icon: Icon(LucideIcons.x, size: 18, color: theme.colorScheme.error),
              onPressed: () => vm.deleteSpan(i),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context, TextSpanLabelingViewModel vm) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AppDialog(
        content: Text(l.textSpan_clearConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.common_cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.textSpan_clear),
          ),
        ],
      ),
    );
    if (ok == true) await vm.clearSpans();
  }

  /// 숫자 키: 고른 글자(또는 고른 구간)에 그 클래스를 붙임. 고른 것이 없으면 클래스만 바꿈.
  @override
  void handleNumericKeyInput(TextSpanLabelingViewModel vm, int index) {
    if (index >= 0 && index < vm.project.classes.length) vm.tagSelection(vm.project.classes[index]);
  }

  /// Enter: 선택한 클래스로 구간 만들기, Delete/Backspace: 고른 구간 지우기, Esc: 고르기 해제, Ctrl(⌘)+Z/Y
  @override
  bool handleExtraKey(BuildContext context, KeyDownEvent event, TextSpanLabelingViewModel vm) {
    final key = event.logicalKey;
    final kb = HardwareKeyboard.instance;
    final mod = kb.isControlPressed || kb.isMetaPressed;
    if (mod && key == LogicalKeyboardKey.keyZ) {
      kb.isShiftPressed ? vm.redo() : vm.undo();
      return true;
    }
    if (mod && key == LogicalKeyboardKey.keyY) {
      vm.redo();
      return true;
    }
    if (mod) return false;
    if ((key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) && vm.selection != null) {
      vm.tagSelection();
      return true;
    }
    if ((key == LogicalKeyboardKey.delete || key == LogicalKeyboardKey.backspace) && vm.selectedSpan != null) {
      vm.deleteSelectedSpan();
      return true;
    }
    if (key == LogicalKeyboardKey.escape && vm.selectedSpan != null) {
      vm.selectSpan(null);
      return true;
    }
    return false;
  }

  @override
  List<ShortcutEntry> extraShortcuts(AppLocalizations loc) => [
    (['1-9', 'Enter'], loc.shortcut_tagSpan),
    (['Del'], loc.textSpan_delete),
    (['Ctrl+Z', 'Ctrl+Y'], loc.shortcut_undoRedo),
  ];
}

/// 웹: 브라우저 기본 메뉴 대신 앱의 선택 메뉴(클래스 붙이기)를 쓰도록, 이 화면에 있는 동안만 브라우저 메뉴를 끕니다.
class _AppContextMenu extends StatefulWidget {
  final Widget child;
  const _AppContextMenu({required this.child});

  @override
  State<_AppContextMenu> createState() => _AppContextMenuState();
}

class _AppContextMenuState extends State<_AppContextMenu> {
  @override
  void initState() {
    super.initState();
    if (kIsWeb) BrowserContextMenu.disableContextMenu();
  }

  @override
  void dispose() {
    if (kIsWeb) BrowserContextMenu.enableContextMenu();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

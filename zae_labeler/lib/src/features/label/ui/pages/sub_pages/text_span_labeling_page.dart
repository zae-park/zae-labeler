// lib/src/features/label/ui/pages/sub_pages/text_span_labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:zae_labeler/common/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';

import '../../../view_models/text_span_labeling_view_model.dart';
import '../../widgets/segmentation_grid.dart' show segmentationColorFor;
import '../../widgets/shortcut_help_dialog.dart';
import '../../widgets/viewers/text_viewer.dart';
import 'base_labeling_page.dart';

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

    return TextPage(
      key: ValueKey('text-${vm.currentIndex}'),
      child: SelectableText.rich(
        key: const Key('text-span-body'),
        TextSpan(style: style, children: children),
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
    );
  }

  @override
  Widget buildModeSpecificUI(BuildContext context, TextSpanLabelingViewModel vm, {required bool wide}) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final classes = vm.project.classes;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    final chips = Wrap(
      spacing: 8,
      runSpacing: 8,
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
    final list = Column(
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
              icon: Icon(Icons.close, size: 18, color: theme.colorScheme.error),
              onPressed: () => vm.deleteSpan(i),
            ),
          ),
      ],
    );

    final tools = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        IconButton(tooltip: l.segmentation_undo, icon: const Icon(Icons.undo), onPressed: vm.canUndo ? vm.undo : null),
        IconButton(tooltip: l.segmentation_redo, icon: const Icon(Icons.redo), onPressed: vm.canRedo ? vm.redo : null),
        OutlinedButton.icon(
          icon: const Icon(Icons.delete_sweep_outlined),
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
        const SizedBox(height: 8),
        Text(l.textSpan_hint, style: muted, textAlign: wide ? TextAlign.start : TextAlign.center),
        if (wide) ...[const SizedBox(height: 16), Text(l.textSpan_count(spans.length), style: theme.textTheme.titleSmall), list],
        const SizedBox(height: 8),
        tools,
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context, TextSpanLabelingViewModel vm) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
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

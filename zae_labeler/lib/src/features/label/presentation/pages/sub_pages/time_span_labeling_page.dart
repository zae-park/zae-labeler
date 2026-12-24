// lib/src/features/label/presentation/pages/sub_pages/time_span_labeling_page.dart
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';

import '../../../application/view_models/time_span_labeling_view_model.dart';
import '../../widgets/mark_tag_strip.dart';
import '../../widgets/quick_menu.dart';
import '../../widgets/segmentation_grid.dart' show segmentationColorFor;
import '../../widgets/shortcut_help_dialog.dart';
import 'base_labeling_page.dart';

/// 시계열 구간 라벨링.
/// 그래프를 가로로 끌면 고른 클래스로 구간이 생기고, 구간을 누르면 골라집니다.
/// 고른 구간에서 다른 클래스를 누르면 바뀌고, Delete로 지웁니다.
class TimeSpanLabelingPage extends BaseLabelingPage<TimeSpanLabelingViewModel> {
  const TimeSpanLabelingPage({super.key, required super.viewModel});

  @override
  bool get zoomable => false;

  static Color colorOf(List<String> classes, String cls) {
    final i = classes.indexOf(cls);
    return i < 0 ? Colors.grey : segmentationColorFor(i);
  }

  @override
  Widget buildViewer(BuildContext context, TimeSpanLabelingViewModel vm) {
    if (vm.isRenderPending) return const Center(child: CircularProgressIndicator());
    if (!vm.hasSeries) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(context.l10n.timeSpan_notSeries, textAlign: TextAlign.center),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: TimeSpanChart(key: ValueKey('series-${vm.currentIndex}'), vm: vm),
    );
  }

  @override
  Widget buildModeSpecificUI(BuildContext context, TimeSpanLabelingViewModel vm, {required bool wide}) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final classes = vm.project.classes;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final compact = MediaQuery.sizeOf(context).width < kLabelingCompactLayout;

    final selected = vm.selectedSpan;
    final current = selected != null ? vm.spans[selected].classLabel : vm.selectedClass;
    final chips = ChipStrip(
      wrap: !compact,
      children: [
        for (var i = 0; i < classes.length; i++)
          ChoiceChip(
            key: ValueKey('time-class-$i'),
            avatar: CircleAvatar(backgroundColor: segmentationColorFor(i)),
            label: Text(i < 9 ? '${i + 1}. ${classes[i]}' : classes[i]),
            selected: current == classes[i],
            onSelected: (_) => vm.pickClass(classes[i]),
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
            onPressed: () => showObjectListSheet(context, listenable: vm, title: l.timeSpan_count(vm.spans.length), build: (c) => _spanList(c, vm)),
          ),
        IconButton(tooltip: l.segmentation_undo, icon: const Icon(Icons.undo_rounded), onPressed: vm.canUndo ? vm.undo : null),
        IconButton(tooltip: l.segmentation_redo, icon: const Icon(Icons.redo_rounded), onPressed: vm.canRedo ? vm.redo : null),
        OutlinedButton.icon(
          icon: const Icon(Icons.delete_sweep_outlined),
          label: Text(l.timeSpan_clear),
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
        Text(isTouchPlatform(context) ? l.timeSpan_inputHintTouch : l.timeSpan_hint, style: muted, textAlign: wide ? TextAlign.start : TextAlign.center),
        if (vm.hasSeries) Text(l.timeSpan_samples(vm.series.length), style: muted, textAlign: wide ? TextAlign.start : TextAlign.center),
        if (wide) ...[const SizedBox(height: 16), Text(l.timeSpan_count(spans.length), style: theme.textTheme.titleSmall), _spanList(context, vm)],
        const SizedBox(height: 8),
        tools,
      ],
    );
  }

  Widget _spanList(BuildContext context, TimeSpanLabelingViewModel vm) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final spans = vm.spans;
    return Column(
      children: [
        for (var i = 0; i < spans.length; i++)
          ListTile(
            key: ValueKey('time-row-$i'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            selected: vm.selectedSpan == i,
            leading: CircleAvatar(radius: 5, backgroundColor: colorOf(vm.project.classes, spans[i].classLabel)),
            title: Text('${spans[i].start} – ${spans[i].end - 1}'),
            subtitle: Text(spans[i].classLabel),
            onTap: () => vm.selectSpan(i),
            trailing: IconButton(
              tooltip: l.timeSpan_delete,
              icon: Icon(Icons.close_rounded, size: 18, color: theme.colorScheme.error),
              onPressed: () => vm.deleteSpan(i),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context, TimeSpanLabelingViewModel vm) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(l.timeSpan_clearConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.common_cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.timeSpan_clear),
          ),
        ],
      ),
    );
    if (ok == true) await vm.clearSpans();
  }

  /// 숫자 키: 클래스 고르기(고른 구간이 있으면 그 구간의 클래스를 바꿈).
  @override
  void handleNumericKeyInput(TimeSpanLabelingViewModel vm, int index) {
    if (index >= 0 && index < vm.project.classes.length) vm.pickClass(vm.project.classes[index]);
  }

  /// Delete/Backspace: 고른 구간 지우기, Esc: 고르기 해제, Ctrl(⌘)+Z/Y
  @override
  bool handleExtraKey(BuildContext context, KeyDownEvent event, TimeSpanLabelingViewModel vm) {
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
    (['1-9'], loc.shortcut_selectClass),
    (['Del'], loc.timeSpan_delete),
    (['Ctrl+Z', 'Ctrl+Y'], loc.shortcut_undoRedo),
  ];
}

/// 시계열 그래프 + 구간 표시 + 끌어서 구간 만들기.
class TimeSpanChart extends StatefulWidget {
  final TimeSpanLabelingViewModel vm;
  const TimeSpanChart({super.key, required this.vm});

  @override
  State<TimeSpanChart> createState() => _TimeSpanChartState();
}

class _TimeSpanChartState extends State<TimeSpanChart> {
  int? _downAt;
  int? _dragFrom;
  int? _dragTo;

  int _indexAt(double x, double width) {
    final n = widget.vm.series.length;
    if (n <= 1 || width <= 0) return 0;
    return (x / width * n).floor().clamp(0, n - 1);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        return GestureDetector(
          key: const Key('time-span-chart'),
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => vm.selectSpan(vm.spanAt(_indexAt(d.localPosition.dx, w))),
          // 시작점은 손가락이 닿은 곳(끌기로 인식되기까지 움직인 거리는 빼지 않음)
          onHorizontalDragDown: (d) => _downAt = _indexAt(d.localPosition.dx, w),
          onHorizontalDragStart: (d) => setState(() {
            _dragFrom = _downAt ?? _indexAt(d.localPosition.dx, w);
            _dragTo = _indexAt(d.localPosition.dx, w);
          }),
          onHorizontalDragUpdate: (d) => setState(() => _dragTo = _indexAt(d.localPosition.dx, w)),
          onHorizontalDragEnd: (_) {
            final a = _dragFrom, b = _dragTo;
            setState(() => _dragFrom = _dragTo = null);
            if (a != null && b != null) vm.addSpan(a, b);
          },
          onHorizontalDragCancel: () => setState(() => _dragFrom = _dragTo = null),
          child: CustomPaint(
            size: Size(w, c.maxHeight.isFinite ? c.maxHeight : 240),
            painter: _SeriesPainter(
              series: vm.series,
              spans: vm.spans,
              classes: vm.project.classes,
              selected: vm.selectedSpan,
              drag: _dragFrom == null ? null : (math.min(_dragFrom!, _dragTo!), math.max(_dragFrom!, _dragTo!) + 1),
              dragColor: TimeSpanLabelingPage.colorOf(vm.project.classes, vm.selectedClass ?? ''),
              line: scheme.primary,
              grid: scheme.outlineVariant,
            ),
          ),
        );
      },
    );
  }
}

class _SeriesPainter extends CustomPainter {
  final List<double> series;
  final List<TimeSpan> spans;
  final List<String> classes;
  final int? selected;
  final (int, int)? drag;
  final Color dragColor;
  final Color line;
  final Color grid;

  _SeriesPainter({
    required this.series,
    required this.spans,
    required this.classes,
    required this.selected,
    required this.drag,
    required this.dragColor,
    required this.line,
    required this.grid,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final n = series.length;
    if (n == 0) return;
    double x(num i) => i / n * size.width;

    // 구간 배경
    for (var i = 0; i < spans.length; i++) {
      final s = spans[i];
      final c = TimeSpanLabelingPage.colorOf(classes, s.classLabel);
      final r = Rect.fromLTRB(x(s.start), 0, x(s.end), size.height);
      canvas.drawRect(r, Paint()..color = c.withValues(alpha: i == selected ? 0.42 : 0.2));
      canvas.drawRect(Rect.fromLTRB(r.left, size.height - 4, r.right, size.height), Paint()..color = c);
      if (i == selected) {
        canvas.drawRect(
          r.deflate(1),
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
    if (drag case (final a, final b)) {
      canvas.drawRect(Rect.fromLTRB(x(a), 0, x(b), size.height), Paint()..color = dragColor.withValues(alpha: 0.3));
    }

    // 값 범위
    var lo = double.infinity, hi = -double.infinity;
    for (final v in series) {
      if (!v.isFinite) continue;
      lo = math.min(lo, v);
      hi = math.max(hi, v);
    }
    if (!lo.isFinite) return;
    if (hi == lo) {
      hi += 1;
      lo -= 1;
    }
    final pad = (hi - lo) * 0.08;
    lo -= pad;
    hi += pad;
    double y(double v) => size.height - (v - lo) / (hi - lo) * size.height;

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 0.8;
    for (var k = 1; k < 4; k++) {
      final gy = size.height * k / 4;
      canvas.drawLine(Offset(0, gy), Offset(size.width, gy), gridPaint);
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = grid
        ..style = PaintingStyle.stroke,
    );

    // 선: 픽셀보다 샘플이 많으면 열마다 최소·최대만 그림
    final path = Path();
    final cols = size.width.floor().clamp(1, 1 << 20);
    if (n <= cols * 2) {
      var started = false;
      for (var i = 0; i < n; i++) {
        final v = series[i];
        if (!v.isFinite) continue;
        final p = Offset(x(i + 0.5), y(v));
        started ? path.lineTo(p.dx, p.dy) : path.moveTo(p.dx, p.dy);
        started = true;
      }
    } else {
      var started = false;
      for (var col = 0; col < cols; col++) {
        final from = col * n ~/ cols, to = math.max(from + 1, (col + 1) * n ~/ cols);
        var mn = double.infinity, mx = -double.infinity;
        for (var i = from; i < to; i++) {
          final v = series[i];
          if (!v.isFinite) continue;
          mn = math.min(mn, v);
          mx = math.max(mx, v);
        }
        if (!mn.isFinite) continue;
        final px = col + 0.5;
        started ? path.lineTo(px, y(mn)) : path.moveTo(px, y(mn));
        path.lineTo(px, y(mx));
        started = true;
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SeriesPainter old) =>
      old.series != series || old.spans != spans || old.selected != selected || old.drag != drag || old.dragColor != dragColor || old.line != line;
}

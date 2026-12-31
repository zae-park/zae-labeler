// lib/src/features/label/presentation/pages/sub_pages/time_span_labeling_page.dart
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/models/data/series_report.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';

import '../../../application/view_models/time_span_labeling_view_model.dart';
import '../../widgets/mark_tag_strip.dart';
import '../../widgets/quick_menu.dart';
import '../../widgets/segmentation_grid.dart' show segmentationColorFor;
import '../../widgets/shortcut_help_dialog.dart';
import 'base_labeling_page.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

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
        IconButton(tooltip: l.segmentation_undo, icon: const Icon(LucideIcons.undo2), onPressed: vm.canUndo ? vm.undo : null),
        IconButton(tooltip: l.segmentation_redo, icon: const Icon(LucideIcons.redo2), onPressed: vm.canRedo ? vm.redo : null),
        OutlinedButton.icon(
          icon: const Icon(LucideIcons.brushCleaning),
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
        if (vm.hasSeries)
          Text(
            '${l.timeSpan_samples(vm.series.length)} · ${isTouchPlatform(context) ? l.timeSpan_zoomHintTouch : l.timeSpan_zoomHintDesktop}',
            style: muted,
            textAlign: wide ? TextAlign.start : TextAlign.center,
          ),
        if (vm.seriesReport case final r? when r.hasNotice) _FormatNotice(report: r, wide: wide),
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
              icon: Icon(LucideIcons.x, size: 18, color: theme.colorScheme.error),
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
      builder: (c) => AppDialog(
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
    (['⇕'], loc.shortcut_zoom),
    (['Ctrl+Z', 'Ctrl+Y'], loc.shortcut_undoRedo),
  ];
}

/// 시계열 그래프 + 구간 표시 + 끌어서 구간 만들기 + 가로 확대·이동.
///
/// - 한 손가락·마우스 왼쪽 끌기: 구간 만들기, 누르기: 구간 고르기
/// - 휠: 커서 위치를 고정한 채 확대·축소, Shift+휠·가로 스크롤·휠 누른 채 끌기: 좌우 이동
/// - 트랙패드 오므리기·두 손가락(터치): 확대·이동
/// - 확대하면 아래에 전체 그래프 띠가 나와 끌어서 보는 위치를 옮깁니다.
class TimeSpanChart extends StatefulWidget {
  final TimeSpanLabelingViewModel vm;
  const TimeSpanChart({super.key, required this.vm});

  /// 가장 크게 확대했을 때 화면에 보이는 샘플 수.
  static const minVisibleSamples = 20;

  @override
  State<TimeSpanChart> createState() => TimeSpanChartState();
}

class TimeSpanChartState extends State<TimeSpanChart> {
  int? _downAt;
  int? _dragFrom;
  int? _dragTo;

  /// 보이는 범위: [viewStart, viewStart + viewLength) (샘플 단위, 소수 허용)
  double viewStart = 0;
  double? _viewLength;
  double _width = 1;

  final Map<int, double> _touches = {};
  ({double start, double length, double center, double distance})? _pinch;
  int? _middle;
  double? _middleLast;
  ({double start, double length, double focal})? _panZoomStart;

  int get _n => widget.vm.series.length;
  double get viewLength => _viewLength ?? _n.toDouble();
  bool get zoomed => viewLength < _n - 0.5;
  double get _minLength => math.min(_n.toDouble(), TimeSpanChart.minVisibleSamples.toDouble());

  void _setView(double start, double length) {
    final n = _n.toDouble();
    final len = length.clamp(_minLength, n);
    setState(() {
      _viewLength = len >= n ? null : len;
      viewStart = len >= n ? 0 : start.clamp(0.0, n - len);
    });
  }

  /// 화면 x 위치의 샘플 위치(소수).
  double _posAt(double x) => viewStart + (x / _width).clamp(0.0, 1.0) * viewLength;
  int _indexAt(double x) => _n <= 1 ? 0 : _posAt(x).floor().clamp(0, _n - 1);

  /// 화면 x 위치([focal])의 샘플을 고정한 채 보이는 길이를 [factor]배로 바꿉니다(1보다 작으면 확대).
  void zoomBy(double factor, double focal) {
    final at = _posAt(focal);
    final len = (viewLength * factor).clamp(_minLength, _n.toDouble());
    _setView(at - focal / _width * len, len);
  }

  void zoomIn() => zoomBy(0.5, _width / 2);
  void zoomOut() => zoomBy(2, _width / 2);
  void fit() => _setView(0, _n.toDouble());

  /// 화면 픽셀만큼 좌우로 옮깁니다(양수 = 오른쪽 내용 보기).
  void _panPixels(double dx) => _setView(viewStart + dx / _width * viewLength, viewLength);

  void _onSignal(PointerSignalEvent e) {
    if (e is PointerScrollEvent) {
      GestureBinding.instance.pointerSignalResolver.register(e, (event) {
        final s = event as PointerScrollEvent;
        final shift = HardwareKeyboard.instance.isShiftPressed;
        final dx = s.scrollDelta.dx, dy = s.scrollDelta.dy;
        if (shift || dx.abs() > dy.abs()) {
          // Shift+휠은 브라우저에 따라 dy 또는 dx로 들어옵니다.
          _panPixels(dx != 0 ? dx : dy);
        } else if (dy != 0) {
          zoomBy(math.exp(dy * 0.0015), s.localPosition.dx);
        }
      });
    } else if (e is PointerScaleEvent) {
      GestureBinding.instance.pointerSignalResolver.register(e, (event) => zoomBy(1 / (event as PointerScaleEvent).scale, event.localPosition.dx));
    }
  }

  void _cancelDrag() {
    if (_dragFrom != null || _downAt != null) setState(() => _dragFrom = _dragTo = _downAt = null);
  }

  void _onDown(PointerDownEvent e) {
    if (e.kind == PointerDeviceKind.touch) {
      _touches[e.pointer] = e.localPosition.dx;
      if (_touches.length == 2) {
        _cancelDrag();
        final xs = _touches.values.toList();
        _pinch = (start: viewStart, length: viewLength, center: (xs[0] + xs[1]) / 2, distance: math.max(1, (xs[0] - xs[1]).abs()));
      }
    } else if (e.kind == PointerDeviceKind.mouse && e.buttons & kMiddleMouseButton != 0) {
      _middle = e.pointer;
      _middleLast = e.localPosition.dx;
    }
  }

  void _onMove(PointerMoveEvent e) {
    if (_touches.containsKey(e.pointer)) {
      _touches[e.pointer] = e.localPosition.dx;
      final p = _pinch;
      if (p != null && _touches.length >= 2) {
        final xs = _touches.values.take(2).toList();
        final center = (xs[0] + xs[1]) / 2, distance = math.max(1.0, (xs[0] - xs[1]).abs());
        final len = (p.length * p.distance / distance).clamp(_minLength, _n.toDouble());
        final at = p.start + p.center / _width * p.length; // 처음 두 손가락 가운데에 있던 샘플
        _setView(at - center / _width * len, len);
      }
    } else if (e.pointer == _middle) {
      final last = _middleLast!;
      _middleLast = e.localPosition.dx;
      _panPixels(last - e.localPosition.dx);
    }
  }

  void _onUp(PointerEvent e) {
    _touches.remove(e.pointer);
    if (_touches.length < 2) _pinch = null;
    if (e.pointer == _middle) _middle = _middleLast = null;
  }

  bool get _gestureBusy => _pinch != null || _touches.length >= 2;

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final selectedColor = TimeSpanLabelingPage.colorOf(vm.project.classes, vm.selectedClass ?? '');
    return LayoutBuilder(
      builder: (context, c) {
        _width = math.max(1, c.maxWidth);
        final w = _width;
        final total = c.maxHeight.isFinite ? c.maxHeight : 280.0;
        const overviewH = 28.0;
        final chartH = zoomed ? math.max(80.0, total - overviewH - 6) : total;
        final chart = Listener(
          onPointerSignal: _onSignal,
          onPointerDown: _onDown,
          onPointerMove: _onMove,
          onPointerUp: _onUp,
          onPointerCancel: _onUp,
          onPointerPanZoomStart: (e) => _panZoomStart = (start: viewStart, length: viewLength, focal: e.localPosition.dx),
          onPointerPanZoomUpdate: (e) {
            final s = _panZoomStart;
            if (s == null) return;
            final len = (s.length / e.scale).clamp(_minLength, _n.toDouble());
            final at = s.start + s.focal / w * s.length;
            _setView(at - (s.focal + e.pan.dx) / w * len, len);
          },
          onPointerPanZoomEnd: (_) => _panZoomStart = null,
          child: GestureDetector(
            key: const Key('time-span-chart'),
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => vm.selectSpan(vm.spanAt(_indexAt(d.localPosition.dx))),
            // 시작점은 손가락이 닿은 곳(끌기로 인식되기까지 움직인 거리는 빼지 않음)
            onHorizontalDragDown: (d) => _downAt = _indexAt(d.localPosition.dx),
            onHorizontalDragStart: (d) {
              if (_gestureBusy) return;
              setState(() {
                _dragFrom = _downAt ?? _indexAt(d.localPosition.dx);
                _dragTo = _indexAt(d.localPosition.dx);
              });
            },
            onHorizontalDragUpdate: (d) {
              if (_gestureBusy) return _cancelDrag();
              if (_dragFrom != null) setState(() => _dragTo = _indexAt(d.localPosition.dx));
            },
            onHorizontalDragEnd: (_) {
              final a = _dragFrom, b = _dragTo;
              setState(() => _dragFrom = _dragTo = _downAt = null);
              if (a != null && b != null) vm.addSpan(a, b);
            },
            onHorizontalDragCancel: _cancelDrag,
            child: CustomPaint(
              size: Size(w, chartH),
              painter: _SeriesPainter(
                series: vm.series,
                spans: vm.spans,
                classes: vm.project.classes,
                selected: vm.selectedSpan,
                drag: _dragFrom == null ? null : (math.min(_dragFrom!, _dragTo!), math.max(_dragFrom!, _dragTo!) + 1),
                dragColor: selectedColor,
                line: scheme.primary,
                grid: scheme.outlineVariant,
                viewStart: viewStart,
                viewLength: viewLength,
              ),
            ),
          ),
        );
        final buttons = Positioned(
          top: 4,
          right: 4,
          child: Material(
            color: scheme.surfaceContainerHigh.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: const Key('time-zoom-out'),
                  visualDensity: VisualDensity.compact,
                  tooltip: l.timeSpan_zoomOut,
                  icon: const Icon(LucideIcons.zoomOut, size: 20),
                  onPressed: zoomed ? zoomOut : null,
                ),
                IconButton(
                  key: const Key('time-zoom-in'),
                  visualDensity: VisualDensity.compact,
                  tooltip: l.timeSpan_zoomIn,
                  icon: const Icon(LucideIcons.zoomIn, size: 20),
                  onPressed: viewLength > _minLength + 0.5 ? zoomIn : null,
                ),
                IconButton(
                  key: const Key('time-zoom-fit'),
                  visualDensity: VisualDensity.compact,
                  tooltip: l.timeSpan_zoomFit,
                  icon: const Icon(LucideIcons.maximize, size: 20),
                  onPressed: zoomed ? fit : null,
                ),
              ],
            ),
          ),
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: chartH,
              child: Stack(children: [chart, buttons]),
            ),
            if (zoomed) ...[
              const SizedBox(height: 6),
              _Overview(
                key: const Key('time-overview'),
                height: overviewH,
                label: l.timeSpan_overview,
                series: vm.series,
                spans: vm.spans,
                classes: vm.project.classes,
                viewStart: viewStart,
                viewLength: viewLength,
                line: scheme.onSurfaceVariant,
                window: scheme.primary,
                grid: scheme.outlineVariant,
                onMoveTo: (center) => _setView(center - viewLength / 2, viewLength),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// 확대했을 때 보이는 전체 그래프 띠. 보이는 범위를 상자로 표시하고, 누르거나 끌면 그 위치로 옮깁니다.
/// CSV 형식 알림: 어느 열을 그렸는지, 건너뛴 칸·칸 수가 다른 줄.
class _FormatNotice extends StatelessWidget {
  final SeriesReport report;
  final bool wide;
  const _FormatNotice({required this.report, required this.wide});

  static String text(AppLocalizations l, SeriesReport r) {
    final parts = <String>[
      if (r.columns > 1 && r.usedColumn != null)
        l.timeSpan_formatColumn((r.usedColumnName?.isNotEmpty ?? false) ? "'${r.usedColumnName}'" : l.timeSpan_columnNth(r.usedColumn! + 1), r.columns),
      if (r.skippedIndexColumn != null) l.timeSpan_formatIndex,
      if (r.skippedCells > 0) l.timeSpan_formatSkipped(r.skippedCells),
      if (r.raggedRows > 0) l.timeSpan_formatRagged(r.raggedRows),
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.tertiary;
    return Padding(
      key: const Key('series-format-notice'),
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.info, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(text(context.l10n, report), style: theme.textTheme.bodySmall?.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  final double height;
  final String label;
  final List<double> series;
  final List<TimeSpan> spans;
  final List<String> classes;
  final double viewStart, viewLength;
  final Color line, window, grid;
  final ValueChanged<double> onMoveTo;

  const _Overview({
    super.key,
    required this.height,
    required this.label,
    required this.series,
    required this.spans,
    required this.classes,
    required this.viewStart,
    required this.viewLength,
    required this.line,
    required this.window,
    required this.grid,
    required this.onMoveTo,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final w = math.max(1.0, c.maxWidth);
      void move(Offset p) => onMoveTo((p.dx / w).clamp(0.0, 1.0) * series.length);
      return Semantics(
        label: label,
        child: Tooltip(
          message: label,
          waitDuration: const Duration(milliseconds: 600),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => move(d.localPosition),
            onHorizontalDragUpdate: (d) => move(d.localPosition),
            child: CustomPaint(
              size: Size(w, height),
              painter: _SeriesPainter(
                series: series,
                spans: spans,
                classes: classes,
                selected: null,
                drag: null,
                dragColor: window,
                line: line,
                grid: grid,
                viewStart: 0,
                viewLength: series.length.toDouble(),
                compact: true,
                window: (viewStart, viewStart + viewLength),
                windowColor: window,
              ),
            ),
          ),
        ),
      );
    },
  );
}

final _rangeCache = Expando<(double, double)>('seriesRange');

(double, double) _rangeOf(List<double> series) {
  var lo = double.infinity, hi = -double.infinity;
  for (final v in series) {
    if (!v.isFinite) continue;
    if (v < lo) lo = v;
    if (v > hi) hi = v;
  }
  return (lo, hi);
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

  /// 보이는 범위(샘플 단위).
  final double viewStart, viewLength;

  /// 전체 그래프 띠: 격자·굵은 표시 없이 작게.
  final bool compact;

  /// 전체 그래프 띠에서 보이는 범위 상자.
  final (double, double)? window;
  final Color? windowColor;

  _SeriesPainter({
    required this.series,
    required this.spans,
    required this.classes,
    required this.selected,
    required this.drag,
    required this.dragColor,
    required this.line,
    required this.grid,
    required this.viewStart,
    required this.viewLength,
    this.compact = false,
    this.window,
    this.windowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final n = series.length;
    if (n == 0 || viewLength <= 0) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _paint(canvas, size, n);
    canvas.restore();
    if (window case (final a, final b)) {
      final r = Rect.fromLTRB(a / n * size.width, 0, b / n * size.width, size.height);
      final c = windowColor ?? line;
      canvas.drawRect(r, Paint()..color = c.withValues(alpha: 0.14));
      canvas.drawRRect(
        RRect.fromRectAndRadius(r.deflate(1), const Radius.circular(3)),
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  void _paint(Canvas canvas, Size size, int n) {
    double x(num i) => (i - viewStart) / viewLength * size.width;
    // 보이는 샘플(양 끝 한 개씩 더: 선이 화면 끝까지 이어지게)
    final first = math.max(0, viewStart.floor() - 1);
    final last = math.min(n, (viewStart + viewLength).ceil() + 1);

    // 구간 배경
    for (var i = 0; i < spans.length; i++) {
      final s = spans[i];
      final c = TimeSpanLabelingPage.colorOf(classes, s.classLabel);
      final r = Rect.fromLTRB(x(s.start), 0, x(s.end), size.height);
      canvas.drawRect(r, Paint()..color = c.withValues(alpha: i == selected ? 0.42 : 0.2));
      if (r.right < 0 || r.left > size.width) continue;
      canvas.drawRect(Rect.fromLTRB(r.left, size.height - (compact ? 3 : 4), r.right, size.height), Paint()..color = c);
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

    // 값 범위: 확대해도 세로 축은 전체 시계열 기준(위아래가 흔들리지 않게).
    // 끌기·확대 때마다 전체를 다시 훑지 않도록 시계열마다 한 번만 셉니다.
    var (lo, hi) = _rangeCache[series] ??= _rangeOf(series);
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
    for (var k = 1; k < (compact ? 1 : 4); k++) {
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
    final visible = last - first;
    if (visible <= cols * 2) {
      var started = false;
      for (var i = first; i < last; i++) {
        final v = series[i];
        if (!v.isFinite) continue;
        final p = Offset(x(i + 0.5), y(v));
        started ? path.lineTo(p.dx, p.dy) : path.moveTo(p.dx, p.dy);
        started = true;
      }
    } else {
      var started = false;
      for (var col = 0; col < cols; col++) {
        final from = (viewStart + col * viewLength / cols).floor().clamp(0, n - 1);
        final to = math.max(from + 1, (viewStart + (col + 1) * viewLength / cols).floor().clamp(0, n));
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
        ..strokeWidth = compact ? 1 : 1.6
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SeriesPainter old) =>
      old.series != series ||
      old.spans != spans ||
      old.selected != selected ||
      old.drag != drag ||
      old.dragColor != dragColor ||
      old.line != line ||
      old.viewStart != viewStart ||
      old.viewLength != viewLength ||
      old.window != window;
}

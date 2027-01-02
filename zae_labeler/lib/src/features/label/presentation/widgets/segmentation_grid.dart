// lib/src/features/label/presentation/widgets/segmentation_grid.dart
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/mask_tools.dart';

import '../../application/view_models/segmentation_labeling_view_model.dart';

/// 클래스 인덱스별 표시 색상 (index 0부터).
const List<Color> segmentationPalette = [
  Colors.red,
  Colors.blue,
  Colors.green,
  Colors.orange,
  Colors.purple,
  Colors.teal,
  Colors.pink,
  Colors.amber,
  Colors.indigo,
  Colors.brown,
];

Color segmentationColorFor(int classIndex) => segmentationPalette[classIndex % segmentationPalette.length];

/// 픽셀 마스크 그리드 오버레이.
/// - 주어진 영역 **전체**를 gridSize×gridSize 칸으로 나눕니다(칸은 직사각형일 수 있음).
///   이미지 위에 쓸 때는 이미지가 그려진 영역과 같은 크기로 배치해야 라벨이 이미지 좌표와 맞습니다.
/// - 드래그 동안 셀을 stroke에 모으고(즉시 표시), 손을 떼면 VM이 한 번 저장합니다.
/// - 마우스 위치에 원형 브러시 미리보기를 그립니다.
class SegmentationGrid extends StatefulWidget {
  final SegmentationLabelingViewModel viewModel;

  /// 아래에 깔린 이미지. 있으면 마스크 해상도로 줄여 채우기·엣지 따기에 씁니다.
  final ImageProvider? image;

  /// 빠른 도구 메뉴 열기(오른쪽 클릭, 터치 길게 누르기). 전역 좌표.
  final ValueChanged<Offset>? onQuickMenu;

  const SegmentationGrid({super.key, required this.viewModel, this.image, this.onQuickMenu});

  @override
  State<SegmentationGrid> createState() => _SegmentationGridState();
}

class _SegmentationGridState extends State<SegmentationGrid> {
  Offset? _hover;
  Object? _sampling;

  // 터치: 한 손가락은 그리기, 두 손가락이 되면(확대·이동) 그리던 획을 버리고 모두 뗄 때까지 무시.
  // 움직이지 않고 길게 누르면 빠른 메뉴.
  final Set<int> _touches = {};
  bool _multiTouch = false;
  Timer? _longPress;
  Offset _downAt = Offset.zero;
  (int, int)? _pendingTap; // 터치의 채우기·엣지 점은 손을 뗄 때 적용
  static const _longPressDelay = Duration(milliseconds: 450);
  static const _touchSlop = 10.0;

  @override
  void dispose() {
    _longPress?.cancel();
    super.dispose();
  }

  /// 이미지를 현재 해상도로 줄여 VM에 넣습니다(해상도·이미지가 바뀌면 다시).
  void _ensureSample(SegmentationLabelingViewModel vm) {
    final image = widget.image;
    if (image == null || vm.gridImage != null) return;
    final key = (image, vm.gridSize);
    if (_sampling == key) return;
    _sampling = key;
    final n = vm.gridSize;
    sampleGridImage(image, n).then((img) {
      if (!mounted || img == null || _sampling != key || vm.gridSize != n) return;
      vm.setGridImage(img);
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    _ensureSample(vm);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final n = vm.gridSize;
        final cell = Size(size.width / n, size.height / n);

        (int, int) cellAt(Offset p) => ((p.dx / cell.width).floor(), (p.dy / cell.height).floor());
        void paintAt(Offset p) {
          final (x, y) = cellAt(p);
          vm.paintTo(x, y);
        }

        final tool = vm.tool;
        final scheme = Theme.of(context).colorScheme;

        return SizedBox.fromSize(
          size: size,
          child: MouseRegion(
            cursor: tool == SegTool.brush
                ? SystemMouseCursors.precise
                : tool == SegTool.smart && vm.smartBusy
                ? SystemMouseCursors.progress
                : SystemMouseCursors.click,
            onHover: (e) {
              if (tool == SegTool.edge) {
                final (x, y) = cellAt(e.localPosition);
                vm.edgeHover(x, y);
              }
              setState(() => _hover = e.localPosition);
            },
            onExit: (_) => setState(() => _hover = null),
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) {
                final mouse = e.kind == PointerDeviceKind.mouse;
                if (mouse && e.buttons & kSecondaryMouseButton != 0) {
                  widget.onQuickMenu?.call(e.position);
                  return;
                }
                if (mouse && e.buttons & kPrimaryMouseButton == 0) return; // 가운데 버튼은 이동(ZoomPanCanvas)
                if (e.kind == PointerDeviceKind.touch) {
                  _touches.add(e.pointer);
                  if (_touches.length > 1) {
                    // 두 손가락: 확대·이동으로 전환
                    _multiTouch = true;
                    _longPress?.cancel();
                    _pendingTap = null;
                    vm.cancelStroke();
                    return;
                  }
                  _multiTouch = false;
                  _downAt = e.position;
                  _longPress?.cancel();
                  _longPress = Timer(_longPressDelay, () {
                    if (!mounted || _multiTouch || !_touches.contains(e.pointer)) return;
                    _pendingTap = null;
                    vm.cancelStroke();
                    HapticFeedback.mediumImpact();
                    widget.onQuickMenu?.call(_downAt);
                    _touches.clear();
                    _multiTouch = true; // 이 손가락을 뗄 때까지 그리지 않음
                  });
                }
                final (x, y) = cellAt(e.localPosition);
                switch (tool) {
                  case SegTool.brush:
                    vm.beginStroke();
                    paintAt(e.localPosition);
                  case SegTool.fill || SegTool.edge || SegTool.smart when e.kind == PointerDeviceKind.touch:
                    _pendingTap = (x, y);
                  case SegTool.smart:
                    final k = HardwareKeyboard.instance;
                    vm.smartAt(x, y, exclude: k.isShiftPressed || k.isAltPressed ? true : null);
                  case SegTool.fill:
                    vm.fillAt(x, y);
                  case SegTool.edge:
                    vm.edgeClick(x, y);
                }
              },
              onPointerMove: (e) {
                if (_multiTouch) return;
                if (e.kind == PointerDeviceKind.touch && (e.position - _downAt).distance > _touchSlop) {
                  _longPress?.cancel();
                  _pendingTap = null;
                }
                _hover = e.localPosition;
                if (tool == SegTool.brush && e.buttons & kPrimaryButton != 0) paintAt(e.localPosition);
              },
              onPointerUp: (e) => _release(e, vm),
              onPointerCancel: (e) => _release(e, vm, cancelled: true),
              child: CustomPaint(
                painter: _GridPainter(
                  labelGrid: vm.labelGrid,
                  pendingStroke: vm.pendingStroke,
                  pendingColor: vm.isErasing ? Colors.white : _selectedColor(vm),
                  cell: cell,
                  opacity: vm.maskOpacity,
                  showLines: n <= 64,
                  brush: _hover == null || tool != SegTool.brush ? null : (_hover!, vm.brushSize * cell.width / 2, vm.isErasing),
                  edge: tool == SegTool.edge ? (vm.edgeAnchors, vm.edgePath, vm.edgePreview) : null,
                  smartPoints: tool == SegTool.smart ? vm.smartPoints : const [],
                  edgeColor: scheme.primary,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _release(PointerEvent e, SegmentationLabelingViewModel vm, {bool cancelled = false}) {
    if (e.kind == PointerDeviceKind.touch) {
      _touches.remove(e.pointer);
      _longPress?.cancel();
      if (_multiTouch) {
        if (_touches.isEmpty) _multiTouch = false;
        return;
      }
      final tap = _pendingTap;
      _pendingTap = null;
      if (tap != null && !cancelled) {
        switch (vm.tool) {
          case SegTool.fill:
            vm.fillAt(tap.$1, tap.$2);
          case SegTool.smart:
            vm.smartAt(tap.$1, tap.$2);
          default:
            vm.edgeClick(tap.$1, tap.$2);
        }
        return;
      }
    }
    if (vm.tool == SegTool.brush) cancelled ? vm.cancelStroke() : vm.endStroke();
  }

  Color _selectedColor(SegmentationLabelingViewModel vm) {
    final idx = vm.selectedClass == null ? -1 : vm.project.classes.indexOf(vm.selectedClass!);
    return idx < 0 ? Colors.grey : segmentationColorFor(idx);
  }
}

class _GridPainter extends CustomPainter {
  final List<List<int>> labelGrid;
  final Set<(int, int)> pendingStroke;
  final Color pendingColor;
  final Size cell;
  final double opacity;
  final bool showLines;

  /// 브러시 미리보기: (중심, 반지름, 지우개 여부)
  final (Offset, double, bool)? brush;

  /// 엣지 따기: (점, 확정된 경로, 미리보기 경로)
  final (List<(int, int)>, List<(int, int)>, List<(int, int)>)? edge;
  final Color edgeColor;

  /// AI 선택에서 누른 점(포함: 초록 +, 제외: 빨강 −)
  final List<SmartPoint> smartPoints;

  _GridPainter({
    this.smartPoints = const [],
    required this.labelGrid,
    required this.pendingStroke,
    required this.pendingColor,
    required this.cell,
    required this.opacity,
    required this.showLines,
    this.brush,
    this.edge,
    this.edgeColor = Colors.indigo,
  });

  Offset _center((int, int) c) => Offset((c.$1 + 0.5) * cell.width, (c.$2 + 0.5) * cell.height);

  void _polyline(Canvas canvas, List<(int, int)> cells, Paint paint) {
    if (cells.length < 2) return;
    final path = Path()..moveTo(_center(cells.first).dx, _center(cells.first).dy);
    for (final c in cells.skip(1)) {
      final o = _center(c);
      path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    // 같은 값이 이어지는 가로 구간을 한 사각형으로 그립니다(고해상도에서도 가볍게).
    for (int y = 0; y < labelGrid.length; y++) {
      final row = labelGrid[y];
      var x = 0;
      while (x < row.length) {
        final v = row[x];
        var end = x + 1;
        while (end < row.length && row[end] == v) {
          end++;
        }
        if (v != SegmentationLabelingViewModel.emptyCell) {
          final base = v == SegmentationLabelingViewModel.unknownClassCell ? Colors.grey : segmentationColorFor(v - 1);
          fill.color = base.withValues(alpha: opacity);
          canvas.drawRect(Rect.fromLTRB(x * cell.width, y * cell.height, end * cell.width, (y + 1) * cell.height), fill);
        }
        x = end;
      }
    }

    fill.color = pendingColor.withValues(alpha: (opacity + 0.2).clamp(0.0, 1.0));
    for (final (x, y) in pendingStroke) {
      canvas.drawRect(Rect.fromLTWH(x * cell.width, y * cell.height, cell.width, cell.height), fill);
    }

    if (showLines) {
      final border = Paint()
        ..style = PaintingStyle.stroke
        ..color = Colors.grey.withValues(alpha: 0.3)
        ..strokeWidth = 0.5;
      for (int i = 0; i <= labelGrid.length; i++) {
        canvas.drawLine(Offset(0, i * cell.height), Offset(size.width, i * cell.height), border);
        canvas.drawLine(Offset(i * cell.width, 0), Offset(i * cell.width, size.height), border);
      }
    }

    if (edge case (final anchors, final path, final preview)) {
      final halo = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: 0.85);
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = edgeColor;
      _polyline(canvas, path, halo);
      _polyline(canvas, path, line);
      _polyline(canvas, preview, halo);
      _polyline(canvas, preview, line..color = edgeColor.withValues(alpha: 0.6));
      for (var i = 0; i < anchors.length; i++) {
        final o = _center(anchors[i]);
        canvas.drawCircle(o, i == 0 ? 6 : 4, Paint()..color = Colors.white);
        canvas.drawCircle(o, i == 0 ? 4.5 : 2.5, Paint()..color = edgeColor);
      }
    }

    for (final p in smartPoints) {
      final o = Offset(p.x * size.width, p.y * size.height);
      final color = p.include ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
      canvas.drawCircle(o, 8, Paint()..color = Colors.white);
      canvas.drawCircle(o, 6.5, Paint()..color = color);
      final mark = Paint()
        ..color = Colors.white
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(o.translate(-3.5, 0), o.translate(3.5, 0), mark);
      if (p.include) canvas.drawLine(o.translate(0, -3.5), o.translate(0, 3.5), mark);
    }

    if (brush case (final center, final radius, final erasing)) {
      final r = radius < 2 ? 2.0 : radius;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Colors.black.withValues(alpha: 0.45),
      );
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = erasing ? Colors.white : pendingColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter old) =>
      old.labelGrid != labelGrid ||
      old.pendingStroke.length != pendingStroke.length ||
      old.pendingColor != pendingColor ||
      old.cell != cell ||
      old.opacity != opacity ||
      old.showLines != showLines ||
      old.brush != brush ||
      old.edge?.$1.length != edge?.$1.length ||
      old.edge?.$2.length != edge?.$2.length ||
      !identical(old.edge?.$3, edge?.$3) ||
      !listEquals(old.smartPoints, smartPoints);
}

/// 이미지를 [n]×[n]으로 줄여 칸별 색을 얻습니다. 실패하면 null.
Future<GridImage?> sampleGridImage(ImageProvider provider, int n) async {
  final completer = Completer<ui.Image?>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      if (!completer.isCompleted) completer.complete(info.image.clone());
    },
    onError: (_, _) {
      if (!completer.isCompleted) completer.complete(null);
    },
  );
  stream.addListener(listener);
  try {
    final src = await completer.future.timeout(const Duration(seconds: 15), onTimeout: () => null);
    if (src == null) return null;
    final rec = ui.PictureRecorder();
    Canvas(rec).drawImageRect(
      src,
      Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()),
      Rect.fromLTWH(0, 0, n.toDouble(), n.toDouble()),
      Paint()..filterQuality = FilterQuality.medium,
    );
    src.dispose();
    final small = await rec.endRecording().toImage(n, n);
    final bytes = await small.toByteData(format: ui.ImageByteFormat.rawRgba);
    small.dispose();
    if (bytes == null) return null;
    return GridImage.fromRgba(n, bytes.buffer.asUint8List());
  } catch (_) {
    return null;
  } finally {
    stream.removeListener(listener);
  }
}

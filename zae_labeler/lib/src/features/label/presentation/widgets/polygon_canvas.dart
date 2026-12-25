// lib/src/features/label/presentation/widgets/polygon_canvas.dart
import 'package:flutter/gestures.dart' show DragStartBehavior, PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/core/models/label/label_model.dart';

import '../../application/view_models/polygon_labeling_view_model.dart';
import 'quick_menu.dart';
import 'segmentation_grid.dart' show segmentationColorFor;
import 'zoom_pan_canvas.dart';

enum _DragKind { vertex, move }

/// 이미지 위에 겹쳐 다각형을 그리고 고치는 캔버스. 이 위젯의 크기 = 이미지가 그려진 영역이어야 합니다.
/// - 클릭: 꼭짓점 추가(그리는 중) / 첫 점 클릭으로 닫기 / 도형 선택(그리지 않을 때)
/// - 선택한 도형: 꼭짓점을 끌면 그 점만, 안쪽을 끌면 도형 전체 이동
class PolygonCanvas extends StatefulWidget {
  final PolygonLabelingViewModel viewModel;

  /// 오른쪽 클릭·길게 누르기: (그리는 중이 아니면) 누른 곳의 도형을 고른 뒤 빠른 메뉴를 엽니다(전역 좌표).
  final ValueChanged<Offset>? onQuickMenu;

  const PolygonCanvas({super.key, required this.viewModel, this.onQuickMenu});

  /// 점을 잡을 수 있는 거리(픽셀)
  static const handleRadius = 12.0;

  @override
  State<PolygonCanvas> createState() => _PolygonCanvasState();
}

class _PolygonCanvasState extends State<PolygonCanvas> {
  _DragKind? _kind;
  Offset? _start; // 비율 좌표
  int _vertex = 0;
  PolygonShape? _preview;
  Offset? _hover; // 그리는 중 마우스 위치(픽셀)
  PointerDeviceKind? _pointer; // 마지막으로 누른 입력 종류(터치면 점을 크게)

  PolygonLabelingViewModel get vm => widget.viewModel;

  double get _radius => hitRadiusFor(_pointer, PolygonCanvas.handleRadius);

  Offset _norm(Offset p, Size s) => Offset((p.dx / s.width).clamp(0.0, 1.0), (p.dy / s.height).clamp(0.0, 1.0));
  Offset _px(NormPoint p, Size s) => Offset(p.x * s.width, p.y * s.height);

  int? _vertexAt(PolygonShape g, Offset local, Size size) {
    for (var i = 0; i < g.points.length; i++) {
      if ((_px(g.points[i], size) - local).distance <= _radius) return i;
    }
    return null;
  }

  Future<void> _onTap(Offset local, Size size) async {
    final p = _norm(local, size);
    if (vm.isDrawing) {
      final first = vm.draft.first;
      if (vm.canFinishDraft && (_px(first, size) - local).distance <= _radius) {
        await vm.finishDraft();
      } else {
        vm.addDraftPoint(p.dx, p.dy);
      }
      return;
    }
    final sel = vm.selectedPolygon;
    if (sel != null && _vertexAt(vm.polygons[sel], local, size) != null) return; // 손잡이 클릭은 무시
    final hit = vm.polygonAt(p.dx, p.dy);
    if (hit != null && hit != sel) {
      vm.selectPolygon(hit);
    } else {
      // 빈 곳이나 이미 선택한 도형 안: 새 도형 시작
      vm.addDraftPoint(p.dx, p.dy);
    }
  }

  void _onStart(Offset local, Size size) {
    final sel = vm.selectedPolygon;
    if (vm.isDrawing || sel == null) return;
    final g = vm.polygons[sel];
    final v = _vertexAt(g, local, size);
    final p = _norm(local, size);
    if (v != null) {
      _kind = _DragKind.vertex;
      _vertex = v;
    } else if (g.contains(p.dx, p.dy)) {
      _kind = _DragKind.move;
    } else {
      return;
    }
    _start = p;
  }

  void _onUpdate(Offset local, Size size) {
    final sel = vm.selectedPolygon, s = _start;
    if (_kind == null || sel == null || s == null) return;
    if (ZoomPanScope.isPinching(context)) return _abortDrag();
    final p = _norm(local, size);
    final g = vm.polygons[sel];
    if (_kind == _DragKind.vertex) showTouchLoupe(context, _pointer, local);
    setState(() {
      _preview = switch (_kind!) {
        _DragKind.vertex => g.withPoint(_vertex, NormPoint.clamped(p.dx, p.dy)),
        _DragKind.move => g.movedBy(p.dx - s.dx, p.dy - s.dy),
      };
    });
  }

  /// 두 손가락 확대가 시작되면 끌던 것을 저장하지 않고 버립니다.
  void _abortDrag() {
    showTouchLoupe(context, _pointer, null);
    setState(() {
      _kind = null;
      _start = null;
      _preview = null;
    });
  }

  Future<void> _onEnd() async {
    final preview = _preview, sel = vm.selectedPolygon;
    showTouchLoupe(context, _pointer, null);
    setState(() {
      _kind = null;
      _start = null;
      _preview = null;
    });
    if (preview != null && sel != null) await vm.updatePolygon(sel, preview);
  }

  void _onQuickMenu(Offset local, Offset global, Size size) {
    if (widget.onQuickMenu == null) return;
    _abortDrag();
    if (!vm.isDrawing) {
      final p = _norm(local, size);
      final hit = vm.polygonAt(p.dx, p.dy);
      if (hit != null) vm.selectPolygon(hit);
    }
    widget.onQuickMenu!(global);
  }

  Color _colorOf(String c) {
    final i = vm.classIndexOf(c);
    return i < 0 ? Colors.grey : segmentationColorFor(i);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return MouseRegion(
          cursor: SystemMouseCursors.precise,
          onHover: (e) {
            if (vm.isDrawing) setState(() => _hover = e.localPosition);
          },
          onExit: (_) => setState(() => _hover = null),
          child: Listener(
            onPointerDown: (e) {
              if (e.kind != _pointer) setState(() => _pointer = e.kind);
            },
            child: GestureDetector(
              supportedDevices: kDrawingPointerKinds,
              behavior: HitTestBehavior.opaque,
              // 끌기 시작점 = 누른 곳 (손잡이를 정확히 잡도록)
              dragStartBehavior: DragStartBehavior.down,
              onTapUp: (d) => _onTap(d.localPosition, size),
              onSecondaryTapUp: (d) => _onQuickMenu(d.localPosition, d.globalPosition, size),
              onLongPressStart: (d) => _onQuickMenu(d.localPosition, d.globalPosition, size),
              onPanStart: (d) => _onStart(d.localPosition, size),
              onPanUpdate: (d) => _onUpdate(d.localPosition, size),
              onPanEnd: (_) => _onEnd(),
              onPanCancel: () => _onEnd(),
              child: CustomPaint(
                size: size,
                painter: _PolygonPainter(
                  polygons: vm.polygons,
                  selected: vm.selectedPolygon,
                  preview: _preview,
                  draft: vm.draft,
                  draftColor: _colorOf(vm.selectedClass ?? ''),
                  canClose: vm.canFinishDraft,
                  hover: vm.isDrawing ? _hover : null,
                  colorOf: _colorOf,
                  textStyle: Theme.of(context).textTheme.labelSmall ?? const TextStyle(fontSize: 11),
                  touch: _pointer == PointerDeviceKind.touch,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PolygonPainter extends CustomPainter {
  final List<PolygonShape> polygons;
  final int? selected;
  final PolygonShape? preview;
  final List<NormPoint> draft;
  final Color draftColor;
  final bool canClose;
  final Offset? hover;
  final Color Function(String) colorOf;
  final TextStyle textStyle;
  final bool touch;

  _PolygonPainter({
    required this.touch,
    required this.polygons,
    required this.selected,
    required this.preview,
    required this.draft,
    required this.draftColor,
    required this.canClose,
    required this.hover,
    required this.colorOf,
    required this.textStyle,
  });

  Offset _px(NormPoint p, Size s) => Offset(p.x * s.width, p.y * s.height);

  void _drawShape(Canvas canvas, Size size, PolygonShape g, {required bool isSelected}) {
    if (g.points.isEmpty) return;
    final color = colorOf(g.classLabel);
    final path = Path()..addPolygon([for (final p in g.points) _px(p, size)], true);
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: isSelected ? 0.22 : 0.14));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 3 : 2
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    // 클래스 이름: 맨 위 꼭짓점 위
    final top = g.points.reduce((a, b) => a.y <= b.y ? a : b);
    final tp = TextPainter(
      text: TextSpan(
        text: ' ${g.classLabel} ',
        style: textStyle.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final at = _px(top, size);
    final y = at.dy - tp.height < 0 ? at.dy : at.dy - tp.height;
    canvas.drawRect(Rect.fromLTWH(at.dx, y, tp.width, tp.height), Paint()..color = color);
    tp.paint(canvas, Offset(at.dx, y));
    if (isSelected) _handles(canvas, size, g.points, color);
  }

  void _handles(Canvas canvas, Size size, List<NormPoint> pts, Color color, {int? big}) {
    final fill = Paint()..color = Colors.white;
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color;
    for (var i = 0; i < pts.length; i++) {
      final r = (i == big ? 7.0 : 4.5) * (touch ? 1.6 : 1);
      canvas.drawCircle(_px(pts[i], size), r, fill);
      canvas.drawCircle(_px(pts[i], size), r, border);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < polygons.length; i++) {
      if (i == selected && preview != null) continue;
      _drawShape(canvas, size, polygons[i], isSelected: i == selected);
    }
    if (preview != null) _drawShape(canvas, size, preview!, isSelected: true);

    if (draft.isNotEmpty) {
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = draftColor;
      final pts = [for (final p in draft) _px(p, size)];
      if (pts.length > 1) canvas.drawPath(Path()..addPolygon(pts, false), line);
      if (hover != null) canvas.drawLine(pts.last, hover!, line..color = draftColor.withValues(alpha: 0.6));
      // 첫 점은 크게(닫을 수 있으면 더 눈에 띄게)
      _handles(canvas, size, draft, draftColor, big: canClose ? 0 : null);
    }
  }

  @override
  bool shouldRepaint(covariant _PolygonPainter old) =>
      old.polygons != polygons ||
      old.selected != selected ||
      old.preview != preview ||
      old.draft != draft ||
      old.hover != hover ||
      old.canClose != canClose ||
      old.draftColor != draftColor ||
      old.touch != touch;
}

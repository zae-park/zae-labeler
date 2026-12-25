// lib/src/features/label/presentation/widgets/keypoint_canvas.dart
import 'package:flutter/gestures.dart' show DragStartBehavior, PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/core/models/label/label_model.dart';

import '../../application/view_models/keypoint_labeling_view_model.dart';
import 'quick_menu.dart';
import 'segmentation_grid.dart' show segmentationColorFor;
import 'zoom_pan_canvas.dart';

/// 이미지 위에 키포인트를 찍고 옮기는 캔버스. 이 위젯의 크기 = 이미지가 그려진 영역이어야 합니다.
/// - 점을 누르면 그 점(과 객체)을 선택, 빈 곳을 누르면 선택한 이름의 점을 찍음
/// - 점을 끌면 옮김
class KeypointCanvas extends StatefulWidget {
  final KeypointLabelingViewModel viewModel;

  /// 오른쪽 클릭·길게 누르기: 누른 곳의 점을 고른 뒤 빠른 메뉴를 엽니다(전역 좌표).
  final ValueChanged<Offset>? onQuickMenu;

  const KeypointCanvas({super.key, required this.viewModel, this.onQuickMenu});

  static const hitRadius = 12.0;

  @override
  State<KeypointCanvas> createState() => _KeypointCanvasState();
}

class _KeypointCanvasState extends State<KeypointCanvas> {
  (int, String)? _dragging;
  Offset? _dragAt; // 비율 좌표
  PointerDeviceKind? _pointer; // 마지막으로 누른 입력 종류(터치면 점을 크게)

  KeypointLabelingViewModel get vm => widget.viewModel;

  Offset _norm(Offset p, Size s) => Offset((p.dx / s.width).clamp(0.0, 1.0), (p.dy / s.height).clamp(0.0, 1.0));

  /// 가장 가까운 점(지금 고치는 객체 우선).
  (int, String)? _pointAt(Offset local, Size size) {
    (int, String)? best;
    var bestD = hitRadiusFor(_pointer, KeypointCanvas.hitRadius);
    final order = [vm.activeInstance, for (var i = 0; i < vm.instances.length; i++) i];
    for (final i in order) {
      if (i >= vm.instances.length) continue;
      for (final k in vm.instances[i].points) {
        final d = (Offset(k.x * size.width, k.y * size.height) - local).distance;
        if (d < bestD) {
          bestD = d;
          best = (i, k.name);
        }
      }
      if (best != null) return best;
    }
    return best;
  }

  void _onTap(Offset local, Size size) {
    final hit = _pointAt(local, size);
    if (hit != null) {
      vm.selectPoint(hit.$1, hit.$2);
      return;
    }
    final p = _norm(local, size);
    vm.placePoint(p.dx, p.dy);
  }

  void _onStart(Offset local, Size size) {
    final hit = _pointAt(local, size);
    if (hit == null) return;
    vm.selectPoint(hit.$1, hit.$2);
    _dragging = hit;
  }

  void _onUpdate(Offset local, Size size) {
    if (_dragging == null) return;
    if (ZoomPanScope.isPinching(context)) return _abortDrag();
    showTouchLoupe(context, _pointer, local);
    setState(() => _dragAt = _norm(local, size));
  }

  /// 두 손가락 확대가 시작되면 끌던 것을 저장하지 않고 버립니다.
  void _abortDrag() {
    showTouchLoupe(context, _pointer, null);
    setState(() {
      _dragging = null;
      _dragAt = null;
    });
  }

  Future<void> _onEnd() async {
    final d = _dragging, at = _dragAt;
    showTouchLoupe(context, _pointer, null);
    setState(() {
      _dragging = null;
      _dragAt = null;
    });
    if (d != null && at != null) await vm.movePoint(d.$1, d.$2, at.dx, at.dy);
  }

  void _onQuickMenu(Offset local, Offset global, Size size) {
    if (widget.onQuickMenu == null) return;
    _abortDrag();
    final hit = _pointAt(local, size);
    if (hit != null) vm.selectPoint(hit.$1, hit.$2);
    widget.onQuickMenu!(global);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return MouseRegion(
          cursor: SystemMouseCursors.precise,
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
                painter: _KeypointPainter(
                  instances: vm.instances,
                  active: vm.activeInstance,
                  selectedName: vm.selectedName,
                  dragging: _dragging,
                  dragAt: _dragAt,
                  colorOf: (n) {
                    final i = vm.nameIndexOf(n);
                    return i < 0 ? Colors.grey : segmentationColorFor(i);
                  },
                  textStyle: Theme.of(context).textTheme.labelSmall ?? const TextStyle(fontSize: 11),
                  scale: _pointer == PointerDeviceKind.touch ? 1.5 : 1,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _KeypointPainter extends CustomPainter {
  final List<KeypointInstance> instances;
  final int active;
  final String? selectedName;
  final (int, String)? dragging;
  final Offset? dragAt;
  final Color Function(String name) colorOf;
  final TextStyle textStyle;
  final double scale;

  _KeypointPainter({
    required this.scale,
    required this.instances,
    required this.active,
    required this.selectedName,
    required this.dragging,
    required this.dragAt,
    required this.colorOf,
    required this.textStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < instances.length; i++) {
      final isActive = i == active;
      final pts = [
        for (final k in instances[i].points)
          (
            k,
            (dragging == (i, k.name) && dragAt != null)
                ? Offset(dragAt!.dx * size.width, dragAt!.dy * size.height)
                : Offset(k.x * size.width, k.y * size.height),
          ),
      ];
      if (pts.isEmpty) continue;

      // 지금 고치는 객체는 점들을 감싸는 점선 상자로 표시
      if (isActive && pts.length > 1) {
        var r = Rect.fromPoints(pts.first.$2, pts.first.$2);
        for (final (_, o) in pts) {
          r = r.expandToInclude(Rect.fromCenter(center: o, width: 1, height: 1));
        }
        canvas.drawRect(
          r.inflate(10),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = Colors.white.withValues(alpha: 0.8),
        );
      }

      for (final (k, o) in pts) {
        final color = colorOf(k.name);
        final selected = isActive && k.name == selectedName;
        final radius = (selected ? 7.0 : 5.0) * scale;
        final alpha = isActive ? 1.0 : 0.55;
        if (k.visible) {
          canvas.drawCircle(o, radius, Paint()..color = color.withValues(alpha: alpha));
        } else {
          canvas.drawCircle(o, radius, Paint()..color = Colors.white.withValues(alpha: 0.7 * alpha));
        }
        canvas.drawCircle(
          o,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = selected ? 3 : 1.5
            ..color = selected ? Colors.white : color.withValues(alpha: alpha),
        );
        if (isActive) {
          final tp = TextPainter(
            text: TextSpan(
              text: k.name,
              style: textStyle.copyWith(
                color: Colors.white,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                shadows: const [Shadow(blurRadius: 3), Shadow(blurRadius: 2)],
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, o + Offset(radius + 3, -tp.height / 2));
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _KeypointPainter old) =>
      old.instances != instances ||
      old.active != active ||
      old.selectedName != selectedName ||
      old.dragAt != dragAt ||
      old.dragging != dragging ||
      old.scale != scale;
}

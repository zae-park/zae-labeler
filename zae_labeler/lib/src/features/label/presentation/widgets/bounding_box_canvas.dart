// lib/src/features/label/presentation/widgets/bounding_box_canvas.dart
import 'package:flutter/gestures.dart' show DragStartBehavior, PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/core/models/label/label_model.dart';

import '../../application/view_models/bounding_box_labeling_view_model.dart';
import 'quick_menu.dart';
import 'segmentation_grid.dart' show segmentationColorFor;
import 'zoom_pan_canvas.dart';

enum _DragKind { draw, move, resize }

/// 이미지 위에 겹쳐 상자를 그리고 고치는 캔버스. 이 위젯의 크기 = 이미지가 그려진 영역이어야 합니다.
/// - 빈 곳을 끌면 새 상자, 상자를 누르면 선택, 선택한 상자를 끌면 이동, 모서리를 끌면 크기 조절
/// - 끄는 동안은 미리보기만 그리고, 손을 떼면 VM에 한 번 반영(저장)합니다.
class BoundingBoxCanvas extends StatefulWidget {
  final BoundingBoxLabelingViewModel viewModel;

  /// 오른쪽 클릭·길게 누르기: 누른 곳의 상자를 고른 뒤 빠른 메뉴를 엽니다(전역 좌표).
  final ValueChanged<Offset>? onQuickMenu;

  const BoundingBoxCanvas({super.key, required this.viewModel, this.onQuickMenu});

  /// 모서리 손잡이를 잡을 수 있는 거리(픽셀)
  static const handleRadius = 12.0;

  @override
  State<BoundingBoxCanvas> createState() => _BoundingBoxCanvasState();
}

class _BoundingBoxCanvasState extends State<BoundingBoxCanvas> {
  _DragKind? _kind;
  Offset? _start; // 비율 좌표
  int? _target; // 이동·크기 조절 중인 상자
  int _corner = 0; // 0: 왼위, 1: 오위, 2: 오아래, 3: 왼아래
  BoundingBox? _preview;
  PointerDeviceKind? _pointer; // 마지막으로 누른 입력 종류(터치면 손잡이를 크게)

  BoundingBoxLabelingViewModel get vm => widget.viewModel;

  double get _radius => hitRadiusFor(_pointer, BoundingBoxCanvas.handleRadius);

  Offset _norm(Offset p, Size s) => Offset((p.dx / s.width).clamp(0.0, 1.0), (p.dy / s.height).clamp(0.0, 1.0));

  List<Offset> _corners(BoundingBox b, Size s) => [
    Offset(b.x * s.width, b.y * s.height),
    Offset(b.right * s.width, b.y * s.height),
    Offset(b.right * s.width, b.bottom * s.height),
    Offset(b.x * s.width, b.bottom * s.height),
  ];

  void _onStart(Offset local, Size size) {
    final p = _norm(local, size);
    _start = p;
    final sel = vm.selectedBox;
    if (sel != null) {
      final corners = _corners(vm.boxes[sel], size);
      for (var i = 0; i < 4; i++) {
        if ((corners[i] - local).distance <= _radius) {
          _kind = _DragKind.resize;
          _target = sel;
          _corner = i;
          return;
        }
      }
    }
    final hit = vm.boxAt(p.dx, p.dy);
    if (hit != null) {
      vm.selectBox(hit);
      _kind = _DragKind.move;
      _target = hit;
      return;
    }
    vm.selectBox(null);
    _kind = _DragKind.draw;
  }

  void _onUpdate(Offset local, Size size) {
    final p = _norm(local, size);
    final s = _start;
    if (s == null || _kind == null) return;
    if (ZoomPanScope.isPinching(context)) return _abortDrag();
    setState(() {
      switch (_kind!) {
        case _DragKind.draw:
          _preview = BoundingBox.fromCorners(vm.selectedClass ?? '', s.dx, s.dy, p.dx, p.dy);
        case _DragKind.move:
          _preview = vm.boxes[_target!].movedBy(p.dx - s.dx, p.dy - s.dy);
        case _DragKind.resize:
          final b = vm.boxes[_target!];
          // 잡은 모서리의 반대쪽 모서리를 고정
          final fixed = switch (_corner) {
            0 => Offset(b.right, b.bottom),
            1 => Offset(b.x, b.bottom),
            2 => Offset(b.x, b.y),
            _ => Offset(b.right, b.y),
          };
          _preview = BoundingBox.fromCorners(b.classLabel, fixed.dx, fixed.dy, p.dx, p.dy);
      }
    });
  }

  /// 두 손가락 확대가 시작되면 끌던 것을 저장하지 않고 버립니다.
  void _abortDrag() => setState(() {
    _kind = null;
    _start = null;
    _target = null;
    _preview = null;
  });

  Future<void> _onEnd() async {
    final kind = _kind, preview = _preview, target = _target;
    setState(() {
      _kind = null;
      _start = null;
      _target = null;
      _preview = null;
    });
    if (kind == null || preview == null) return;
    if (kind == _DragKind.draw) {
      await vm.addBox(preview.x, preview.y, preview.right, preview.bottom);
    } else if (target != null) {
      await vm.updateBox(target, preview);
    }
  }

  void _onTap(Offset local, Size size) {
    final p = _norm(local, size);
    vm.selectBox(vm.boxAt(p.dx, p.dy));
  }

  void _onQuickMenu(Offset local, Offset global, Size size) {
    if (widget.onQuickMenu == null) return;
    _abortDrag();
    final p = _norm(local, size);
    final hit = vm.boxAt(p.dx, p.dy);
    if (hit != null) vm.selectBox(hit);
    widget.onQuickMenu!(global);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return Listener(
          onPointerDown: (e) {
            if (e.kind != _pointer) setState(() => _pointer = e.kind);
          },
          child: GestureDetector(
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
              painter: _BoxPainter(
                boxes: vm.boxes,
                selected: vm.selectedBox,
                hidden: _kind == _DragKind.draw ? null : _target,
                preview: _preview,
                colorOf: (c) {
                  final i = vm.classIndexOf(c);
                  return i < 0 ? Colors.grey : segmentationColorFor(i);
                },
                textStyle: Theme.of(context).textTheme.labelSmall ?? const TextStyle(fontSize: 11),
                handleSize: _pointer == PointerDeviceKind.touch ? 9 : 5,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BoxPainter extends CustomPainter {
  final List<BoundingBox> boxes;
  final int? selected;

  /// 이동·크기 조절 중이라 원래 자리에 그리지 않을 상자
  final int? hidden;
  final BoundingBox? preview;
  final Color Function(String classLabel) colorOf;
  final TextStyle textStyle;
  final double handleSize;

  _BoxPainter({
    required this.boxes,
    required this.selected,
    required this.hidden,
    required this.preview,
    required this.colorOf,
    required this.textStyle,
    required this.handleSize,
  });

  Rect _rect(BoundingBox b, Size s) => Rect.fromLTWH(b.x * s.width, b.y * s.height, b.w * s.width, b.h * s.height);

  void _drawBox(Canvas canvas, Size size, BoundingBox b, {required bool isSelected, bool isPreview = false}) {
    final color = colorOf(b.classLabel);
    final r = _rect(b, size);
    canvas.drawRect(r, Paint()..color = color.withValues(alpha: isPreview ? 0.18 : 0.12));
    canvas.drawRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected || isPreview ? 3 : 2
        ..color = color,
    );
    if (b.classLabel.isNotEmpty) {
      final tp = TextPainter(
        text: TextSpan(
          text: ' ${b.classLabel} ',
          style: textStyle.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final top = r.top - tp.height < 0 ? r.top : r.top - tp.height;
      canvas.drawRect(Rect.fromLTWH(r.left, top, tp.width, tp.height), Paint()..color = color);
      tp.paint(canvas, Offset(r.left, top));
    }
    if (isSelected && !isPreview) {
      final handle = Paint()..color = Colors.white;
      final border = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color;
      for (final c in [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft]) {
        canvas.drawCircle(c, handleSize, handle);
        canvas.drawCircle(c, handleSize, border);
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < boxes.length; i++) {
      if (i == hidden && preview != null) continue;
      _drawBox(canvas, size, boxes[i], isSelected: i == selected);
    }
    final p = preview;
    if (p != null) _drawBox(canvas, size, p, isSelected: false, isPreview: true);
  }

  @override
  bool shouldRepaint(covariant _BoxPainter old) =>
      old.boxes != boxes || old.selected != selected || old.preview != preview || old.hidden != hidden || old.handleSize != handleSize;
}

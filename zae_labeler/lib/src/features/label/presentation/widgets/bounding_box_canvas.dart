// lib/src/features/label/presentation/widgets/bounding_box_canvas.dart
import 'package:flutter/gestures.dart' show DragStartBehavior, PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/core/models/label/label_model.dart';

import '../../application/view_models/bounding_box_labeling_view_model.dart';
import 'quick_menu.dart';
import 'segmentation_grid.dart' show segmentationColorFor;
import 'zoom_pan_canvas.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

enum _DragKind { draw, move, resize }

/// 손잡이 순서: 0 왼위, 1 위, 2 오위, 3 오른쪽, 4 오아래, 5 아래, 6 왼아래, 7 왼쪽.
/// 상자가 작으면(손가락으로 잡기 어려우면) 손잡이를 바깥으로 [pushOut]만큼 밀어 둡니다.
List<Offset> boxHandlePositions(Rect r, {double pushOut = 0}) {
  final o = pushOut;
  return [
    r.topLeft.translate(-o, -o),
    r.topCenter.translate(0, -o),
    r.topRight.translate(o, -o),
    r.centerRight.translate(o, 0),
    r.bottomRight.translate(o, o),
    r.bottomCenter.translate(0, o),
    r.bottomLeft.translate(-o, o),
    r.centerLeft.translate(-o, 0),
  ];
}

/// 손잡이별로 움직이는 변: (왼, 위, 오른, 아래)
const _moves = <(bool, bool, bool, bool)>[
  (true, true, false, false),
  (false, true, false, false),
  (false, true, true, false),
  (false, false, true, false),
  (false, false, true, true),
  (false, false, false, true),
  (true, false, false, true),
  (true, false, false, false),
];

/// 이미지 위에 겹쳐 상자를 그리고 고치는 캔버스. 이 위젯의 크기 = 이미지가 그려진 영역이어야 합니다.
///
/// 원칙: "탭하면 고르고, 끌면 그린다. 선택한 상자만 손으로 고친다."
/// - 어디서든 끌면 새 상자(다른 상자 안에서 시작해도). 겹친 물체도 그릴 수 있습니다.
/// - 탭: 그 자리의 가장 작은 상자를 고름. 같은 자리를 다시 탭하면 겹친 상자를 차례로.
/// - 선택한 상자: 손잡이 8개(모서리·변 가운데) 또는 테두리를 끌어 크기 조절, 안쪽을 끌어 이동.
/// - 방금 그린 상자에는 클래스 꼬리표가 붙어 바로 클래스를 고칠 수 있습니다.
/// - 터치로 그리거나 크기를 조절하는 동안 돋보기를 띄웁니다.
/// 끄는 동안은 미리보기만 그리고, 손을 떼면 VM에 한 번 반영(저장)합니다.
class BoundingBoxCanvas extends StatefulWidget {
  final BoundingBoxLabelingViewModel viewModel;

  /// 오른쪽 클릭·길게 누르기: 누른 곳의 상자를 고른 뒤 빠른 메뉴를 엽니다(전역 좌표).
  final ValueChanged<Offset>? onQuickMenu;

  /// 방금 그린 상자의 클래스 꼬리표를 눌렀을 때(상자 번호, 전역 좌표).
  final void Function(int index, Offset global)? onClassTag;

  const BoundingBoxCanvas({super.key, required this.viewModel, this.onQuickMenu, this.onClassTag});

  /// 손잡이를 잡을 수 있는 거리(마우스, 픽셀). 터치는 [kTouchHitRadius].
  static const handleRadius = 10.0;

  @override
  State<BoundingBoxCanvas> createState() => _BoundingBoxCanvasState();
}

class _BoundingBoxCanvasState extends State<BoundingBoxCanvas> {
  _DragKind? _kind;
  Offset? _start; // 비율 좌표
  int? _target; // 이동·크기 조절 중인 상자
  int _handle = 0;
  BoundingBox? _preview;
  PointerDeviceKind? _pointer; // 마지막으로 누른 입력 종류(터치면 손잡이를 크게·돋보기)
  Offset? _lastTap; // 같은 자리를 다시 탭했는지(겹친 상자 차례로 고르기)
  MouseCursor _cursor = SystemMouseCursors.precise;
  late int _seenFocus;

  BoundingBoxLabelingViewModel get vm => widget.viewModel;

  bool get _touch => _pointer == PointerDeviceKind.touch || _pointer == PointerDeviceKind.stylus || _pointer == PointerDeviceKind.invertedStylus;

  double get _radius => hitRadiusFor(_pointer, BoundingBoxCanvas.handleRadius);

  @override
  void initState() {
    super.initState();
    _seenFocus = vm.focusTick;
  }

  Offset _norm(Offset p, Size s) => Offset((p.dx / s.width).clamp(0.0, 1.0), (p.dy / s.height).clamp(0.0, 1.0));

  Rect _rect(BoundingBox b, Size s) => Rect.fromLTWH(b.x * s.width, b.y * s.height, b.w * s.width, b.h * s.height);

  /// 작은 상자는 손잡이를 바깥으로 밀어 서로 겹치지 않게 합니다.
  double _pushOut(Rect r) => r.shortestSide < _radius * 3 ? _radius * 0.7 : 0;

  List<Offset> _handles(Rect r) => boxHandlePositions(r, pushOut: _pushOut(r));

  /// 선택한 상자의 손잡이(또는 테두리) 번호. 모서리가 변보다 먼저입니다.
  int? _handleAt(Offset local, Size size) {
    final sel = vm.selectedBox;
    if (sel == null) return null;
    final r = _rect(vm.boxes[sel], size);
    final hs = _handles(r);
    int? best;
    var bestD = _radius;
    for (final i in [0, 2, 4, 6, 1, 3, 5, 7]) {
      final d = (hs[i] - local).distance;
      if (d <= bestD) {
        bestD = d;
        best = i;
      }
    }
    if (best != null) return best;
    // 테두리 선을 잡으면 그 변만 움직입니다.
    final edge = _radius * 0.6;
    final inX = local.dx >= r.left - edge && local.dx <= r.right + edge;
    final inY = local.dy >= r.top - edge && local.dy <= r.bottom + edge;
    if (inX && (local.dy - r.top).abs() <= edge) return 1;
    if (inX && (local.dy - r.bottom).abs() <= edge) return 5;
    if (inY && (local.dx - r.left).abs() <= edge) return 7;
    if (inY && (local.dx - r.right).abs() <= edge) return 3;
    return null;
  }

  void _loupe(Offset? local) {
    if (!_touch) return;
    final box = context.findRenderObject() as RenderBox?;
    ZoomPanScope.showLoupe(context, local == null || box == null ? null : box.localToGlobal(local));
  }

  void _onStart(Offset local, Size size) {
    final p = _norm(local, size);
    _start = p;
    final sel = vm.selectedBox;
    final h = _handleAt(local, size);
    if (sel != null && h != null) {
      _kind = _DragKind.resize;
      _target = sel;
      _handle = h;
      _loupe(_handles(_rect(vm.boxes[sel], size))[h]);
      return;
    }
    if (sel != null && vm.boxes[sel].contains(p.dx, p.dy)) {
      _kind = _DragKind.move;
      _target = sel;
      return;
    }
    // 그 밖은 어디서든 새 상자(다른 상자 안이어도)
    if (sel != null) vm.selectBox(null);
    vm.dismissLastAdded();
    _kind = _DragKind.draw;
    _loupe(local);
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
          _loupe(local);
        case _DragKind.move:
          _preview = vm.boxes[_target!].movedBy(p.dx - s.dx, p.dy - s.dy);
        case _DragKind.resize:
          final b = vm.boxes[_target!];
          final d = p - s;
          final (ml, mt, mr, mb) = _moves[_handle];
          final next = BoundingBox.fromCorners(
            b.classLabel,
            b.x + (ml ? d.dx : 0),
            b.y + (mt ? d.dy : 0),
            b.right + (mr ? d.dx : 0),
            b.bottom + (mb ? d.dy : 0),
          ).copyWith(tags: b.tags);
          _preview = next;
          // 돋보기는 잡은 손잡이의 실제 위치를 보여 줍니다(손가락 아래가 아니라).
          _loupe(boxHandlePositions(_rect(next, size))[_handle]);
      }
    });
  }

  /// 두 손가락 확대가 시작되면 끌던 것을 저장하지 않고 버립니다.
  void _abortDrag() {
    _loupe(null);
    setState(() {
      _kind = null;
      _start = null;
      _target = null;
      _preview = null;
    });
  }

  Future<void> _onEnd() async {
    final kind = _kind, preview = _preview, target = _target;
    _loupe(null);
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
    // 선택한 상자의 손잡이를 살짝 누른 것은 선택을 유지합니다.
    if (_handleAt(local, size) != null) return;
    final p = _norm(local, size);
    final hits = vm.boxesAt(p.dx, p.dy);
    final sel = vm.selectedBox;
    final again = _lastTap != null && (_lastTap! - local).distance <= _radius * 1.5;
    _lastTap = local;
    if (hits.isEmpty) return vm.selectBox(null);
    if (again && sel != null && hits.contains(sel)) {
      // 같은 자리를 다시 누르면 겹친 상자를 작은 것부터 차례로
      vm.selectBox(hits[(hits.indexOf(sel) + 1) % hits.length]);
    } else {
      vm.selectBox(hits.first);
    }
  }

  void _onQuickMenu(Offset local, Offset global, Size size) {
    if (widget.onQuickMenu == null) return;
    _abortDrag();
    final p = _norm(local, size);
    final sel = vm.selectedBox;
    // 선택한 상자 위면 그대로, 아니면 누른 자리의 상자를 고릅니다.
    if (sel == null || !vm.boxes[sel].contains(p.dx, p.dy)) {
      final hit = vm.boxAt(p.dx, p.dy);
      if (hit != null) vm.selectBox(hit);
    }
    widget.onQuickMenu!(global);
  }

  void _onHover(Offset local, Size size) {
    final h = _handleAt(local, size);
    final sel = vm.selectedBox;
    final p = _norm(local, size);
    final next = switch (h) {
      0 || 4 => SystemMouseCursors.resizeUpLeftDownRight,
      2 || 6 => SystemMouseCursors.resizeUpRightDownLeft,
      1 || 5 => SystemMouseCursors.resizeUpDown,
      3 || 7 => SystemMouseCursors.resizeLeftRight,
      _ => sel != null && vm.boxes[sel].contains(p.dx, p.dy) ? SystemMouseCursors.move : SystemMouseCursors.precise,
    };
    if (next != _cursor) setState(() => _cursor = next);
  }

  /// VM이 "이 상자로 확대"를 요청했으면 한 번 처리합니다.
  void _maybeFocus(Size size) {
    if (vm.focusTick == _seenFocus) return;
    _seenFocus = vm.focusTick;
    final target = vm.focusTarget;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      if (box == null) return;
      final rect = target != null && target < vm.boxes.length ? _rect(vm.boxes[target], size) : null;
      ZoomPanScope.focusOn(context, box, rect);
    });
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
        _maybeFocus(size);
        final tagged = _kind == null ? vm.lastAddedBox : null;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            MouseRegion(
              cursor: _cursor,
              onHover: (e) => _onHover(e.localPosition, size),
              child: Listener(
                onPointerDown: (e) {
                  if (e.kind != _pointer) setState(() => _pointer = e.kind);
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // 트랙패드 두 손가락 끌기는 그리기가 아니라 확대·이동(ZoomPanCanvas)입니다.
                  supportedDevices: kDrawingPointerKinds,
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
                      untitled: tagged,
                      preview: _preview,
                      previewSelected: _kind == _DragKind.move || _kind == _DragKind.resize,
                      colorOf: _colorOf,
                      textStyle: Theme.of(context).textTheme.labelSmall ?? const TextStyle(fontSize: 11),
                      handleSize: _touch ? 8 : 5,
                      pushOut: _pushOut,
                    ),
                  ),
                ),
              ),
            ),
            if (tagged != null) _classTag(tagged, size),
          ],
        );
      },
    );
  }

  /// 방금 그린 상자의 클래스 꼬리표: 누르면 클래스 목록.
  Widget _classTag(int i, Size size) {
    final b = vm.boxes[i];
    final r = _rect(b, size);
    final color = _colorOf(b.classLabel);
    const h = 24.0;
    final top = r.top - h - 2 >= 0 ? r.top - h - 2 : r.top + 2;
    return Positioned(
      left: r.left.clamp(0.0, size.width),
      top: top,
      child: Material(
        key: const Key('box-class-tag'),
        color: color,
        borderRadius: BorderRadius.circular(6),
        elevation: 2,
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTapUp: (d) => widget.onClassTag?.call(i, d.globalPosition),
          onTap: () {},
          child: SizedBox(
            height: h,
            child: Padding(
              padding: const EdgeInsets.only(left: 8, right: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    b.classLabel,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  const Icon(LucideIcons.chevronDown, color: Colors.white, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BoxPainter extends CustomPainter {
  final List<BoundingBox> boxes;
  final int? selected;

  /// 이동·크기 조절 중이라 원래 자리에 그리지 않을 상자
  final int? hidden;

  /// 이름표 대신 꼬리표(위젯)를 붙인 상자
  final int? untitled;
  final BoundingBox? preview;
  final bool previewSelected;
  final Color Function(String classLabel) colorOf;
  final TextStyle textStyle;
  final double handleSize;
  final double Function(Rect r) pushOut;

  _BoxPainter({
    required this.boxes,
    required this.selected,
    required this.hidden,
    required this.untitled,
    required this.preview,
    required this.previewSelected,
    required this.colorOf,
    required this.textStyle,
    required this.handleSize,
    required this.pushOut,
  });

  Rect _rect(BoundingBox b, Size s) => Rect.fromLTWH(b.x * s.width, b.y * s.height, b.w * s.width, b.h * s.height);

  void _drawBox(Canvas canvas, Size size, BoundingBox b, {required bool isSelected, bool isPreview = false, bool title = true}) {
    final color = colorOf(b.classLabel);
    final r = _rect(b, size);
    canvas.drawRect(r, Paint()..color = color.withValues(alpha: isPreview ? 0.18 : (isSelected ? 0.2 : 0.12)));
    canvas.drawRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected || isPreview ? 3 : 2
        ..color = color,
    );
    if (title && b.classLabel.isNotEmpty) {
      final tp = TextPainter(
        text: TextSpan(
          text: ' ${b.classLabel} ',
          style: textStyle.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final top = r.top - tp.height < 0 ? r.top : r.top - tp.height;
      // 선택한 상자는 왼위 손잡이에 가리지 않게 이름표를 조금 오른쪽으로
      final left = isSelected ? r.left + handleSize * 1.6 : r.left;
      canvas.drawRect(Rect.fromLTWH(left, top, tp.width, tp.height), Paint()..color = color);
      tp.paint(canvas, Offset(left, top));
    }
    if (isSelected) {
      final handle = Paint()..color = Colors.white;
      final border = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color;
      final hs = boxHandlePositions(r, pushOut: pushOut(r));
      for (var i = 0; i < 8; i++) {
        if (i.isEven) {
          canvas.drawCircle(hs[i], handleSize, handle);
          canvas.drawCircle(hs[i], handleSize, border);
        } else {
          // 변 가운데 손잡이: 변 방향으로 긴 알약
          final horizontal = i == 1 || i == 5;
          final pill = RRect.fromRectAndRadius(
            Rect.fromCenter(center: hs[i], width: horizontal ? handleSize * 2.6 : handleSize * 1.4, height: horizontal ? handleSize * 1.4 : handleSize * 2.6),
            Radius.circular(handleSize),
          );
          canvas.drawRRect(pill, handle);
          canvas.drawRRect(pill, border);
        }
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < boxes.length; i++) {
      if (i == hidden && preview != null) continue;
      _drawBox(canvas, size, boxes[i], isSelected: i == selected, title: i != untitled);
    }
    final p = preview;
    if (p != null) _drawBox(canvas, size, p, isSelected: previewSelected, isPreview: true);
  }

  @override
  bool shouldRepaint(covariant _BoxPainter old) =>
      old.boxes != boxes ||
      old.selected != selected ||
      old.preview != preview ||
      old.hidden != hidden ||
      old.untitled != untitled ||
      old.handleSize != handleSize ||
      old.previewSelected != previewSelected;
}

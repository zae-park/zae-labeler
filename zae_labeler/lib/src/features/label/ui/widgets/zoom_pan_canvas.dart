// lib/src/features/label/ui/widgets/zoom_pan_canvas.dart
//
// 그리기 화면(세그멘테이션 등)용 확대·이동 틀.
// 한 손가락·왼쪽 버튼 드래그는 안쪽 위젯(그리기)이 쓰고, 확대·이동은 다른 입력으로 합니다.
//
//  데스크톱: 휠 = 확대/축소(커서 기준), Shift+휠 = [onShiftScroll](예: 브러시 크기),
//           가운데 버튼(휠) 드래그 = 이동, 가운데 버튼 클릭 = [onMiddleClick](예: 빠른 메뉴)
//  터치:    두 손가락 = 확대/축소 + 이동
//  트랙패드: 핀치 = 확대/축소
//  [dragToPan]이면(분류처럼 그리기가 없는 화면) 확대한 상태에서 한 손가락·왼쪽 드래그 = 이동,
//  확대하지 않은 상태에서 한 손가락으로 좌우로 밀면 [onSwipe](이전/다음 항목).
//
// 안쪽 위젯은 Transform 안에 있으므로 포인터 위치(localPosition)는 확대와 상관없이 원래 좌표로 받습니다.
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// 안쪽 그리기 위젯이 "지금 두 손가락으로 확대 중인지" 알 수 있게 합니다.
/// 확대 중에는 끌던 상자·점을 버리면 됩니다([isPinching]).
class ZoomPanScope extends InheritedWidget {
  final ValueNotifier<bool> pinching;

  const ZoomPanScope({super.key, required this.pinching, required super.child});

  /// 위에 ZoomPanCanvas가 있고 두 손가락이 닿아 있으면 true.
  static bool isPinching(BuildContext context) => context.getInheritedWidgetOfExactType<ZoomPanScope>()?.pinching.value ?? false;

  @override
  bool updateShouldNotify(ZoomPanScope old) => old.pinching != pinching;
}

class ZoomPanCanvas extends StatefulWidget {
  final Widget child;

  /// Shift+휠: 위로 굴리면 +1, 아래로 굴리면 -1.
  final ValueChanged<int>? onShiftScroll;

  /// 가운데 버튼을 움직이지 않고 눌렀다 뗌(전역 좌표).
  final ValueChanged<Offset>? onMiddleClick;

  /// 한 손가락·왼쪽 드래그를 안쪽 위젯 대신 이동에 씁니다(그리기가 없는 화면).
  final bool dragToPan;

  /// [dragToPan]일 때 확대하지 않은 상태에서 좌우로 밀기: 왼쪽으로 밀면 +1(다음), 오른쪽이면 -1(이전).
  final ValueChanged<int>? onSwipe;

  final double maxScale;

  const ZoomPanCanvas({super.key, required this.child, this.onShiftScroll, this.onMiddleClick, this.dragToPan = false, this.onSwipe, this.maxScale = 12});

  /// 좌우 밀기로 인정하는 최소 가로 이동(픽셀).
  static const swipeDistance = 60.0;

  @override
  State<ZoomPanCanvas> createState() => ZoomPanCanvasState();
}

class ZoomPanCanvasState extends State<ZoomPanCanvas> {
  Matrix4 _m = Matrix4.identity();
  Size _viewport = Size.zero;

  double get scale => _m.getMaxScaleOnAxis();

  // 터치(두 손가락)
  final Map<int, Offset> _touches = {};
  final _pinching = ValueNotifier(false);
  Matrix4? _pinchStart;
  Offset _pinchFocal = Offset.zero;
  double _pinchDist = 1;

  // 가운데 버튼
  int? _middle;
  Offset _middleDown = Offset.zero;
  Offset _middleLast = Offset.zero;
  bool _middleMoved = false;

  // 한 손가락·왼쪽 버튼(dragToPan)
  int? _single;
  Offset _singleDown = Offset.zero;
  Offset _singleLast = Offset.zero;
  PointerDeviceKind? _singleKind;

  @override
  void initState() {
    super.initState();
    // 웹: 오른쪽 클릭을 앱(빠른 메뉴)이 쓰도록 브라우저 메뉴를 잠시 끕니다.
    if (kIsWeb) BrowserContextMenu.disableContextMenu();
  }

  @override
  void dispose() {
    if (kIsWeb) BrowserContextMenu.enableContextMenu();
    _pinching.dispose();
    super.dispose();
  }

  void reset() => setState(() => _m = Matrix4.identity());

  /// [focal](화면 좌표)을 고정한 채 [factor]배 확대합니다.
  void zoomBy(double factor, Offset focal, {Matrix4? from}) {
    final base = from ?? _m;
    final current = base.getMaxScaleOnAxis();
    final target = (current * factor).clamp(1.0, widget.maxScale);
    final f = target / current;
    final next = Matrix4.identity()
      ..translateByDouble(focal.dx, focal.dy, 0, 1)
      ..scaleByDouble(f, f, 1, 1)
      ..translateByDouble(-focal.dx, -focal.dy, 0, 1)
      ..multiply(base);
    setState(() => _m = _clamp(next));
  }

  void _panBy(Offset d) => setState(() => _m = _clamp(Matrix4.translationValues(d.dx, d.dy, 0)..multiply(_m)));

  /// 확대했을 때 내용이 화면 밖으로 빠져나가지 않게 이동량을 제한합니다.
  Matrix4 _clamp(Matrix4 m) {
    final s = m.getMaxScaleOnAxis();
    if (s <= 1.0001) return Matrix4.identity();
    final t = m.getTranslation();
    final minX = _viewport.width * (1 - s), minY = _viewport.height * (1 - s);
    return Matrix4.copy(m)..setTranslationRaw(t.x.clamp(minX, 0.0), t.y.clamp(minY, 0.0), 0);
  }

  void _onSignal(PointerSignalEvent e) {
    if (e is PointerScrollEvent) {
      GestureBinding.instance.pointerSignalResolver.register(e, (event) {
        final s = event as PointerScrollEvent;
        final shift = HardwareKeyboard.instance.isShiftPressed;
        // Shift+휠은 브라우저에 따라 가로 스크롤(dx)로 들어옵니다.
        final delta = s.scrollDelta.dy != 0 ? s.scrollDelta.dy : s.scrollDelta.dx;
        if (delta == 0) return;
        if (shift && widget.onShiftScroll != null) {
          widget.onShiftScroll!(delta < 0 ? 1 : -1);
        } else {
          zoomBy(math.exp(-delta * 0.0015), s.localPosition);
        }
      });
    } else if (e is PointerScaleEvent) {
      GestureBinding.instance.pointerSignalResolver.register(e, (event) => zoomBy((event as PointerScaleEvent).scale, event.localPosition));
    }
  }

  void _onDown(PointerDownEvent e) {
    if (e.kind == PointerDeviceKind.touch) {
      _touches[e.pointer] = e.localPosition;
      if (_touches.length == 2) {
        _single = null;
        _startPinch();
      } else if (_touches.length == 1 && widget.dragToPan) {
        _startSingle(e);
      }
      return;
    }
    if (widget.dragToPan && e.buttons & kPrimaryButton != 0) {
      _startSingle(e);
      return;
    }
    if (e.kind == PointerDeviceKind.mouse && e.buttons & kMiddleMouseButton != 0) {
      _middle = e.pointer;
      _middleDown = _middleLast = e.localPosition;
      _middleMoved = false;
    }
  }

  void _startSingle(PointerDownEvent e) {
    _single = e.pointer;
    _singleKind = e.kind;
    _singleDown = _singleLast = e.localPosition;
  }

  void _startPinch() {
    _pinching.value = true;
    final pts = _touches.values.take(2).toList();
    _pinchStart = Matrix4.copy(_m);
    _pinchFocal = (pts[0] + pts[1]) / 2;
    _pinchDist = math.max((pts[0] - pts[1]).distance, 1);
  }

  void _onMove(PointerMoveEvent e) {
    if (e.pointer == _single) {
      if (scale > 1.01) _panBy(e.localPosition - _singleLast);
      _singleLast = e.localPosition;
    }
    if (_touches.containsKey(e.pointer)) {
      _touches[e.pointer] = e.localPosition;
      if (_touches.length >= 2 && _pinchStart != null) {
        final pts = _touches.values.take(2).toList();
        final focal = (pts[0] + pts[1]) / 2;
        final dist = math.max((pts[0] - pts[1]).distance, 1);
        final start = _pinchStart!;
        final s0 = start.getMaxScaleOnAxis();
        final f = (s0 * dist / _pinchDist).clamp(1.0, widget.maxScale) / s0;
        final d = focal - _pinchFocal;
        final next = Matrix4.identity()
          ..translateByDouble(focal.dx, focal.dy, 0, 1)
          ..scaleByDouble(f, f, 1, 1)
          ..translateByDouble(-focal.dx, -focal.dy, 0, 1)
          ..translateByDouble(d.dx, d.dy, 0, 1)
          ..multiply(start);
        setState(() => _m = _clamp(next));
      }
      return;
    }
    if (e.pointer == _middle) {
      if ((e.localPosition - _middleDown).distance > 4) _middleMoved = true;
      if (_middleMoved) _panBy(e.localPosition - _middleLast);
      _middleLast = e.localPosition;
    }
  }

  void _onUp(PointerEvent e) {
    if (e.pointer == _single) {
      _single = null;
      final d = e.localPosition - _singleDown;
      final swipe = e is PointerUpEvent && _singleKind != PointerDeviceKind.mouse && scale <= 1.01;
      if (swipe && d.dx.abs() >= ZoomPanCanvas.swipeDistance && d.dx.abs() > d.dy.abs() * 1.5) widget.onSwipe?.call(d.dx < 0 ? 1 : -1);
    }
    if (_touches.remove(e.pointer) != null) {
      if (_touches.length < 2) _pinchStart = null;
      if (_touches.isEmpty) _pinching.value = false;
      if (_touches.length == 2) _startPinch();
      return;
    }
    if (e.pointer == _middle) {
      _middle = null;
      if (!_middleMoved && e is PointerUpEvent) widget.onMiddleClick?.call(e.position);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        _viewport = constraints.biggest;
        final zoomed = scale > 1.01;
        return Stack(
          children: [
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerSignal: _onSignal,
                onPointerDown: _onDown,
                onPointerMove: _onMove,
                onPointerUp: _onUp,
                onPointerCancel: _onUp,
                child: ClipRect(
                  child: Transform(
                    transform: _m,
                    child: ZoomPanScope(pinching: _pinching, child: widget.child),
                  ),
                ),
              ),
            ),
            if (zoomed)
              Positioned(
                top: 8,
                right: 8,
                child: Material(
                  color: theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.92),
                  shape: const StadiumBorder(),
                  child: InkWell(
                    key: const Key('zoom-reset'),
                    customBorder: const StadiumBorder(),
                    onTap: reset,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.zoom_out_map, size: 16),
                          const SizedBox(width: 6),
                          Text('${(scale * 100).round()}%', style: theme.textTheme.labelMedium),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

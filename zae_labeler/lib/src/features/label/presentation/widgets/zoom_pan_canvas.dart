// lib/src/features/label/presentation/widgets/zoom_pan_canvas.dart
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
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 안쪽 그리기 위젯이 "지금 두 손가락으로 확대 중인지" 알 수 있게 합니다.
/// 확대 중에는 끌던 상자·점을 버리면 됩니다([isPinching]).
/// 또 돋보기([showLoupe])와 특정 영역으로 확대([focusOn])를 안쪽 위젯이 요청할 수 있게 합니다.
class ZoomPanScope extends InheritedWidget {
  final ValueNotifier<bool> pinching;
  final ZoomPanCanvasState? controller;

  const ZoomPanScope({super.key, required this.pinching, this.controller, required super.child});

  static ZoomPanScope? _of(BuildContext context) => context.getInheritedWidgetOfExactType<ZoomPanScope>();

  /// 위에 ZoomPanCanvas가 있고 두 손가락이 닿아 있으면 true.
  static bool isPinching(BuildContext context) => _of(context)?.pinching.value ?? false;

  /// 손가락 아래를 크게 보여 주는 돋보기를 [global](전역 좌표) 자리에 띄웁니다. null이면 닫습니다.
  static void showLoupe(BuildContext context, Offset? global) => _of(context)?.controller?.setLoupe(global);

  /// [box] 안의 [rect](그 위젯의 좌표)가 화면 가운데 오도록 확대합니다. [rect]가 null이면 맞춤으로 되돌립니다.
  static void focusOn(BuildContext context, RenderBox box, Rect? rect) => _of(context)?.controller?.focusOn(box, rect);

  @override
  bool updateShouldNotify(ZoomPanScope old) => old.pinching != pinching || old.controller != controller;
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

  /// 오른쪽 아래에 확대·축소·맞춤 버튼을 늘 보여 줍니다(없으면 확대했을 때만 배율 표시).
  final bool showControls;

  const ZoomPanCanvas({
    super.key,
    required this.child,
    this.onShiftScroll,
    this.onMiddleClick,
    this.dragToPan = false,
    this.onSwipe,
    this.maxScale = 12,
    this.showControls = false,
  });

  /// 좌우 밀기로 인정하는 최소 가로 이동(픽셀).
  static const swipeDistance = 60.0;

  @override
  State<ZoomPanCanvas> createState() => ZoomPanCanvasState();
}

class ZoomPanCanvasState extends State<ZoomPanCanvas> {
  Matrix4 _m = Matrix4.identity();
  Size _viewport = Size.zero;
  final _contentKey = GlobalKey();
  final _stackKey = GlobalKey();

  // 돋보기(전역 좌표)
  final _loupe = ValueNotifier<Offset?>(null);

  // 트랙패드(맥 앱 등): 핀치 = 확대, 두 손가락 끌기 = 이동
  Matrix4? _panZoomStart;
  Offset _panZoomFocal = Offset.zero;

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

  // 터치로 밀고 있는 가로 거리(손가락을 따라 화면이 움직이는 미리보기)
  double _swipeDx = 0;
  bool _swiping = false;

  /// 좌우 밀기는 손가락·펜으로만 합니다. 마우스·트랙패드(맥의 두 손가락 뒤로 가기 등)와 겹치지 않게 합니다.
  static bool _isTouch(PointerDeviceKind? k) => k == PointerDeviceKind.touch || k == PointerDeviceKind.stylus || k == PointerDeviceKind.invertedStylus;

  bool get _canSwipe => widget.onSwipe != null && _isTouch(_singleKind) && scale <= 1.01;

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
    _loupe.dispose();
    super.dispose();
  }

  void reset() => setState(() => _m = Matrix4.identity());

  void setLoupe(Offset? global) {
    if (_loupe.value != global) _loupe.value = global;
  }

  /// [box]의 [rect]를 화면 가운데로 확대합니다(앞뒤로 여유를 둠). null이면 맞춤.
  void focusOn(RenderBox box, Rect? rect) {
    if (rect == null) return reset();
    final content = _contentKey.currentContext?.findRenderObject() as RenderBox?;
    if (content == null || !box.attached || _viewport.isEmpty) return;
    final r = Rect.fromPoints(box.localToGlobal(rect.topLeft, ancestor: content), box.localToGlobal(rect.bottomRight, ancestor: content));
    final w = math.max(r.width, 1.0) * 1.8, h = math.max(r.height, 1.0) * 1.8;
    final s = math.min(_viewport.width / w, _viewport.height / h).clamp(1.0, math.min(widget.maxScale, 6.0)).toDouble();
    final c = r.center;
    final next = Matrix4.identity()
      ..translateByDouble(_viewport.width / 2 - c.dx * s, _viewport.height / 2 - c.dy * s, 0, 1)
      ..scaleByDouble(s, s, 1, 1);
    setState(() => _m = _clamp(next));
  }

  void _onPanZoomStart(PointerPanZoomStartEvent e) {
    _panZoomStart = Matrix4.copy(_m);
    _panZoomFocal = e.localPosition;
  }

  void _onPanZoomUpdate(PointerPanZoomUpdateEvent e) {
    final start = _panZoomStart;
    if (start == null) return;
    final s0 = start.getMaxScaleOnAxis();
    final f = (s0 * e.scale).clamp(1.0, widget.maxScale) / s0;
    final focal = _panZoomFocal;
    final next = Matrix4.identity()
      ..translateByDouble(e.pan.dx, e.pan.dy, 0, 1)
      ..translateByDouble(focal.dx, focal.dy, 0, 1)
      ..scaleByDouble(f, f, 1, 1)
      ..translateByDouble(-focal.dx, -focal.dy, 0, 1)
      ..multiply(start);
    setState(() => _m = _clamp(next));
  }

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
        // Shift 없이 가로로만 굴리는 것(맥 트랙패드 두 손가락 좌우 등)은 확대하지 않습니다.
        final delta = s.scrollDelta.dy != 0 ? s.scrollDelta.dy : (shift ? s.scrollDelta.dx : 0.0);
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
        _resetSwipe();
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

  /// 넘기지 않았으면 제자리로 부드럽게 돌아갑니다.
  void _resetSwipe() {
    if (_swipeDx == 0 && !_swiping) return;
    setState(() {
      _swiping = false;
      _swipeDx = 0;
    });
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
      if (scale > 1.01) {
        _panBy(e.localPosition - _singleLast);
      } else if (_canSwipe) {
        final dx = e.localPosition.dx - _singleDown.dx;
        setState(() {
          _swiping = true;
          _swipeDx = dx;
        });
      }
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
      final swipe = e is PointerUpEvent && _canSwipe && d.dx.abs() >= ZoomPanCanvas.swipeDistance && d.dx.abs() > d.dy.abs() * 1.5;
      if (swipe) {
        // 밀던 자리에서 그대로 빠져나가도록 위치는 두고 넘깁니다(넘김 애니메이션은 [SlideSwitcher]).
        setState(() => _swiping = false);
        widget.onSwipe!(d.dx < 0 ? 1 : -1);
      } else {
        _resetSwipe();
      }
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
          key: _stackKey,
          children: [
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerSignal: _onSignal,
                onPointerDown: _onDown,
                onPointerMove: _onMove,
                onPointerUp: _onUp,
                onPointerCancel: _onUp,
                onPointerPanZoomStart: _onPanZoomStart,
                onPointerPanZoomUpdate: _onPanZoomUpdate,
                onPointerPanZoomEnd: (_) => _panZoomStart = null,
                child: ClipRect(
                  child: AnimatedSlide(
                    offset: Offset(_viewport.width > 0 ? _swipeDx / _viewport.width : 0, 0),
                    duration: _swiping ? Duration.zero : const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    child: Transform(
                      transform: _m,
                      child: ZoomPanScope(
                        pinching: _pinching,
                        controller: this,
                        child: KeyedSubtree(key: _contentKey, child: widget.child),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ValueListenableBuilder<Offset?>(
              valueListenable: _loupe,
              builder: (context, global, _) => global == null ? const SizedBox.shrink() : _loupeAt(global),
            ),
            if (widget.showControls)
              Positioned(right: 12, bottom: 12, child: _zoomControls(context, zoomed))
            else if (zoomed)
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
                          const Icon(LucideIcons.maximize2, size: 16),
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

  static const loupeSize = 112.0;

  /// 손가락 위(화면 위쪽이면 아래)에 띄우는 둥근 돋보기. 가운데 십자선이 정확한 지점입니다.
  Widget _loupeAt(Offset global) {
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stack == null || !stack.attached) return const SizedBox.shrink();
    final p = stack.globalToLocal(global);
    const d = loupeSize, gap = 36.0;
    final above = p.dy - gap - d >= 0;
    final cx = p.dx.clamp(d / 2, math.max(d / 2, _viewport.width - d / 2));
    final cy = above ? p.dy - gap - d / 2 : p.dy + gap + d / 2;
    final scheme = Theme.of(context).colorScheme;
    return Positioned(
      key: const Key('loupe'),
      left: cx - d / 2,
      top: cy - d / 2,
      child: IgnorePointer(
        child: RawMagnifier(
          size: const Size(d, d),
          magnificationScale: 2.5,
          focalPointOffset: Offset(p.dx - cx, p.dy - cy),
          decoration: MagnifierDecoration(
            shape: CircleBorder(side: BorderSide(color: scheme.surface, width: 3)),
            shadows: const [BoxShadow(color: Colors.black38, blurRadius: 10, offset: Offset(0, 3))],
          ),
          child: CustomPaint(painter: _CrossPainter(scheme.primary)),
        ),
      ),
    );
  }

  Widget _zoomControls(BuildContext context, bool zoomed) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final center = Offset(_viewport.width / 2, _viewport.height / 2);
    Widget btn(Key key, IconData icon, String tip, VoidCallback? onTap) =>
        IconButton(key: key, tooltip: tip, visualDensity: VisualDensity.compact, iconSize: 18, onPressed: onTap, icon: Icon(icon));
    final l = MaterialLocalizations.of(context);
    return Material(
      key: const Key('zoom-controls'),
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.88),
      elevation: 2,
      shadowColor: Colors.black26,
      shape: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            btn(const Key('zoom-out'), LucideIcons.minus, '−', zoomed ? () => zoomBy(1 / 1.25, center) : null),
            SizedBox(
              width: 46,
              child: Text(
                '${(scale * 100).round()}%',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ),
            btn(const Key('zoom-in'), LucideIcons.plus, '+', scale < widget.maxScale - 0.01 ? () => zoomBy(1.25, center) : null),
            if (zoomed) btn(const Key('zoom-reset'), LucideIcons.maximize, l.expandedIconTapHint, reset),
          ],
        ),
      ),
    );
  }
}

/// 돋보기 가운데 십자선
class _CrossPainter extends CustomPainter {
  final Color color;
  _CrossPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final halo = Paint()
      ..color = Colors.white
      ..strokeWidth = 3;
    final line = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    for (final p in [halo, line]) {
      canvas.drawLine(c.translate(-10, 0), c.translate(-3, 0), p);
      canvas.drawLine(c.translate(3, 0), c.translate(10, 0), p);
      canvas.drawLine(c.translate(0, -10), c.translate(0, -3), p);
      canvas.drawLine(c.translate(0, 3), c.translate(0, 10), p);
    }
  }

  @override
  bool shouldRepaint(_CrossPainter old) => old.color != color;
}

/// 터치(손가락·펜)일 때만 [local](그 위젯 좌표) 자리에 돋보기를 띄웁니다. null이면 닫습니다.
void showTouchLoupe(BuildContext context, PointerDeviceKind? kind, Offset? local) {
  final touch = kind == PointerDeviceKind.touch || kind == PointerDeviceKind.stylus || kind == PointerDeviceKind.invertedStylus;
  if (!touch && local != null) return;
  final box = context.findRenderObject() as RenderBox?;
  ZoomPanScope.showLoupe(context, local == null || box == null || !box.attached ? null : box.localToGlobal(local));
}

/// 그리기 캔버스가 받는 입력 종류: 트랙패드 두 손가락 끌기는 빼고(ZoomPanCanvas가 확대·이동에 씀).
const Set<PointerDeviceKind> kDrawingPointerKinds = {
  PointerDeviceKind.touch,
  PointerDeviceKind.mouse,
  PointerDeviceKind.stylus,
  PointerDeviceKind.invertedStylus,
  PointerDeviceKind.unknown,
};

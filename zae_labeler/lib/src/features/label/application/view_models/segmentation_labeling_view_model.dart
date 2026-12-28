// lib/src/features/label/application/view_models/segmentation_labeling_view_model.dart
import 'package:zae_labeler/src/core/models/label/label_model.dart';

import '../../domain/mask_tools.dart';
import 'labeling_view_model.dart';

/// 세그멘테이션 도구: 브러시, 점 기반 확산 채우기, 엣지 따기(경계를 따라가는 외곽선 → 안쪽 채우기),
/// AI 선택(누른 물체의 영역을 AI 모델이 찾아 줌, [smartSegmenter]가 있을 때만).
enum SegTool { brush, fill, edge, smart }

/// 세그멘테이션 라벨링 VM (그리드 픽셀 마스크).
///
/// - 마스크 해상도는 라벨마다 저장됩니다([SegmentationData.gridSize]). 빈 항목은 마지막으로 고른 해상도로 시작합니다.
/// - 브러시는 원형이고, 빠르게 드래그해도 끊기지 않도록 이전 위치와 선으로 잇습니다([paintTo]).
/// - 라벨의 단일 소스는 현재 데이터의 [SegmentationData]이며, 그리드([labelGrid])는 그로부터 파생됩니다.
/// - 픽셀은 하나의 클래스에만 속합니다(칠하면 다른 클래스에서 제거).
/// - 드래그 한 번(stroke)은 메모리에만 쌓이고, [endStroke]에서 **한 번** 저장합니다.
class SegmentationLabelingViewModel extends LabelingViewModel {
  SegmentationLabelingViewModel({
    required super.project,
    required super.storageHelper,
    required super.labelUseCases,
    super.dataManager,
    super.files,
    int gridSize = 32,
  }) : _preferredGridSize = gridSize,
       _brushSize = (gridSize ~/ 32).clamp(1, maxBrushSize);

  /// 고를 수 있는 마스크 해상도(한 변의 칸 수).
  static const List<int> gridSizeOptions = [32, 64, 128, 256];

  /// 빈 셀
  static const int emptyCell = 0;

  /// 프로젝트 클래스 목록에 없는 클래스로 칠해진 셀(보존만 하고 회색으로 표시)
  static const int unknownClassCell = -1;

  int _preferredGridSize;

  /// 현재 항목의 해상도. 칠해진 라벨이 있으면 그 해상도, 없으면 마지막으로 고른 해상도.
  int get gridSize {
    final raw = _rawSegmentation;
    return raw != null && raw.isNotEmpty ? raw.gridSize : _preferredGridSize;
  }

  String? _selectedClass;
  String? get selectedClass => _selectedClass;

  bool _isErasing = false;
  bool get isErasing => _isErasing;

  final Set<(int, int)> _stroke = {};

  /// 브러시 지름(칸 수, 1~[maxBrushSize]). 원형이며 3 이하는 정사각형과 같습니다.
  static const int maxBrushSize = 32;
  int _brushSize;
  int get brushSize => _brushSize;

  /// 마스크 표시 불투명도(0.1~1.0). 표시 전용이며 저장하지 않습니다.
  double _maskOpacity = 0.6;
  double get maskOpacity => _maskOpacity;

  // 현재 항목의 실행 취소/다시 실행 기록. 항목을 옮기면 비웁니다.
  final List<SegmentationData> _undo = [];
  final List<SegmentationData> _redo = [];
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  /// 진행 중인(아직 저장되지 않은) stroke의 셀들.
  Set<(int, int)> get pendingStroke => Set.unmodifiable(_stroke);

  @override
  Future<void> postInitialize() async {
    if (_selectedClass == null && project.classes.isNotEmpty) {
      _selectedClass = project.classes.first;
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 도구 · 이미지 샘플
  // ───────────────────────────────────────────────────────────────────────────

  SegTool _tool = SegTool.brush;
  SegTool get tool => _tool;

  void setTool(SegTool t) {
    if (_tool == t) return;
    _tool = t;
    _clearEdge();
    _endSmart();
    notify();
  }

  /// 색 기준 채우기의 허용 범위(0~1).
  double _tolerance = 0.12;
  double get tolerance => _tolerance;
  void setTolerance(double v) {
    _tolerance = v.clamp(0.0, 1.0);
    notify();
  }

  /// true면 이미지 색 기준, false면 칠한 마스크 기준으로 채웁니다(이미지가 없으면 항상 마스크 기준).
  bool _fillByColor = true;
  bool get fillByColor => _fillByColor;
  void setFillByColor(bool v) {
    _fillByColor = v;
    notify();
  }

  GridImage? _gridImage;

  /// 현재 항목 이미지를 현재 해상도로 줄인 것(위젯이 계산해 넣어 줌). 해상도가 다르면 null.
  GridImage? get gridImage => _gridImage != null && _gridImage!.size == gridSize ? _gridImage : null;
  void setGridImage(GridImage? img) {
    _gridImage = img;
    notify();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // AI 선택
  // ───────────────────────────────────────────────────────────────────────────

  PointSegmenter? _smartSegmenter;

  /// 누른 점의 영역을 찾아 주는 함수(화면이 이 기기의 모델과 이어 줌). 없으면 AI 선택 도구를 숨깁니다.
  PointSegmenter? get smartSegmenter => _smartSegmenter;
  bool get smartAvailable => _smartSegmenter != null;

  /// 화면을 그리는 중에 불러도 되도록, 쓸 수 있는지가 바뀔 때만 다음 프레임에 알립니다.
  void setSmartSegmenter(PointSegmenter? s) {
    final changed = (s == null) != (_smartSegmenter == null);
    _smartSegmenter = s;
    if (s == null && _tool == SegTool.smart) _tool = SegTool.brush;
    if (changed) Future.microtask(notify);
  }

  bool _smartBusy = false;
  bool get smartBusy => _smartBusy;
  String? _smartError;
  String? get smartError => _smartError;

  /// 지금 다듬는 물체의 점들. 점을 더할 때마다 같은 물체 영역을 다시 찾아 바꿔 칠합니다.
  final List<SmartPoint> _smartPoints = [];
  List<SmartPoint> get smartPoints => List.unmodifiable(_smartPoints);

  /// 첫 점을 누르기 전의 상태(이 물체를 다시 칠할 때 여기서 시작). null이면 다듬는 물체 없음.
  SegmentationData? _smartBase;
  bool get smartActive => _smartBase != null;

  /// 터치용: 누르는 점을 "빼기"로(데스크톱은 Shift·Alt+클릭).
  bool _smartExclude = false;
  bool get smartExclude => _smartExclude;
  void setSmartExclude(bool v) {
    _smartExclude = v;
    notify();
  }

  /// (x, y) 칸을 누릅니다. 첫 점은 물체를 찾아 선택한 클래스로 칠하고(지우개면 지움),
  /// 다음 점부터는 포함(더하기)·제외(빼기) 점을 더해 같은 물체를 다시 찾아 바꿔 칠합니다.
  /// [exclude]가 null이면 [smartExclude]를 따릅니다. 첫 점은 항상 포함.
  Future<void> smartAt(int x, int y, {bool? exclude}) async {
    if (!_inBounds(x, y)) return;
    final n = gridSize;
    final include = _smartBase == null || !(exclude ?? _smartExclude);
    await _runSmart([..._smartPoints, (x: (x + 0.5) / n, y: (y + 0.5) / n, include: include)]);
  }

  /// 마지막 점을 뺍니다. 점이 하나뿐이면 이 물체를 취소합니다.
  Future<void> smartUndoPoint() async {
    if (_smartPoints.length <= 1) return cancelSmart();
    await _runSmart(_smartPoints.sublist(0, _smartPoints.length - 1));
  }

  /// 이 물체를 확정하고 다음 물체로(칠한 것은 그대로).
  void finishSmart() {
    if (_smartBase == null) return;
    _endSmart();
    notify();
  }

  /// 이 물체를 칠하기 전으로 되돌립니다.
  Future<void> cancelSmart() async {
    final base = _smartBase;
    if (base == null || _smartBusy) return;
    _endSmart();
    if (_undo.isNotEmpty) _undo.removeLast();
    await applyInput(base);
  }

  void _endSmart() {
    _smartPoints.clear();
    _smartBase = null;
  }

  Future<void> _runSmart(List<SmartPoint> points) async {
    final seg = _smartSegmenter;
    if (seg == null || _smartBusy || points.isEmpty) return;
    final n = gridSize;
    final index = currentIndex;
    final base = _smartBase ?? currentSegmentation;
    final fresh = _smartBase == null;
    _smartBusy = true;
    _smartError = null;
    notify();
    try {
      final cells = await seg(points, n);
      // 기다리는 사이 항목·해상도가 바뀌었거나 다른 편집으로 끝났으면 버립니다.
      if (currentIndex != index || gridSize != n || (!fresh && _smartBase != base) || (fresh && _smartBase != null)) return;
      if (!_isErasing && _selectedClass == null) return;
      final cleared = base.removePixels(cells);
      final next = _isErasing ? cleared : cleared.addPixels(cells, _selectedClass!);
      if (fresh) {
        if (cells.isEmpty) return;
        _undo.add(currentSegmentation);
        _smartBase = base;
      }
      _redo.clear();
      _smartPoints
        ..clear()
        ..addAll(points);
      await applyInput(next);
    } catch (e) {
      _smartError = '$e';
    } finally {
      _smartBusy = false;
      notify();
    }
  }

  @override
  Future<void> postMove() async {
    _smartError = null;
    _endSmart();
    _stroke.clear();
    _last = null;
    _gridImage = null;
    _clearEdge();
    _undo.clear();
    _redo.clear();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 도구 선택
  // ───────────────────────────────────────────────────────────────────────────

  void setSelectedClass(String classLabel) {
    _selectedClass = classLabel;
    _isErasing = false;
    _endSmart();
    notify();
  }

  void setErasing(bool value) {
    _isErasing = value;
    _endSmart();
    notify();
  }

  void setBrushSize(int size) {
    final next = size.clamp(1, maxBrushSize);
    if (next == _brushSize) return;
    _brushSize = next;
    notify();
  }

  void setMaskOpacity(double value) {
    _maskOpacity = value.clamp(0.1, 1.0);
    notify();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 라벨 ↔ 그리드
  // ───────────────────────────────────────────────────────────────────────────

  SegmentationData? get _rawSegmentation {
    final v = currentLabel?.label;
    return v is SegmentationData ? v : null;
  }

  SegmentationData get currentSegmentation {
    final raw = _rawSegmentation;
    return raw != null && raw.isNotEmpty ? raw : SegmentationData(segments: const {}, gridSize: _preferredGridSize);
  }

  /// 해상도를 바꿉니다. 칠해진 라벨이 있으면 새 해상도로 옮겨 저장합니다(실행 취소 가능).
  Future<void> setGridSize(int size) async {
    if (size < 1) return;
    // 화면에서의 브러시 크기가 비슷하게 유지되도록 비율대로 바꿉니다.
    final old = gridSize;
    if (old != size) _brushSize = (_brushSize * size / old).round().clamp(1, maxBrushSize);
    _preferredGridSize = size;
    _stroke.clear();
    _last = null;
    _clearEdge();
    final seg = currentSegmentation;
    if (seg.isNotEmpty && seg.gridSize != size) {
      await _applyEdit(seg.resample(size));
    } else {
      notify();
    }
  }

  // labelGrid는 같은 라벨·해상도에 대해 한 번만 계산합니다(드래그 중 매 프레임 다시 만들지 않도록).
  Object? _gridKey;
  List<List<int>>? _gridCache;

  /// 셀 값: [emptyCell], 클래스 인덱스+1, 또는 [unknownClassCell].
  List<List<int>> get labelGrid {
    final key = (_rawSegmentation, gridSize, project.classes.length);
    if (_gridCache != null && _gridKey == key) return _gridCache!;
    final grid = _buildGrid();
    _gridKey = key;
    return _gridCache = grid;
  }

  List<List<int>> _buildGrid() {
    final n = gridSize;
    final grid = List.generate(n, (_) => List.filled(n, emptyCell));
    for (final segment in currentSegmentation.segments.values) {
      final idx = project.classes.indexOf(segment.classLabel);
      final value = idx < 0 ? unknownClassCell : idx + 1;
      for (final (x, y) in segment.indices) {
        if (_inBounds(x, y)) grid[y][x] = value;
      }
    }
    return grid;
  }

  bool _inBounds(int x, int y) {
    final n = gridSize;
    return x >= 0 && y >= 0 && x < n && y < n;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Stroke 편집
  // ───────────────────────────────────────────────────────────────────────────

  (int, int)? _last;

  void beginStroke() {
    _stroke.clear();
    _last = null;
  }

  /// 그리던 획을 저장하지 않고 버립니다(두 손가락 확대·길게 누르기로 바뀐 경우).
  void cancelStroke() {
    if (_stroke.isEmpty && _last == null) return;
    _stroke.clear();
    _last = null;
    notify();
  }

  /// 드래그 중 브러시 범위의 셀을 stroke에 추가합니다(저장하지 않음).
  /// 브러시는 (x, y)를 중심으로 한 지름 [brushSize]의 원입니다.
  void paintCell(int x, int y) {
    if (_stamp(x, y)) notify();
  }

  /// 이전 위치에서 (x, y)까지 선을 따라 칠합니다. 첫 호출은 [paintCell]과 같습니다.
  void paintTo(int x, int y) {
    final from = _last ?? (x, y);
    _last = (x, y);
    var (cx, cy) = from;
    final dx = (x - cx).abs(), dy = -(y - cy).abs();
    final sx = cx < x ? 1 : -1, sy = cy < y ? 1 : -1;
    var err = dx + dy;
    var changed = false;
    while (true) {
      if (_stamp(cx, cy)) changed = true;
      if (cx == x && cy == y) break;
      final e2 = 2 * err;
      if (e2 >= dy) {
        err += dy;
        cx += sx;
      }
      if (e2 <= dx) {
        err += dx;
        cy += sy;
      }
    }
    if (changed) notify();
  }

  bool _stamp(int x, int y) {
    if (!_isErasing && _selectedClass == null) return false;
    final s = _brushSize;
    final start = -((s - 1) ~/ 2);
    final c = start + (s - 1) / 2;
    final r2 = (s / 2) * (s / 2) + 0.25;
    var changed = false;
    for (var dy = start; dy < start + s; dy++) {
      for (var dx = start; dx < start + s; dx++) {
        if (s > 3 && (dx - c) * (dx - c) + (dy - c) * (dy - c) > r2) continue;
        if (_inBounds(x + dx, y + dy) && _stroke.add((x + dx, y + dy))) changed = true;
      }
    }
    return changed;
  }

  /// stroke를 라벨에 반영하고 한 번 저장합니다.
  Future<void> endStroke() async {
    if (_stroke.isEmpty) return;
    final cells = Set<(int, int)>.from(_stroke);
    _stroke.clear();
    _last = null;
    await _applyCells(cells);
  }

  /// 칸들을 선택한 클래스로 칠하거나(지우개면 지움) 한 번 저장합니다.
  Future<void> _applyCells(Set<(int, int)> cells) async {
    if (cells.isEmpty || (!_isErasing && _selectedClass == null)) return;
    final cleared = currentSegmentation.removePixels(cells);
    final next = _isErasing ? cleared : cleared.addPixels(cells, _selectedClass!);
    await _applyEdit(next);
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 점 기반 확산 채우기
  // ───────────────────────────────────────────────────────────────────────────

  /// (x, y)에서 퍼져 채웁니다. 이미지가 있고 색 기준이면 비슷한 색으로, 아니면 같은 마스크 값 영역으로.
  Future<void> fillAt(int x, int y) async {
    if (!_inBounds(x, y)) return;
    final img = gridImage;
    final cells = img != null && _fillByColor ? floodFillByColor(img, x, y, _tolerance) : floodFillByMask(labelGrid, x, y);
    await _applyCells(cells);
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 엣지 따기
  // ───────────────────────────────────────────────────────────────────────────

  final List<(int, int)> _anchors = [];
  final List<int> _segmentStarts = []; // 각 점을 추가하기 직전의 _edgePath 길이
  final List<(int, int)> _edgePath = [];
  List<(int, int)> _edgePreview = const [];
  (int, int)? _hoverCell;

  List<(int, int)> get edgeAnchors => List.unmodifiable(_anchors);
  List<(int, int)> get edgePath => List.unmodifiable(_edgePath);
  List<(int, int)> get edgePreview => _edgePreview;
  bool get isTracing => _anchors.isNotEmpty;

  /// 첫 점에 이만큼(칸) 가까이 누르면 닫습니다.
  int get _closeRadius => (gridSize ~/ 48).clamp(1, 6);

  /// 점을 추가합니다. 점이 3개 이상이고 첫 점 근처를 누르면 닫고 안쪽을 채웁니다.
  Future<void> edgeClick(int x, int y) async {
    final p = (x.clamp(0, gridSize - 1), y.clamp(0, gridSize - 1));
    if (_anchors.length >= 3) {
      final f = _anchors.first;
      if ((f.$1 - p.$1).abs() <= _closeRadius && (f.$2 - p.$2).abs() <= _closeRadius) {
        await closeEdge();
        return;
      }
    }
    _segmentStarts.add(_edgePath.length);
    if (_anchors.isEmpty) {
      _edgePath.add(p);
    } else {
      _edgePath.addAll(liveWirePath(gridImage, _anchors.last, p).skip(1));
    }
    _anchors.add(p);
    _edgePreview = const [];
    notify();
  }

  /// 마지막 점에서 마우스 위치까지 경계를 따라가는 미리보기 선.
  void edgeHover(int x, int y) {
    if (_anchors.isEmpty) return;
    final p = (x.clamp(0, gridSize - 1), y.clamp(0, gridSize - 1));
    if (p == _hoverCell) return;
    _hoverCell = p;
    _edgePreview = liveWirePath(gridImage, _anchors.last, p);
    notify();
  }

  /// 마지막 점을 취소합니다. 점이 없으면 false.
  bool removeLastAnchor() {
    if (_anchors.isEmpty) return false;
    _anchors.removeLast();
    _edgePath.removeRange(_segmentStarts.removeLast(), _edgePath.length);
    _edgePreview = const [];
    _hoverCell = null;
    notify();
    return true;
  }

  /// 외곽선을 닫고(마지막 점 → 첫 점도 경계를 따라) 안쪽을 채웁니다. 점이 3개 미만이면 아무것도 하지 않습니다.
  Future<void> closeEdge() async {
    if (_anchors.length < 3) return;
    final outline = [..._edgePath, ...liveWirePath(gridImage, _anchors.last, _anchors.first).skip(1)];
    final cells = fillPolygon(outline, gridSize);
    _clearEdge();
    notify();
    await _applyCells(cells);
  }

  void cancelEdge() {
    if (_anchors.isEmpty) return;
    _clearEdge();
    notify();
  }

  void _clearEdge() {
    _anchors.clear();
    _segmentStarts.clear();
    _edgePath.clear();
    _edgePreview = const [];
    _hoverCell = null;
  }

  /// 현재 데이터의 마스크를 모두 지웁니다(실행 취소 가능).
  Future<void> clearLabels() async {
    _stroke.clear();
    if (currentSegmentation.segments.isEmpty) return;
    await _applyEdit(SegmentationData(segments: const {}, gridSize: gridSize));
  }

  Future<void> undo() async {
    if (_undo.isEmpty) return;
    _endSmart();
    _redo.add(currentSegmentation);
    await applyInput(_undo.removeLast());
  }

  Future<void> redo() async {
    if (_redo.isEmpty) return;
    _endSmart();
    _undo.add(currentSegmentation);
    await applyInput(_redo.removeLast());
  }

  /// 편집 전 상태를 기록한 뒤 반영합니다. 새 편집은 다시 실행 기록을 지웁니다.
  Future<void> _applyEdit(SegmentationData next) async {
    _endSmart();
    _undo.add(currentSegmentation);
    _redo.clear();
    await applyInput(next);
  }
}

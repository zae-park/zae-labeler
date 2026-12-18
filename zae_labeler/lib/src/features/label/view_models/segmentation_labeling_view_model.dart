// lib/src/features/label/view_models/segmentation_labeling_view_model.dart
import 'package:zae_labeler/src/core/models/label/label_model.dart';

import 'labeling_view_model.dart';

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

  @override
  Future<void> postMove() async {
    _stroke.clear();
    _last = null;
    _undo.clear();
    _redo.clear();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 도구 선택
  // ───────────────────────────────────────────────────────────────────────────

  void setSelectedClass(String classLabel) {
    _selectedClass = classLabel;
    _isErasing = false;
    notify();
  }

  void setErasing(bool value) {
    _isErasing = value;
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

    final cleared = currentSegmentation.removePixels(cells);
    final next = _isErasing ? cleared : cleared.addPixels(cells, _selectedClass!);
    await _applyEdit(next);
  }

  /// 현재 데이터의 마스크를 모두 지웁니다(실행 취소 가능).
  Future<void> clearLabels() async {
    _stroke.clear();
    if (currentSegmentation.segments.isEmpty) return;
    await _applyEdit(SegmentationData(segments: const {}, gridSize: gridSize));
  }

  Future<void> undo() async {
    if (_undo.isEmpty) return;
    _redo.add(currentSegmentation);
    await applyInput(_undo.removeLast());
  }

  Future<void> redo() async {
    if (_redo.isEmpty) return;
    _undo.add(currentSegmentation);
    await applyInput(_redo.removeLast());
  }

  /// 편집 전 상태를 기록한 뒤 반영합니다. 새 편집은 다시 실행 기록을 지웁니다.
  Future<void> _applyEdit(SegmentationData next) async {
    _undo.add(currentSegmentation);
    _redo.clear();
    await applyInput(next);
  }
}

// lib/src/features/label/application/view_models/polygon_labeling_view_model.dart
import 'package:zae_labeler/src/core/models/label/label_model.dart';

import 'labeling_view_model.dart';

/// 폴리곤 라벨링 VM.
/// - 저장된 라벨 = 현재 데이터의 다각형 목록([polygons]). 좌표는 이미지 대비 비율(0~1).
/// - 그리는 중인 도형([draft])은 저장하지 않고 들고 있다가, 닫을 때([finishDraft]) 한 번 저장합니다.
/// - 실행 취소/다시 실행은 항목마다(옮기면 비움).
class PolygonLabelingViewModel extends LabelingViewModel implements MarkTagging {
  PolygonLabelingViewModel({required super.project, required super.storageHelper, required super.labelUseCases, super.dataManager, super.files});

  /// 이보다 작은 도형(넓이 비율)은 실수로 보고 만들지 않습니다.
  static const minArea = 0.00002;

  String? _selectedClass;
  String? get selectedClass => _selectedClass;

  int? _selected;
  int? get selectedPolygon => (_selected != null && _selected! < polygons.length) ? _selected : null;

  List<NormPoint> _draft = const [];

  /// 그리는 중인 도형의 꼭짓점(없으면 빈 목록).
  List<NormPoint> get draft => _draft;
  bool get isDrawing => _draft.isNotEmpty;
  bool get canFinishDraft => _draft.length >= PolygonShape.minPoints;

  final List<List<PolygonShape>> _undo = [];
  final List<List<PolygonShape>> _redo = [];
  bool get canUndo => _undo.isNotEmpty || isDrawing;
  bool get canRedo => _redo.isNotEmpty;

  List<PolygonShape> get polygons {
    final l = currentLabel;
    return l is PolygonLabelModel ? l.polygons : const [];
  }

  int classIndexOf(String classLabel) => project.classes.indexOf(classLabel);

  @override
  Future<void> postInitialize() async {
    if (_selectedClass == null && project.classes.isNotEmpty) _selectedClass = project.classes.first;
  }

  @override
  Future<void> postMove() async {
    _selected = null;
    _draft = const [];
    _undo.clear();
    _redo.clear();
  }

  // ── 선택 ──

  /// 그릴 클래스를 고릅니다. 도형을 선택해 두었으면 그 도형의 클래스도 바꿉니다.
  Future<void> setSelectedClass(String classLabel) async {
    _selectedClass = classLabel;
    final i = selectedPolygon;
    if (i != null && polygons[i].classLabel != classLabel) {
      await _apply([for (var k = 0; k < polygons.length; k++) k == i ? polygons[k].copyWith(classLabel: classLabel) : polygons[k]]);
    } else {
      notify();
    }
  }

  void selectPolygon(int? index) {
    _selected = (index != null && index >= 0 && index < polygons.length) ? index : null;
    if (_selected != null) _draft = const [];
    notify();
  }

  /// (x, y)를 품은 도형 중 가장 위(나중에 그린 것) 번호.
  int? polygonAt(double x, double y) {
    for (var i = polygons.length - 1; i >= 0; i--) {
      if (polygons[i].contains(x, y)) return i;
    }
    return null;
  }

  // ── 그리기 ──

  void addDraftPoint(double x, double y) {
    if (_selectedClass == null) return;
    _selected = null;
    _draft = List.unmodifiable([..._draft, NormPoint.clamped(x, y)]);
    notify();
  }

  void removeLastDraftPoint() {
    if (_draft.isEmpty) return;
    _draft = List.unmodifiable(_draft.sublist(0, _draft.length - 1));
    notify();
  }

  void cancelDraft() {
    if (_draft.isEmpty) return;
    _draft = const [];
    notify();
  }

  /// 그리던 도형을 닫아 저장합니다. 점이 모자라거나 너무 작으면 false(그리던 것은 그대로).
  Future<bool> finishDraft() async {
    final c = _selectedClass;
    if (c == null || !canFinishDraft) return false;
    final shape = PolygonShape(classLabel: c, points: _draft);
    if (shape.area < minArea) return false;
    _draft = const [];
    await _apply([...polygons, shape]);
    _selected = polygons.length - 1;
    notify();
    return true;
  }

  // ── 편집 ──

  /// 옮기거나 꼭짓점을 고친 도형을 반영합니다.
  Future<void> updatePolygon(int index, PolygonShape next) async {
    if (index < 0 || index >= polygons.length || polygons[index] == next || !next.isValid) return;
    await _apply([for (var k = 0; k < polygons.length; k++) k == index ? next : polygons[k]]);
  }

  /// 선택한 도형의 꼭짓점 하나를 지웁니다(3개 미만이 되면 지우지 않음).
  Future<void> deleteVertex(int index, int vertex) async {
    if (index < 0 || index >= polygons.length) return;
    final g = polygons[index];
    if (g.points.length <= PolygonShape.minPoints || vertex < 0 || vertex >= g.points.length) return;
    await updatePolygon(index, g.copyWith(points: [...g.points]..removeAt(vertex)));
  }

  Future<void> deletePolygon(int index) async {
    if (index < 0 || index >= polygons.length) return;
    _selected = null;
    await _apply([...polygons]..removeAt(index));
  }

  Future<void> deleteSelected() async {
    final i = selectedPolygon;
    if (i != null) await deletePolygon(i);
  }

  Future<void> clearPolygons() async {
    _draft = const [];
    if (polygons.isEmpty) return notify();
    _selected = null;
    await _apply(const []);
  }

  /// 그리는 중이면 마지막 점을 지우고, 아니면 저장된 변경을 되돌립니다.
  Future<void> undo() async {
    if (isDrawing) return removeLastDraftPoint();
    if (_undo.isEmpty) return;
    _redo.add(polygons);
    _selected = null;
    await applyInput(_undo.removeLast());
  }

  Future<void> redo() async {
    if (_redo.isEmpty) return;
    _undo.add(polygons);
    _selected = null;
    await applyInput(_redo.removeLast());
  }

  Future<void> _apply(List<PolygonShape> next) async {
    _undo.add(polygons);
    _redo.clear();
    await applyInput(next);
  }

  // ── 태그 ──

  @override
  List<String> get tagVocabulary => project.tags;

  @override
  List<String>? get selectedMarkTags {
    final i = selectedPolygon;
    return i == null ? null : polygons[i].tags;
  }

  @override
  Future<void> toggleSelectedTag(String tag) async {
    final i = selectedPolygon;
    if (i == null || !project.tags.contains(tag)) return;
    final t = toggleTag(polygons[i].tags, tag);
    await _apply([for (var k = 0; k < polygons.length; k++) k == i ? polygons[k].copyWith(tags: t) : polygons[k]]);
  }
}

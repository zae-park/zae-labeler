// lib/src/features/label/application/view_models/bounding_box_labeling_view_model.dart
import 'package:zae_labeler/src/core/models/label/label_model.dart';

import 'labeling_view_model.dart';

/// 바운딩 박스 라벨링 VM.
/// - 라벨의 단일 소스는 현재 데이터의 상자 목록([boxes]). 좌표는 이미지 대비 비율(0~1).
/// - 끌기 도중의 미리보기는 화면이 들고 있고, 손을 떼면 [addBox]/[updateBox]로 한 번 저장합니다.
/// - 실행 취소/다시 실행은 항목마다(옮기면 비움).
class BoundingBoxLabelingViewModel extends LabelingViewModel implements MarkTagging {
  BoundingBoxLabelingViewModel({required super.project, required super.storageHelper, required super.labelUseCases, super.dataManager, super.files});

  /// 이보다 작은 상자(비율)는 실수로 보고 만들지 않습니다.
  static const minSize = 0.005;

  String? _selectedClass;
  String? get selectedClass => _selectedClass;

  int? _selected;

  /// 선택한 상자 번호(없으면 null).
  int? get selectedBox => (_selected != null && _selected! < boxes.length) ? _selected : null;

  final List<List<BoundingBox>> _undo = [];
  final List<List<BoundingBox>> _redo = [];
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  List<BoundingBox> get boxes {
    final l = currentLabel;
    return l is BoundingBoxLabelModel ? l.boxes : const [];
  }

  int classIndexOf(String classLabel) => project.classes.indexOf(classLabel);

  @override
  Future<void> postInitialize() async {
    if (_selectedClass == null && project.classes.isNotEmpty) _selectedClass = project.classes.first;
  }

  @override
  Future<void> postMove() async {
    _selected = null;
    _undo.clear();
    _redo.clear();
  }

  // ── 선택 ──

  /// 그릴 클래스를 고릅니다. 상자를 선택해 두었으면 그 상자의 클래스도 바꿉니다.
  Future<void> setSelectedClass(String classLabel) async {
    _selectedClass = classLabel;
    final i = selectedBox;
    if (i != null && boxes[i].classLabel != classLabel) {
      await _apply([for (var k = 0; k < boxes.length; k++) k == i ? boxes[k].copyWith(classLabel: classLabel) : boxes[k]]);
    } else {
      notify();
    }
  }

  void selectBox(int? index) {
    _selected = (index != null && index >= 0 && index < boxes.length) ? index : null;
    notify();
  }

  /// (x, y) 위의 상자 중 가장 위(나중에 그린 것) 번호.
  int? boxAt(double x, double y) {
    for (var i = boxes.length - 1; i >= 0; i--) {
      if (boxes[i].contains(x, y)) return i;
    }
    return null;
  }

  // ── 편집 ──

  /// 새 상자(현재 클래스). 너무 작으면 만들지 않고 false.
  Future<bool> addBox(double x1, double y1, double x2, double y2) async {
    final c = _selectedClass;
    if (c == null) return false;
    final b = BoundingBox.fromCorners(c, x1, y1, x2, y2);
    if (b.w < minSize || b.h < minSize) return false;
    await _apply([...boxes, b]);
    _selected = boxes.length - 1;
    notify();
    return true;
  }

  /// 옮기거나 크기를 바꾼 상자를 반영합니다.
  Future<void> updateBox(int index, BoundingBox next) async {
    if (index < 0 || index >= boxes.length || boxes[index] == next) return;
    if (next.w < minSize || next.h < minSize) return;
    await _apply([for (var k = 0; k < boxes.length; k++) k == index ? next : boxes[k]]);
  }

  Future<void> deleteBox(int index) async {
    if (index < 0 || index >= boxes.length) return;
    _selected = null;
    await _apply([...boxes]..removeAt(index));
  }

  Future<void> deleteSelected() async {
    final i = selectedBox;
    if (i != null) await deleteBox(i);
  }

  Future<void> clearBoxes() async {
    if (boxes.isEmpty) return;
    _selected = null;
    await _apply(const []);
  }

  Future<void> undo() async {
    if (_undo.isEmpty) return;
    _redo.add(boxes);
    _selected = null;
    await applyInput(_undo.removeLast());
  }

  Future<void> redo() async {
    if (_redo.isEmpty) return;
    _undo.add(boxes);
    _selected = null;
    await applyInput(_redo.removeLast());
  }

  Future<void> _apply(List<BoundingBox> next) async {
    _undo.add(boxes);
    _redo.clear();
    await applyInput(next);
  }

  // ── 태그 ──

  @override
  List<String> get tagVocabulary => project.tags;

  @override
  List<String>? get selectedMarkTags {
    final i = selectedBox;
    return i == null ? null : boxes[i].tags;
  }

  @override
  Future<void> toggleSelectedTag(String tag) async {
    final i = selectedBox;
    if (i == null || !project.tags.contains(tag)) return;
    final t = toggleTag(boxes[i].tags, tag);
    await _apply([for (var k = 0; k < boxes.length; k++) k == i ? boxes[k].copyWith(tags: t) : boxes[k]]);
  }
}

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

  int? _lastAdded;

  /// 방금 그린 상자(선택하지 않고 클래스 꼬리표만 붙여 둠). 다음 동작을 하면 사라집니다.
  int? get lastAddedBox => (_lastAdded != null && _lastAdded! < boxes.length) ? _lastAdded : null;

  /// 화면에 "이 상자로 확대"를 요청합니다. [focusTick]이 바뀔 때마다 [focusTarget]으로 확대(null이면 맞춤).
  int _focusTick = 0;
  int get focusTick => _focusTick;
  int? _focusTarget;
  int? get focusTarget => _focusTarget;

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
    _lastAdded = null;
    _focusTarget = null;
    _undo.clear();
    _redo.clear();
  }

  // ── 선택 ──

  /// 클래스를 고릅니다. 상자를 선택해 두었으면 그 상자의 클래스를 바꾸고, 아니면 다음에 그릴 클래스가 됩니다.
  /// (어느 쪽이든 마지막에 쓴 클래스가 다음 상자의 클래스가 됩니다.)
  Future<void> setSelectedClass(String classLabel) async {
    final i = selectedBox;
    if (i != null) return setBoxClass(i, classLabel);
    _selectedClass = classLabel;
    notify();
  }

  /// [index] 상자의 클래스를 바꿉니다(선택하지 않고도: 방금 그린 상자의 꼬리표 등).
  Future<void> setBoxClass(int index, String classLabel) async {
    if (index < 0 || index >= boxes.length) return;
    _selectedClass = classLabel;
    if (boxes[index].classLabel == classLabel) return notify();
    await _apply([for (var k = 0; k < boxes.length; k++) k == index ? boxes[k].copyWith(classLabel: classLabel) : boxes[k]]);
  }

  void selectBox(int? index) {
    _selected = (index != null && index >= 0 && index < boxes.length) ? index : null;
    _lastAdded = null;
    notify();
  }

  /// 방금 그린 상자의 꼬리표를 거둡니다(다음 상자를 그리기 시작할 때 등).
  void dismissLastAdded() {
    if (_lastAdded == null) return;
    _lastAdded = null;
    notify();
  }

  /// (x, y) 위의 상자 번호들. 작은 상자부터(겹쳐 있으면 안쪽 물체를 먼저 고르게).
  List<int> boxesAt(double x, double y) {
    final hits = [
      for (var i = 0; i < boxes.length; i++)
        if (boxes[i].contains(x, y)) i,
    ];
    hits.sort((a, b) => boxes[a].area.compareTo(boxes[b].area));
    return hits;
  }

  /// (x, y) 위의 상자 중 가장 작은 것.
  int? boxAt(double x, double y) {
    final hits = boxesAt(x, y);
    return hits.isEmpty ? null : hits.first;
  }

  /// 상자를 하나씩 차례로 고르며 그 상자로 확대합니다(AI 초벌 검토 등). 끝을 지나면 선택을 풀고 맞춤으로 돌아가 false.
  bool selectNextBox({bool backwards = false}) {
    if (boxes.isEmpty) return false;
    final cur = selectedBox;
    final next = cur == null ? (backwards ? boxes.length - 1 : 0) : cur + (backwards ? -1 : 1);
    final inRange = next >= 0 && next < boxes.length;
    _selected = inRange ? next : null;
    _lastAdded = null;
    requestFocus(_selected);
    return inRange;
  }

  /// 화면에 [index] 상자로 확대(null이면 맞춤)를 요청합니다.
  void requestFocus(int? index) {
    _focusTarget = index;
    _focusTick++;
    notify();
  }

  // ── 편집 ──

  /// 새 상자(현재 클래스). 너무 작으면 만들지 않고 false.
  Future<bool> addBox(double x1, double y1, double x2, double y2) async {
    final c = _selectedClass;
    if (c == null) return false;
    final b = BoundingBox.fromCorners(c, x1, y1, x2, y2);
    if (b.w < minSize || b.h < minSize) return false;
    await _apply([...boxes, b]);
    // 새 상자는 선택하지 않습니다: 클래스 칩이 늘 "다음에 그릴 클래스"를 뜻하도록. 대신 꼬리표로 바로 고칠 수 있게.
    _selected = null;
    _lastAdded = boxes.length - 1;
    notify();
    return true;
  }

  /// 선택한 상자를 살짝 비켜 복제하고, 복제본을 선택합니다.
  Future<void> duplicateSelected() async {
    final i = selectedBox;
    if (i == null) return;
    final b = boxes[i];
    final dx = b.right + 0.02 <= 1 ? 0.02 : -0.02, dy = b.bottom + 0.02 <= 1 ? 0.02 : -0.02;
    await _apply([...boxes, b.movedBy(dx, dy)]);
    _selected = boxes.length - 1;
    _lastAdded = null;
    notify();
  }

  /// 선택한 상자를 비율 좌표로 살짝 옮깁니다(키보드 미세 조정).
  Future<void> nudgeSelected(double dx, double dy) async {
    final i = selectedBox;
    if (i == null) return;
    await updateBox(i, boxes[i].movedBy(dx, dy));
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
    _lastAdded = null;
    await _apply([...boxes]..removeAt(index));
  }

  Future<void> deleteSelected() async {
    final i = selectedBox;
    if (i != null) await deleteBox(i);
  }

  Future<void> clearBoxes() async {
    if (boxes.isEmpty) return;
    _selected = null;
    _lastAdded = null;
    await _apply(const []);
  }

  Future<void> undo() async {
    if (_undo.isEmpty) return;
    _redo.add(boxes);
    _selected = null;
    _lastAdded = null;
    await applyInput(_undo.removeLast());
  }

  Future<void> redo() async {
    if (_redo.isEmpty) return;
    _undo.add(boxes);
    _selected = null;
    _lastAdded = null;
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

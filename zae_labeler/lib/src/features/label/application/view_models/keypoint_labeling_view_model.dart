// lib/src/features/label/application/view_models/keypoint_labeling_view_model.dart
import 'package:zae_labeler/src/core/models/label/label_model.dart';

import 'labeling_view_model.dart';

/// 키포인트 라벨링 VM.
/// - 프로젝트 클래스 = 키포인트 이름([names], 순서대로).
/// - 저장된 라벨 = 현재 데이터의 객체 목록([instances]). 좌표는 이미지 대비 비율(0~1).
/// - [activeInstance]에 [selectedName] 점을 찍고, 찍으면 다음 빈 이름으로 넘어갑니다.
///   [activeInstance] == instances.length 이면 "새 객체"(첫 점을 찍을 때 만들어짐).
class KeypointLabelingViewModel extends LabelingViewModel {
  KeypointLabelingViewModel({required super.project, required super.storageHelper, required super.labelUseCases, super.dataManager, super.files});

  List<String> get names => project.classes;

  int _active = 0;
  int get activeInstance => _active.clamp(0, instances.length);

  String? _selectedName;
  String? get selectedName => _selectedName;

  final List<List<KeypointInstance>> _undo = [];
  final List<List<KeypointInstance>> _redo = [];
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  List<KeypointInstance> get instances {
    final l = currentLabel;
    return l is KeypointLabelModel ? l.instances.where((i) => !i.isEmpty).toList() : const [];
  }

  /// 지금 고치는 객체(새 객체면 빈 것).
  KeypointInstance get current => activeInstance < instances.length ? instances[activeInstance] : KeypointInstance.empty;

  /// 선택한 점이 이미 찍혀 있으면 그 점.
  Keypoint? get selectedPoint => _selectedName == null ? null : current[_selectedName!];

  int nameIndexOf(String name) => names.indexOf(name);

  @override
  Future<void> postInitialize() async => _resetSelection();

  @override
  Future<void> postMove() async {
    _undo.clear();
    _redo.clear();
    _resetSelection();
  }

  void _resetSelection() {
    _active = 0;
    _selectedName = _nextMissing(current, from: -1) ?? names.firstOrNull;
  }

  /// [from] 다음 이름부터 돌며 [inst]에 아직 없는 첫 이름.
  String? _nextMissing(KeypointInstance inst, {required int from}) {
    for (var k = 1; k <= names.length; k++) {
      final n = names[(from + k) % names.length];
      if (inst[n] == null) return n;
    }
    return null;
  }

  // ── 선택 ──

  void selectName(String name) {
    if (!names.contains(name)) return;
    _selectedName = name;
    notify();
  }

  /// 객체 [instance]의 [name] 점을 고릅니다(점이 없어도 그 객체의 그 이름을 고름).
  void selectPoint(int instance, String name) {
    _active = instance.clamp(0, instances.length);
    _selectedName = name;
    notify();
  }

  void selectInstance(int instance) {
    _active = instance.clamp(0, instances.length);
    _selectedName = _nextMissing(current, from: -1) ?? _selectedName ?? names.firstOrNull;
    notify();
  }

  /// 새 객체를 시작합니다(첫 점을 찍을 때 저장됨).
  void startNewInstance() {
    _active = instances.length;
    _selectedName = names.firstOrNull;
    notify();
  }

  // ── 편집 ──

  /// 선택한 이름의 점을 (x, y)에 찍고 다음 빈 이름으로 넘어갑니다.
  Future<void> placePoint(double x, double y) async {
    final name = _selectedName;
    if (name == null) return;
    final i = activeInstance;
    final existing = current[name];
    final next = current.put(Keypoint.clamped(name, x, y, visible: existing?.visible ?? true));
    final list = [...instances];
    if (i < list.length) {
      list[i] = next;
    } else {
      list.add(next);
    }
    _active = i;
    if (existing == null) _selectedName = _nextMissing(next, from: nameIndexOf(name)) ?? name;
    await _apply(list);
  }

  Future<void> movePoint(int instance, String name, double x, double y) async {
    if (instance < 0 || instance >= instances.length) return;
    final k = instances[instance][name];
    if (k == null) return;
    final moved = Keypoint.clamped(name, x, y, visible: k.visible);
    if (moved == k) return;
    await _replace(instance, instances[instance].put(moved));
  }

  Future<void> toggleHidden(int instance, String name) async {
    if (instance < 0 || instance >= instances.length) return;
    final k = instances[instance][name];
    if (k == null) return;
    await _replace(instance, instances[instance].put(k.copyWith(visible: !k.visible)));
  }

  Future<void> deletePoint(int instance, String name) async {
    if (instance < 0 || instance >= instances.length || instances[instance][name] == null) return;
    final next = instances[instance].remove(name);
    if (next.isEmpty) return deleteInstance(instance);
    _selectedName = name;
    await _replace(instance, next);
  }

  Future<void> deleteSelectedPoint() async {
    final n = _selectedName;
    if (n != null) await deletePoint(activeInstance, n);
  }

  Future<void> deleteInstance(int instance) async {
    if (instance < 0 || instance >= instances.length) return;
    final list = [...instances]..removeAt(instance);
    _active = instance.clamp(0, list.length);
    await _apply(list);
    _selectedName = _nextMissing(current, from: -1) ?? names.firstOrNull;
    notify();
  }

  Future<void> clearInstances() async {
    if (instances.isEmpty) return;
    await _apply(const []);
    _resetSelection();
    notify();
  }

  Future<void> undo() async {
    if (_undo.isEmpty) return;
    _redo.add(instances);
    await applyInput(_undo.removeLast());
    _active = _active.clamp(0, instances.length);
    notify();
  }

  Future<void> redo() async {
    if (_redo.isEmpty) return;
    _undo.add(instances);
    await applyInput(_redo.removeLast());
    _active = _active.clamp(0, instances.length);
    notify();
  }

  Future<void> _replace(int instance, KeypointInstance next) => _apply([for (var k = 0; k < instances.length; k++) k == instance ? next : instances[k]]);

  Future<void> _apply(List<KeypointInstance> next) async {
    _undo.add(instances);
    _redo.clear();
    await applyInput(next);
  }
}

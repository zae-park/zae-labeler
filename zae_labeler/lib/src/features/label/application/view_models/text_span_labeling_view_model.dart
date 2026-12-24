// lib/src/features/label/application/view_models/text_span_labeling_view_model.dart
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';

import 'labeling_view_model.dart';

/// 텍스트 구간(개체명) 라벨링 VM.
/// - 본문은 현재 데이터의 텍스트([text]). 텍스트 파일이 아니면 [hasText]가 false.
/// - 사용자가 고른 글자 범위([selection])에 클래스를 붙여 구간을 만듭니다(앞뒤 공백 제외, 겹치면 새 구간이 이김).
/// - 구간을 누르면 고르고([selectedSpan]), 클래스를 바꾸거나 지울 수 있습니다.
class TextSpanLabelingViewModel extends LabelingViewModel implements MarkTagging {
  TextSpanLabelingViewModel({required super.project, required super.storageHelper, required super.labelUseCases, super.dataManager, super.files});

  bool get hasText => currentData.fileType == FileType.text && currentData.textData != null;
  String get text => currentData.textData ?? '';

  List<EntitySpan> get spans {
    final l = currentLabel;
    return l is TextSpanLabelModel ? l.spans : const [];
  }

  String? _selectedClass;
  String? get selectedClass => _selectedClass;

  /// 고른 글자 범위 [start, end). 없으면 null.
  (int, int)? _selection;
  (int, int)? get selection => _selection;

  int? _selectedSpan;

  /// 고른 구간의 위치(목록 안 번호). 없으면 null.
  int? get selectedSpan => _selectedSpan != null && _selectedSpan! < spans.length ? _selectedSpan : null;

  final List<List<EntitySpan>> _undo = [];
  final List<List<EntitySpan>> _redo = [];
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  @override
  Future<void> postInitialize() async {
    _selectedClass ??= project.classes.firstOrNull;
  }

  @override
  Future<void> postMove() async {
    _undo.clear();
    _redo.clear();
    _selection = null;
    _selectedSpan = null;
  }

  // ── 선택 ──

  void setSelectedClass(String c) {
    if (!project.classes.contains(c)) return;
    _selectedClass = c;
    notify();
  }

  /// 본문에서 고른 범위를 기억합니다(빈 범위면 지움). 화면을 다시 그리지는 않습니다.
  void setSelection(int start, int end) {
    _selection = start == end ? null : (start < end ? (start, end) : (end, start));
  }

  void selectSpan(int? index) {
    _selectedSpan = index;
    notify();
  }

  /// [offset] 글자를 덮는 구간 번호.
  int? spanAt(int offset) {
    for (var i = 0; i < spans.length; i++) {
      if (spans[i].start <= offset && offset < spans[i].end) return i;
    }
    return null;
  }

  // ── 편집 ──

  /// 고른 범위에 [classLabel](없으면 선택한 클래스)을 붙입니다. 고른 범위가 없고 구간을 골랐으면 그 구간의 클래스를 바꿉니다.
  /// 무언가 바뀌었으면 true.
  Future<bool> tagSelection([String? classLabel]) async {
    final cls = classLabel ?? _selectedClass;
    if (cls == null || !project.classes.contains(cls)) return false;
    if (classLabel != null) _selectedClass = classLabel;
    final sel = _selection;
    if (sel == null) {
      final i = selectedSpan;
      if (i == null) {
        notify();
        return false;
      }
      if (spans[i].classLabel == cls) return false;
      await _apply([for (var k = 0; k < spans.length; k++) k == i ? spans[k].copyWith(classLabel: cls) : spans[k]]);
      return true;
    }
    final range = trimRange(text, sel.$1, sel.$2);
    _selection = null;
    if (range == null) {
      notify();
      return false;
    }
    final span = EntitySpan(start: range.$1, end: range.$2, classLabel: cls, text: text.substring(range.$1, range.$2));
    final next = putSpan(spans, span);
    await _apply(next);
    _selectedSpan = next.indexOf(span);
    notify();
    return true;
  }

  Future<void> deleteSpan(int index) async {
    if (index < 0 || index >= spans.length) return;
    _selectedSpan = null;
    await _apply([...spans]..removeAt(index));
  }

  Future<bool> deleteSelectedSpan() async {
    final i = selectedSpan;
    if (i == null) return false;
    await deleteSpan(i);
    return true;
  }

  Future<void> clearSpans() async {
    if (spans.isEmpty) return;
    _selectedSpan = null;
    await _apply(const []);
  }

  Future<void> undo() async {
    if (_undo.isEmpty) return;
    _redo.add(spans);
    _selectedSpan = null;
    await applyInput(_undo.removeLast());
  }

  Future<void> redo() async {
    if (_redo.isEmpty) return;
    _undo.add(spans);
    _selectedSpan = null;
    await applyInput(_redo.removeLast());
  }

  Future<void> _apply(List<EntitySpan> next) async {
    _undo.add(spans);
    _redo.clear();
    await applyInput(List<EntitySpan>.unmodifiable(next));
  }

  // ── 태그 ──

  @override
  List<String> get tagVocabulary => project.tags;

  @override
  List<String>? get selectedMarkTags {
    final i = selectedSpan;
    return i == null ? null : spans[i].tags;
  }

  @override
  Future<void> toggleSelectedTag(String tag) async {
    final i = selectedSpan;
    if (i == null || !project.tags.contains(tag)) return;
    final t = toggleTag(spans[i].tags, tag);
    await _apply([for (var k = 0; k < spans.length; k++) k == i ? spans[k].copyWith(tags: t) : spans[k]]);
  }
}

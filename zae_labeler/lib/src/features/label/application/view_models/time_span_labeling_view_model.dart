// lib/src/features/label/application/view_models/time_span_labeling_view_model.dart
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/data/series_report.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';

import 'labeling_view_model.dart';

/// 시계열 구간 라벨링 VM.
/// - 값은 현재 데이터의 시계열([series]). 시계열 파일이 아니면 [hasSeries]가 false.
/// - 그래프에서 끈 샘플 범위에 고른 클래스를 붙여 구간을 만듭니다(겹치면 새 구간이 이김).
/// - 구간을 누르면 고르고([selectedSpan]), 클래스를 바꾸거나 지울 수 있습니다.
class TimeSpanLabelingViewModel extends LabelingViewModel implements MarkTagging {
  TimeSpanLabelingViewModel({required super.project, required super.storageHelper, required super.labelUseCases, super.dataManager, super.files});

  bool get hasSeries => currentData.fileType == FileType.series && (currentData.seriesData?.isNotEmpty ?? false);
  List<double> get series => currentData.seriesData ?? const [];

  /// CSV 형식 보고(열을 골랐거나 칸을 건너뛰었으면 화면에 알림).
  SeriesReport? get seriesReport => currentData.seriesReport;

  List<TimeSpan> get spans {
    final l = currentLabel;
    return l is TimeSpanLabelModel ? l.spans : const [];
  }

  String? _selectedClass;
  String? get selectedClass => _selectedClass;

  int? _selectedSpan;

  /// 고른 구간의 위치(목록 안 번호). 없으면 null.
  int? get selectedSpan => _selectedSpan != null && _selectedSpan! < spans.length ? _selectedSpan : null;

  final List<List<TimeSpan>> _undo = [];
  final List<List<TimeSpan>> _redo = [];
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
    _selectedSpan = null;
  }

  // ── 선택 ──

  void selectSpan(int? index) {
    _selectedSpan = index;
    notify();
  }

  /// [index] 샘플을 덮는 구간 번호.
  int? spanAt(int index) {
    for (var i = 0; i < spans.length; i++) {
      if (spans[i].contains(index)) return i;
    }
    return null;
  }

  /// 클래스 누르기: 고른 구간이 있으면 그 구간의 클래스를 바꾸고, 없으면 다음 구간에 쓸 클래스를 고릅니다.
  Future<void> pickClass(String c) async {
    if (!project.classes.contains(c)) return;
    _selectedClass = c;
    final i = selectedSpan;
    if (i != null && spans[i].classLabel != c) {
      await _apply([for (var k = 0; k < spans.length; k++) k == i ? spans[k].copyWith(classLabel: c) : spans[k]]);
      return;
    }
    notify();
  }

  // ── 편집 ──

  /// 샘플 [a]부터 [b]까지(양끝 포함, 순서 무관)를 고른 클래스의 구간으로 만듭니다. 바뀌었으면 true.
  Future<bool> addSpan(int a, int b) async {
    final cls = _selectedClass;
    final n = series.length;
    if (cls == null || n == 0) return false;
    final lo = (a < b ? a : b).clamp(0, n - 1);
    final hi = (a < b ? b : a).clamp(0, n - 1);
    final span = TimeSpan(start: lo, end: hi + 1, classLabel: cls);
    final next = putTimeSpan(spans, span);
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

  Future<void> _apply(List<TimeSpan> next) async {
    _undo.add(spans);
    _redo.clear();
    await applyInput(List<TimeSpan>.unmodifiable(next));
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

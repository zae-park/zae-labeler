// lib/src/core/models/label/time_span_label_model.dart
//
// 시계열 구간 라벨.
// 시계열 파일 하나에 클래스가 붙은 구간 여러 개. 위치는 샘플 번호 [start, end).
import 'package:flutter/foundation.dart';

import 'base_label_model.dart';
import 'label_types.dart';
import 'mark_tags.dart';

@immutable
class TimeSpan {
  final int start;
  final int end;
  final String classLabel;

  /// 태그(속성). 프로젝트 태그 목록 중 여러 개.
  final List<String> tags;

  const TimeSpan({required this.start, required this.end, required this.classLabel, this.tags = const []});

  bool get isValid => start >= 0 && end > start;
  int get length => end - start;

  bool overlaps(TimeSpan o) => start < o.end && o.start < end;
  bool contains(int i) => start <= i && i < end;

  TimeSpan copyWith({int? start, int? end, String? classLabel, List<String>? tags}) =>
      TimeSpan(start: start ?? this.start, end: end ?? this.end, classLabel: classLabel ?? this.classLabel, tags: tags ?? this.tags);

  Map<String, dynamic> toJson() => {'start': start, 'end': end, 'class': classLabel, if (tags.isNotEmpty) 'tags': tags};

  static TimeSpan? fromJson(Object? j) {
    if (j is! Map) return null;
    final s = j['start'], e = j['end'];
    final c = j['class'] ?? j['label'];
    if (s is! num || e is! num || c is! String) return null;
    return TimeSpan(start: s.toInt(), end: e.toInt(), classLabel: c, tags: readTags(j['tags']));
  }

  @override
  bool operator ==(Object other) =>
      other is TimeSpan && other.start == start && other.end == end && other.classLabel == classLabel && sameTags(other.tags, tags);

  @override
  int get hashCode => Object.hash(start, end, classLabel, Object.hashAll(tags));

  @override
  String toString() => 'TimeSpan($start-$end $classLabel)';
}

/// 구간 목록 도우미: 시작 순 정렬, 겹치는 구간은 새 것이 이깁니다.
List<TimeSpan> putTimeSpan(List<TimeSpan> spans, TimeSpan span) {
  final kept = [
    for (final s in spans)
      if (!s.overlaps(span)) s,
    span,
  ]..sort((a, b) => a.start != b.start ? a.start - b.start : a.end - b.end);
  return List.unmodifiable(kept);
}

class TimeSpanLabelModel extends LabelModel<List<TimeSpan>> {
  TimeSpanLabelModel({required super.dataId, super.dataPath, required super.label, required super.labeledAt});

  List<TimeSpan> get spans => label ?? const [];

  @override
  LabelingMode get mode => LabelingMode.timeSeriesSpan;

  @override
  bool get isMultiClass => true;

  @override
  bool get isLabeled => spans.isNotEmpty;

  /// 페이로드: `{ "spans": [ {"start", "end", "class"} ] }` (샘플 번호, end는 포함하지 않음)
  @override
  Map<String, dynamic> toPayloadJson() => {
    'spans': [for (final s in spans) s.toJson()],
  };

  factory TimeSpanLabelModel.fromPayloadJson({required String dataId, String? dataPath, required DateTime labeledAt, required Map<String, dynamic> payload}) {
    final raw = payload['spans'];
    final list = raw is List ? [for (final e in raw) ?TimeSpan.fromJson(e)].where((s) => s.isValid).toList() : <TimeSpan>[];
    list.sort((a, b) => a.start - b.start);
    return TimeSpanLabelModel(dataId: dataId, dataPath: dataPath, labeledAt: labeledAt, label: List.unmodifiable(list));
  }
}

// lib/src/core/models/label/text_span_label_model.dart
//
// 텍스트 구간(개체명, NER) 라벨.
// 텍스트 파일 하나에 클래스가 붙은 구간 여러 개. 위치는 글자 단위(UTF-16 코드 단위) [start, end).
// 줄바꿈은 \n으로 통일한 텍스트 기준입니다(decodeText).
import 'package:flutter/foundation.dart';

import 'base_label_model.dart';
import 'label_types.dart';
import 'mark_tags.dart';

@immutable
class EntitySpan {
  final int start;
  final int end;
  final String classLabel;

  /// 구간의 글자(사람이 읽기 쉽도록 함께 저장, 확인용).
  final String text;

  /// 태그(속성). 프로젝트 태그 목록 중 여러 개.
  final List<String> tags;

  const EntitySpan({required this.start, required this.end, required this.classLabel, this.text = '', this.tags = const []});

  bool get isValid => start >= 0 && end > start;
  int get length => end - start;

  bool overlaps(EntitySpan o) => start < o.end && o.start < end;

  EntitySpan copyWith({String? classLabel, List<String>? tags}) =>
      EntitySpan(start: start, end: end, classLabel: classLabel ?? this.classLabel, text: text, tags: tags ?? this.tags);

  Map<String, dynamic> toJson() => {'start': start, 'end': end, 'class': classLabel, if (text.isNotEmpty) 'text': text, if (tags.isNotEmpty) 'tags': tags};

  static EntitySpan? fromJson(Object? j) {
    if (j is! Map) return null;
    final s = j['start'], e = j['end'];
    final c = j['class'] ?? j['label'];
    if (s is! num || e is! num || c is! String) return null;
    final t = j['text'];
    return EntitySpan(start: s.toInt(), end: e.toInt(), classLabel: c, text: t is String ? t : '', tags: readTags(j['tags']));
  }

  @override
  bool operator ==(Object other) =>
      other is EntitySpan && other.start == start && other.end == end && other.classLabel == classLabel && sameTags(other.tags, tags);

  @override
  int get hashCode => Object.hash(start, end, classLabel, Object.hashAll(tags));

  @override
  String toString() => 'EntitySpan($start-$end $classLabel "$text")';
}

/// 구간 목록 도우미: 시작 위치 순 정렬, 겹치는 구간은 새 것이 이깁니다.
List<EntitySpan> putSpan(List<EntitySpan> spans, EntitySpan span) {
  final kept = [
    for (final s in spans)
      if (!s.overlaps(span)) s,
    span,
  ]..sort((a, b) => a.start != b.start ? a.start - b.start : a.end - b.end);
  return List.unmodifiable(kept);
}

/// [text]에서 [start, end) 구간의 앞뒤 공백을 걷어냅니다. 남는 글자가 없으면 null.
(int, int)? trimRange(String text, int start, int end) {
  var s = start.clamp(0, text.length), e = end.clamp(0, text.length);
  if (s > e) (s, e) = (e, s);
  while (s < e && _isSpace(text.codeUnitAt(s))) {
    s++;
  }
  while (e > s && _isSpace(text.codeUnitAt(e - 1))) {
    e--;
  }
  return s < e ? (s, e) : null;
}

bool _isSpace(int c) => c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D || c == 0xA0 || c == 0x3000;

class TextSpanLabelModel extends LabelModel<List<EntitySpan>> {
  TextSpanLabelModel({required super.dataId, super.dataPath, required super.label, required super.labeledAt});

  List<EntitySpan> get spans => label ?? const [];

  @override
  LabelingMode get mode => LabelingMode.textSpan;

  @override
  bool get isMultiClass => true;

  @override
  bool get isLabeled => spans.isNotEmpty;

  /// 페이로드: `{ "spans": [ {"start", "end", "class", "text"?} ] }`
  @override
  Map<String, dynamic> toPayloadJson() => {
    'spans': [for (final s in spans) s.toJson()],
  };

  factory TextSpanLabelModel.fromPayloadJson({required String dataId, String? dataPath, required DateTime labeledAt, required Map<String, dynamic> payload}) {
    final raw = payload['spans'];
    final list = raw is List ? [for (final e in raw) ?EntitySpan.fromJson(e)].where((s) => s.isValid).toList() : <EntitySpan>[];
    list.sort((a, b) => a.start - b.start);
    return TextSpanLabelModel(dataId: dataId, dataPath: dataPath, labeledAt: labeledAt, label: List.unmodifiable(list));
  }
}

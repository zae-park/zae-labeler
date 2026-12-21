// lib/src/core/models/label/mark_tags.dart
//
// 표시(상자·다각형·구간)마다 붙이는 태그(속성).
// 클래스는 표시마다 하나, 태그는 프로젝트의 태그 목록에서 여러 개(예: occluded, truncated, uncertain).
// JSON에는 태그가 있을 때만 `"tags": [...]`를 넣어, 태그를 쓰지 않는 기존 데이터·내보내기는 바뀌지 않습니다.

/// JSON 값 → 태그 목록(문자열만, 중복 제거, 순서 유지). 없으면 빈 목록.
List<String> readTags(Object? v) {
  if (v is! List) return const [];
  final out = <String>[];
  for (final t in v) {
    if (t is String && t.isNotEmpty && !out.contains(t)) out.add(t);
  }
  return List.unmodifiable(out);
}

/// [tag]가 있으면 빼고, 없으면 끝에 더합니다.
List<String> toggleTag(List<String> tags, String tag) => List.unmodifiable(
  tags.contains(tag)
      ? [
          for (final t in tags)
            if (t != tag) t,
        ]
      : [...tags, tag],
);

bool sameTags(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// 태그를 붙일 수 있는 라벨링 VM(고른 표시에 태그를 켜고 끔).
abstract interface class MarkTagging {
  /// 프로젝트의 태그 목록
  List<String> get tagVocabulary;

  /// 고른 표시의 태그. 고른 표시가 없으면 null.
  List<String>? get selectedMarkTags;

  Future<void> toggleSelectedTag(String tag);
}

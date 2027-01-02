// lib/src/features/project/domain/class_rename.dart
//
// 클래스 이름을 바꾸거나 지울 때 이미 붙은 라벨을 살핍니다.
// 라벨은 클래스를 이름으로 저장하므로(분류 'label'/'labels', 도형 'class', 두 항목 비교 'relation',
// 키포인트 점 'name', 세그멘테이션 'class_label'과 'segments' 키) 이름을 바꾸면 라벨 속 이름도 같이 바꿔야 합니다.

/// 라벨 안에서 클래스 이름이 들어가는 키
const _classKeys = {'label', 'class', 'relation', 'name', 'class_label'};

/// 라벨 내용(payload)에서 [from] 클래스를 [to]로 바꾼 새 내용. 바뀐 곳이 없으면 같은 내용.
Map<String, dynamic> renameClassInPayload(Map<String, dynamic> payload, String from, String to) =>
    Map<String, dynamic>.from(_rename(payload, from, to, null) as Map);

/// 라벨 내용에 [name] 클래스가 쓰였는지.
bool payloadUsesClass(Map<String, dynamic> payload, String name) => _uses(payload, name, null);

Object? _rename(Object? v, String from, String to, String? key) {
  if (v is Map) {
    return <String, dynamic>{for (final e in v.entries) (key == 'segments' && e.key == from ? to : '${e.key}'): _rename(e.value, from, to, '${e.key}')};
  }
  if (v is List) {
    return [
      for (final x in v)
        if (key == 'labels' && x == from) to else _rename(x, from, to, key == 'labels' ? null : key),
    ];
  }
  if (v is String && v == from && _classKeys.contains(key)) return to;
  return v;
}

bool _uses(Object? v, String name, String? key) {
  if (v is Map) {
    for (final e in v.entries) {
      if (key == 'segments' && e.key == name) return true;
      if (_uses(e.value, name, '${e.key}')) return true;
    }
    return false;
  }
  if (v is List) {
    for (final x in v) {
      if (key == 'labels' && x == name) return true;
      if (_uses(x, name, key == 'labels' ? null : key)) return true;
    }
    return false;
  }
  return v is String && v == name && _classKeys.contains(key);
}

// lib/src/features/cloud/domain/json_canon.dart
//
// JSON 값을 키 순서와 상관없이 비교하기 위한 표준 문자열(동기화·불일치 판단에 씀).
import 'dart:convert';

String canonicalJson(Object? v) {
  Object? norm(Object? x) {
    if (x is Map) {
      final keys = x.keys.map((k) => '$k').toList()..sort();
      return {for (final k in keys) k: norm(x[k])};
    }
    if (x is List) return x.map(norm).toList();
    return x;
  }

  return jsonEncode(norm(v));
}

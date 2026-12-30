// lib/src/core/models/label/label_fingerprint.dart
//
// 라벨 내용 지문: 검수 승인 때 저장해 두고, 지금 라벨과 비교해 "승인 뒤에 바뀌었는지" 판단합니다.
// - 저장 시각·경로 같은 겉 정보는 빼고 내용(payload)만 봅니다.
// - 숫자는 소수 5자리로 맞춥니다(클라우드를 거치며 10.0이 10이 되는 등 표기 차이를 없앰).
// - 문자열 목록(다중 분류 등)은 정렬합니다(같은 집합이면 같은 지문). 상자·점 목록은 순서를 그대로 봅니다.
import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'label_model.dart';

/// 라벨이 없거나 비어 있으면 같은 지문(빈 라벨)이 나옵니다.
String labelFingerprint(LabelModel? model) {
  final payload = model == null || !model.isLabeled ? const <String, dynamic>{} : model.toPayloadJson();
  final digest = sha256.convert(utf8.encode(_canonical(payload)));
  return digest.toString().substring(0, 12);
}

String _canonical(Object? v) {
  if (v == null) return 'null';
  if (v is bool) return v ? 'true' : 'false';
  if (v is num) return (v * 100000).round().toString();
  if (v is String) return jsonEncode(v);
  if (v is Map) {
    final keys = [for (final k in v.keys) '$k']..sort();
    return '{${[for (final k in keys) '${jsonEncode(k)}:${_canonical(v[k])}'].join(',')}}';
  }
  if (v is Iterable) {
    final items = [for (final e in v) _canonical(e)];
    if (v.every((e) => e is String)) items.sort();
    return '[${items.join(',')}]';
  }
  return jsonEncode('$v');
}

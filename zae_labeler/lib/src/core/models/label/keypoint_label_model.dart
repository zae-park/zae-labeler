// lib/src/core/models/label/keypoint_label_model.dart
//
// 키포인트(자세·랜드마크) 라벨.
// 프로젝트 클래스 = 키포인트 이름(순서대로, 예: nose, left_eye, ...).
// 데이터 하나에 객체(인스턴스)가 여럿일 수 있고, 객체마다 이름별 점이 하나씩 있습니다(찍지 않은 점은 없음).
// 좌표는 이미지 대비 비율(0~1).
import 'package:flutter/foundation.dart';

import 'base_label_model.dart';
import 'label_types.dart';

@immutable
class Keypoint {
  final String name;
  final double x;
  final double y;

  /// false면 "가려져 있음"(위치는 짐작) — COCO v=1, true면 v=2.
  final bool visible;

  const Keypoint({required this.name, required this.x, required this.y, this.visible = true});

  static double _r(double v) => (v * 1e6).roundToDouble() / 1e6;

  factory Keypoint.clamped(String name, double x, double y, {bool visible = true}) =>
      Keypoint(name: name, x: _r(x.clamp(0.0, 1.0)), y: _r(y.clamp(0.0, 1.0)), visible: visible);

  Keypoint copyWith({double? x, double? y, bool? visible}) => Keypoint(name: name, x: x ?? this.x, y: y ?? this.y, visible: visible ?? this.visible);

  Map<String, dynamic> toJson() => {'name': name, 'x': _r(x), 'y': _r(y), if (!visible) 'visible': false};

  static Keypoint? fromJson(Object? j) {
    if (j is! Map) return null;
    final n = j['name'];
    final x = j['x'], y = j['y'];
    if (n is! String || x is! num || y is! num) return null;
    return Keypoint(name: n, x: x.toDouble(), y: y.toDouble(), visible: j['visible'] != false);
  }

  @override
  bool operator ==(Object other) => other is Keypoint && other.name == name && other.x == x && other.y == y && other.visible == visible;

  @override
  int get hashCode => Object.hash(name, x, y, visible);

  @override
  String toString() => 'Keypoint($name, $x, $y${visible ? '' : ', hidden'})';
}

/// 객체 하나의 점들(이름마다 최대 하나).
@immutable
class KeypointInstance {
  final List<Keypoint> points;
  const KeypointInstance(this.points);

  static const empty = KeypointInstance([]);

  Keypoint? operator [](String name) => points.where((p) => p.name == name).firstOrNull;

  bool get isEmpty => points.isEmpty;

  /// [p.name]의 점을 바꾸거나 넣습니다.
  KeypointInstance put(Keypoint p) => KeypointInstance(List.unmodifiable([...points.where((q) => q.name != p.name), p]));

  KeypointInstance remove(String name) => KeypointInstance(List.unmodifiable(points.where((q) => q.name != name)));

  /// 감싸는 상자 (left, top, right, bottom). 점이 없으면 null.
  (double, double, double, double)? get bounds {
    if (points.isEmpty) return null;
    var l = 1.0, t = 1.0, r = 0.0, b = 0.0;
    for (final p in points) {
      if (p.x < l) l = p.x;
      if (p.y < t) t = p.y;
      if (p.x > r) r = p.x;
      if (p.y > b) b = p.y;
    }
    return (l, t, r, b);
  }

  Map<String, dynamic> toJson() => {
    'points': [for (final p in points) p.toJson()],
  };

  /// `{"points": [{name, x, y}]}` 또는 `{"nose": [x, y], ...}` 둘 다 받습니다.
  static KeypointInstance? fromJson(Object? j) {
    if (j is! Map) return null;
    final raw = j['points'];
    if (raw is List) {
      final pts = [for (final e in raw) ?Keypoint.fromJson(e)];
      return pts.length == raw.length ? _dedupe(pts) : null;
    }
    final pts = <Keypoint>[];
    for (final e in j.entries) {
      final v = e.value;
      if (e.key is! String) return null;
      if (v is List && v.length >= 2 && v[0] is num && v[1] is num) {
        pts.add(Keypoint(name: e.key as String, x: (v[0] as num).toDouble(), y: (v[1] as num).toDouble(), visible: !(v.length > 2 && v[2] == 1)));
      } else if (v is Map && v['x'] is num && v['y'] is num) {
        pts.add(Keypoint(name: e.key as String, x: (v['x'] as num).toDouble(), y: (v['y'] as num).toDouble(), visible: v['visible'] != false));
      } else if (v != null) {
        return null;
      }
    }
    return _dedupe(pts);
  }

  static KeypointInstance _dedupe(List<Keypoint> pts) {
    final byName = <String, Keypoint>{for (final p in pts) p.name: p};
    return KeypointInstance(List.unmodifiable(byName.values));
  }

  @override
  bool operator ==(Object other) => other is KeypointInstance && setEquals(other.points.toSet(), points.toSet());

  @override
  int get hashCode => Object.hashAllUnordered(points);
}

class KeypointLabelModel extends LabelModel<List<KeypointInstance>> {
  KeypointLabelModel({required super.dataId, super.dataPath, required super.label, required super.labeledAt});

  List<KeypointInstance> get instances => label ?? const [];

  @override
  LabelingMode get mode => LabelingMode.keypoint;

  @override
  bool get isMultiClass => true;

  @override
  bool get isLabeled => instances.any((i) => !i.isEmpty);

  /// 페이로드: `{ "instances": [ {"points": [{name, x, y, visible?}]} ] }`
  @override
  Map<String, dynamic> toPayloadJson() => {
    'instances': [
      for (final i in instances)
        if (!i.isEmpty) i.toJson(),
    ],
  };

  factory KeypointLabelModel.fromPayloadJson({required String dataId, String? dataPath, required DateTime labeledAt, required Map<String, dynamic> payload}) {
    final raw = payload['instances'];
    final list = raw is List ? [for (final e in raw) ?KeypointInstance.fromJson(e)] : <KeypointInstance>[];
    return KeypointLabelModel(dataId: dataId, dataPath: dataPath, labeledAt: labeledAt, label: list);
  }
}

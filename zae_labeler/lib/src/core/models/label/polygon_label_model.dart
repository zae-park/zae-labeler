// lib/src/core/models/label/polygon_label_model.dart
//
// 폴리곤(인스턴스 세그멘테이션) 라벨. 꼭짓점 좌표는 이미지 대비 비율(0~1).
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'base_label_model.dart';
import 'label_types.dart';
import 'mark_tags.dart';

/// 점 하나(비율 좌표).
@immutable
class NormPoint {
  final double x;
  final double y;
  const NormPoint(this.x, this.y);

  /// 0~1 안으로 자르고 소수 6자리로 맞춥니다.
  factory NormPoint.clamped(double x, double y) => NormPoint(_r(x.clamp(0.0, 1.0)), _r(y.clamp(0.0, 1.0)));

  static double _r(double v) => (v * 1e6).roundToDouble() / 1e6;

  List<double> toJson() => [_r(x), _r(y)];

  static NormPoint? fromJson(Object? j) {
    if (j is List && j.length >= 2 && j[0] is num && j[1] is num) return NormPoint((j[0] as num).toDouble(), (j[1] as num).toDouble());
    if (j is Map && j['x'] is num && j['y'] is num) return NormPoint((j['x'] as num).toDouble(), (j['y'] as num).toDouble());
    return null;
  }

  @override
  bool operator ==(Object other) => other is NormPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => '($x, $y)';
}

/// 다각형 하나. 꼭짓점은 3개 이상, 닫힌 도형(마지막 → 첫 점)으로 봅니다.
@immutable
class PolygonShape {
  final String classLabel;
  final List<NormPoint> points;

  /// 태그(속성). 프로젝트 태그 목록 중 여러 개.
  final List<String> tags;

  const PolygonShape({required this.classLabel, required this.points, this.tags = const []});

  static const minPoints = 3;

  bool get isValid => points.length >= minPoints;

  /// 비율 좌표 기준 넓이(신발끈 공식).
  double get area => areaOf(points, 1, 1);

  /// [w]×[h] 픽셀 이미지에서의 넓이.
  static double areaOf(List<NormPoint> pts, double w, double h) {
    var s = 0.0;
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i], b = pts[(i + 1) % pts.length];
      s += a.x * w * b.y * h - b.x * w * a.y * h;
    }
    return s.abs() / 2;
  }

  /// 감싸는 상자 (left, top, right, bottom).
  (double, double, double, double) get bounds {
    var l = 1.0, t = 1.0, r = 0.0, b = 0.0;
    for (final p in points) {
      l = math.min(l, p.x);
      t = math.min(t, p.y);
      r = math.max(r, p.x);
      b = math.max(b, p.y);
    }
    return (l, t, r, b);
  }

  /// 점이 도형 안에 있는지(짝홀 규칙).
  bool contains(double x, double y) {
    var inside = false;
    for (var i = 0, j = points.length - 1; i < points.length; j = i++) {
      final a = points[i], b = points[j];
      if ((a.y > y) != (b.y > y) && x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x) inside = !inside;
    }
    return inside;
  }

  /// 이미지 밖으로 나가지 않게 옮깁니다.
  PolygonShape movedBy(double dx, double dy) {
    final (l, t, r, b) = bounds;
    final cx = dx.clamp(-l, 1.0 - r), cy = dy.clamp(-t, 1.0 - b);
    return copyWith(points: [for (final p in points) NormPoint.clamped(p.x + cx, p.y + cy)]);
  }

  PolygonShape withPoint(int index, NormPoint p) => copyWith(points: [for (var i = 0; i < points.length; i++) i == index ? p : points[i]]);

  PolygonShape copyWith({String? classLabel, List<NormPoint>? points, List<String>? tags}) =>
      PolygonShape(classLabel: classLabel ?? this.classLabel, points: List.unmodifiable(points ?? this.points), tags: tags ?? this.tags);

  Map<String, dynamic> toJson() => {
    'class': classLabel,
    'points': [for (final p in points) p.toJson()],
    if (tags.isNotEmpty) 'tags': tags,
  };

  static PolygonShape? fromJson(Object? j) {
    if (j is! Map) return null;
    final c = j['class'] ?? j['class_label'] ?? j['label'];
    final raw = j['points'];
    if (c is! String || raw is! List) return null;
    final pts = [for (final e in raw) ?NormPoint.fromJson(e)];
    if (pts.length != raw.length) return null;
    return PolygonShape(classLabel: c, points: List.unmodifiable(pts), tags: readTags(j['tags']));
  }

  @override
  bool operator ==(Object other) => other is PolygonShape && other.classLabel == classLabel && listEquals(other.points, points) && sameTags(other.tags, tags);

  @override
  int get hashCode => Object.hash(classLabel, Object.hashAll(points), Object.hashAll(tags));

  @override
  String toString() => 'PolygonShape($classLabel, ${points.length} points)';
}

/// 데이터 하나의 다각형 목록.
class PolygonLabelModel extends LabelModel<List<PolygonShape>> {
  PolygonLabelModel({required super.dataId, super.dataPath, required super.label, required super.labeledAt});

  List<PolygonShape> get polygons => label ?? const [];

  @override
  LabelingMode get mode => LabelingMode.polygon;

  @override
  bool get isMultiClass => true;

  @override
  bool get isLabeled => polygons.any((p) => p.isValid);

  /// 페이로드: `{ "polygons": [ {class, points: [[x, y], ...]}, ... ] }`
  @override
  Map<String, dynamic> toPayloadJson() => {
    'polygons': [for (final p in polygons) p.toJson()],
  };

  factory PolygonLabelModel.fromPayloadJson({required String dataId, String? dataPath, required DateTime labeledAt, required Map<String, dynamic> payload}) {
    final raw = payload['polygons'];
    final list = raw is List ? [for (final e in raw) ?PolygonShape.fromJson(e)] : <PolygonShape>[];
    return PolygonLabelModel(dataId: dataId, dataPath: dataPath, labeledAt: labeledAt, label: list);
  }
}

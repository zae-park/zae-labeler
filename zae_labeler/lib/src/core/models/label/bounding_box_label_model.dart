// lib/src/core/models/label/bounding_box_label_model.dart
//
// 바운딩 박스(객체 탐지) 라벨.
// 좌표는 이미지 대비 비율(0~1)로 저장합니다 → 화면 크기·이미지 해상도와 상관없고, 내보낼 때 픽셀로 바꿉니다.
import 'package:flutter/foundation.dart';

import 'base_label_model.dart';
import 'label_types.dart';
import 'mark_tags.dart';

/// 상자 하나. (x, y)는 왼쪽 위, (w, h)는 너비·높이. 모두 이미지 대비 비율(0~1).
@immutable
class BoundingBox {
  final String classLabel;
  final double x;
  final double y;
  final double w;
  final double h;

  /// 태그(속성). 프로젝트 태그 목록 중 여러 개.
  final List<String> tags;

  const BoundingBox({required this.classLabel, required this.x, required this.y, required this.w, required this.h, this.tags = const []});

  /// 두 꼭짓점(순서 무관)으로 만들고 0~1 안으로 자릅니다.
  factory BoundingBox.fromCorners(String classLabel, double x1, double y1, double x2, double y2) {
    double c(double v) => v.clamp(0.0, 1.0);
    final l = c(x1 < x2 ? x1 : x2), r = c(x1 < x2 ? x2 : x1);
    final t = c(y1 < y2 ? y1 : y2), b = c(y1 < y2 ? y2 : y1);
    return BoundingBox(classLabel: classLabel, x: _r(l), y: _r(t), w: _r(r - l), h: _r(b - t));
  }

  double get right => x + w;
  double get bottom => y + h;
  double get area => w * h;

  bool contains(double px, double py) => px >= x && px <= right && py >= y && py <= bottom;

  /// 이미지 안에 머물도록 옮깁니다.
  BoundingBox movedBy(double dx, double dy) => copyWith(x: _r((x + dx).clamp(0.0, 1.0 - w)), y: _r((y + dy).clamp(0.0, 1.0 - h)));

  BoundingBox copyWith({String? classLabel, double? x, double? y, double? w, double? h, List<String>? tags}) =>
      BoundingBox(classLabel: classLabel ?? this.classLabel, x: x ?? this.x, y: y ?? this.y, w: w ?? this.w, h: h ?? this.h, tags: tags ?? this.tags);

  /// 소수 6자리로 맞춰 저장·비교가 흔들리지 않게 합니다(화면 픽셀보다 충분히 정밀).
  static double _r(double v) => (v * 1e6).roundToDouble() / 1e6;

  Map<String, dynamic> toJson() => {'class': classLabel, 'x': _r(x), 'y': _r(y), 'w': _r(w), 'h': _r(h), if (tags.isNotEmpty) 'tags': tags};

  static BoundingBox? fromJson(Object? j) {
    if (j is! Map) return null;
    double? n(Object? v) => v is num ? v.toDouble() : null;
    final c = j['class'] ?? j['class_label'];
    final x = n(j['x']), y = n(j['y']), w = n(j['w']), h = n(j['h']);
    if (c is! String || x == null || y == null || w == null || h == null) return null;
    return BoundingBox(classLabel: c, x: x, y: y, w: w, h: h, tags: readTags(j['tags']));
  }

  @override
  bool operator ==(Object other) =>
      other is BoundingBox && other.classLabel == classLabel && other.x == x && other.y == y && other.w == w && other.h == h && sameTags(other.tags, tags);

  @override
  int get hashCode => Object.hash(classLabel, x, y, w, h, Object.hashAll(tags));

  @override
  String toString() => 'BoundingBox($classLabel, $x, $y, $w, $h)';
}

/// 데이터 하나의 상자 목록.
class BoundingBoxLabelModel extends LabelModel<List<BoundingBox>> {
  BoundingBoxLabelModel({required super.dataId, super.dataPath, required super.label, required super.labeledAt});

  List<BoundingBox> get boxes => label ?? const [];

  @override
  LabelingMode get mode => LabelingMode.boundingBox;

  @override
  bool get isMultiClass => true;

  @override
  bool get isLabeled => boxes.isNotEmpty;

  /// 페이로드: `{ "boxes": [ {class, x, y, w, h}, ... ] }`
  @override
  Map<String, dynamic> toPayloadJson() => {
    'boxes': [for (final b in boxes) b.toJson()],
  };

  factory BoundingBoxLabelModel.fromPayloadJson({
    required String dataId,
    String? dataPath,
    required DateTime labeledAt,
    required Map<String, dynamic> payload,
  }) {
    final raw = payload['boxes'];
    final boxes = raw is List ? [for (final e in raw) ?BoundingBox.fromJson(e)] : <BoundingBox>[];
    return BoundingBoxLabelModel(dataId: dataId, dataPath: dataPath, labeledAt: labeledAt, label: boxes);
  }
}

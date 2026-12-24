// lib/src/features/review/domain/label_agreement.dart
//
// 두 라벨이 얼마나 같은지(0~1). 공동 작업에서 같은 항목을 서로 다르게 라벨링했을 때(충돌) 차이의 크기를 재고,
// 같은 항목을 여러 사람이 라벨링한 묶음이 있으면 Cohen's kappa로 우연을 뺀 일치도를 냅니다.
//
// 모드별 기준
// - 분류(하나·쌍): 같으면 1, 다르면 0
// - 다중 분류: 클래스 집합의 Jaccard
// - 세그멘테이션: 클래스별 칸 집합 IoU의 평균(두 라벨에 나온 클래스 기준)
// - 상자·다각형: 같은 클래스끼리 IoU ≥ 0.5로 짝지은 F1(다각형은 감싸는 상자 기준)
// - 키포인트: 같은 이름 점이 이미지 대비 0.05 안에 있으면 맞음, 맞은 점의 F1
// - 텍스트·시계열 구간: 같은 클래스끼리 겹침 IoU ≥ 0.5로 짝지은 F1
// 둘 다 비어 있으면 1(“없음”에 동의).
import 'dart:math' as math;

import '../../../core/models/label/label_model.dart';

const double kMatchIoU = 0.5;
const double kPointTolerance = 0.05;

/// [a]와 [b]의 일치도(0~1). 모드가 다르면 0.
double labelAgreement(LabelModel a, LabelModel b) {
  if (a.mode != b.mode) return 0;
  return switch ((a, b)) {
    (SingleClassificationLabelModel x, SingleClassificationLabelModel y) => (x.label ?? '') == (y.label ?? '') ? 1 : 0,
    (CrossClassificationLabelModel x, CrossClassificationLabelModel y) => (x.label?.relation ?? '') == (y.label?.relation ?? '') ? 1 : 0,
    (MultiClassificationLabelModel x, MultiClassificationLabelModel y) => jaccard(x.label ?? const {}, y.label ?? const {}),
    (SegmentationLabelModel x, SegmentationLabelModel y) => _segmentation(x, y),
    (BoundingBoxLabelModel x, BoundingBoxLabelModel y) => matchedF1(x.boxes, y.boxes, (p, q) => p.classLabel == q.classLabel ? _boxIoU(_rect(p), _rect(q)) : 0),
    (PolygonLabelModel x, PolygonLabelModel y) => matchedF1(x.polygons, y.polygons, (p, q) => p.classLabel == q.classLabel ? _boxIoU(p.bounds, q.bounds) : 0),
    (KeypointLabelModel x, KeypointLabelModel y) => _keypoints(x, y),
    (TextSpanLabelModel x, TextSpanLabelModel y) => matchedF1(
      x.spans,
      y.spans,
      (p, q) => p.classLabel == q.classLabel ? rangeIoU(p.start, p.end, q.start, q.end) : 0,
    ),
    (TimeSpanLabelModel x, TimeSpanLabelModel y) => matchedF1(
      x.spans,
      y.spans,
      (p, q) => p.classLabel == q.classLabel ? rangeIoU(p.start, p.end, q.start, q.end) : 0,
    ),
    _ => 0,
  };
}

double jaccard<T>(Set<T> a, Set<T> b) {
  if (a.isEmpty && b.isEmpty) return 1;
  final inter = a.intersection(b).length;
  return inter / (a.length + b.length - inter);
}

/// 반열린 구간 [s1, e1)과 [s2, e2)의 IoU.
double rangeIoU(int s1, int e1, int s2, int e2) {
  final inter = math.max(0, math.min(e1, e2) - math.max(s1, s2));
  final union = (e1 - s1) + (e2 - s2) - inter;
  return union <= 0 ? 0 : inter / union;
}

/// 점수가 [kMatchIoU] 이상인 짝을 점수 높은 순으로 하나씩 고른 뒤의 F1.
double matchedF1<T>(List<T> a, List<T> b, double Function(T, T) score) {
  if (a.isEmpty && b.isEmpty) return 1;
  if (a.isEmpty || b.isEmpty) return 0;
  final pairs = <(int, int, double)>[];
  for (var i = 0; i < a.length; i++) {
    for (var j = 0; j < b.length; j++) {
      final s = score(a[i], b[j]);
      if (s >= kMatchIoU) pairs.add((i, j, s));
    }
  }
  pairs.sort((p, q) => q.$3.compareTo(p.$3));
  final usedA = <int>{}, usedB = <int>{};
  var matched = 0;
  for (final (i, j, _) in pairs) {
    if (usedA.contains(i) || usedB.contains(j)) continue;
    usedA.add(i);
    usedB.add(j);
    matched++;
  }
  return 2 * matched / (a.length + b.length);
}

(double, double, double, double) _rect(BoundingBox b) => (b.x, b.y, b.right, b.bottom);

double _boxIoU((double, double, double, double) p, (double, double, double, double) q) {
  final iw = math.max(0.0, math.min(p.$3, q.$3) - math.max(p.$1, q.$1));
  final ih = math.max(0.0, math.min(p.$4, q.$4) - math.max(p.$2, q.$2));
  final inter = iw * ih;
  final union = (p.$3 - p.$1) * (p.$4 - p.$2) + (q.$3 - q.$1) * (q.$4 - q.$2) - inter;
  return union <= 0 ? 0 : inter / union;
}

double _segmentation(SegmentationLabelModel x, SegmentationLabelModel y) {
  Map<String, Set<(int, int)>> cells(SegmentationLabelModel m) => {
    for (final s in m.label?.segments.values ?? const <Segment>[])
      if (s.indices.isNotEmpty) s.classLabel: s.indices,
  };
  final a = cells(x), b = cells(y);
  final classes = {...a.keys, ...b.keys};
  if (classes.isEmpty) return 1;
  var sum = 0.0;
  for (final c in classes) {
    sum += jaccard(a[c] ?? const {}, b[c] ?? const {});
  }
  return sum / classes.length;
}

double _keypoints(KeypointLabelModel x, KeypointLabelModel y) {
  final a = [for (final inst in x.instances) ...inst.points];
  final b = [for (final inst in y.instances) ...inst.points];
  return matchedF1(a, b, (p, q) {
    if (p.name != q.name) return 0;
    final d = math.sqrt(math.pow(p.x - q.x, 2) + math.pow(p.y - q.y, 2));
    return d <= kPointTolerance ? 1 - d : 0;
  });
}

/// Cohen's kappa: 같은 항목에 두 사람이 고른 클래스 쌍 목록. 기대 일치가 1이면(모두 같은 한 클래스) 1.
/// 항목이 없으면 null.
double? cohenKappa(List<(String, String)> pairs) {
  if (pairs.isEmpty) return null;
  final n = pairs.length;
  final observed = pairs.where((p) => p.$1 == p.$2).length / n;
  final ca = <String, int>{}, cb = <String, int>{};
  for (final (a, b) in pairs) {
    ca.update(a, (v) => v + 1, ifAbsent: () => 1);
    cb.update(b, (v) => v + 1, ifAbsent: () => 1);
  }
  var expected = 0.0;
  for (final k in {...ca.keys, ...cb.keys}) {
    expected += (ca[k] ?? 0) / n * ((cb[k] ?? 0) / n);
  }
  if (expected >= 1) return 1;
  return (observed - expected) / (1 - expected);
}

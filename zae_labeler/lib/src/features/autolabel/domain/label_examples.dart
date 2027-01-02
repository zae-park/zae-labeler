// lib/src/features/autolabel/domain/label_examples.dart
//
// AI 초벌이 참고할 "사람이 붙인 라벨" 고르기와, AI 답이 사람 라벨과 같은지 비교하기.
//
// 예시로 쓰는 라벨: 사람이 직접 붙였거나(검수 표시 없음), 검수에서 확인했거나, AI 제안을 사람이 고친 것.
// 아직 확인하지 않은 AI 제안과 수정 요청을 받은 라벨은 빼서, AI가 자기 실수를 따라 배우지 않게 합니다.
import 'dart:math';

import '../../../core/codec/label_codec.dart';
import '../../../core/logic/label_validator.dart';
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import 'open_models.dart';

/// 예시 하나: 항목 id와 사람이 붙인 답(밖으로 보이는 형식, 좌표는 0~1).
class LabelExample {
  final String itemId;
  final Map<String, dynamic> answer;
  const LabelExample(this.itemId, this.answer);
}

/// 사람이 붙였다고 볼 수 있는 라벨인지(검수 표시 기준).
bool isHumanLabel(Project project, String itemId) {
  final m = project.review[itemId];
  if (m == null) return true;
  return switch (m.status) {
    ReviewStatus.approved => true,
    ReviewStatus.aiSuggested => m.edited,
    ReviewStatus.needsFix => false,
  };
}

/// 답에 나오는 클래스들(키포인트는 이름).
Set<String> answerClasses(Map<String, dynamic> a) {
  final out = <String>{};
  void add(Object? v) {
    if (v is String && v.isNotEmpty) out.add(v);
  }

  add(a['class']);
  add(a['relation']);
  for (final c in (a['classes'] as List? ?? const [])) {
    add(c);
  }
  for (final key in const ['boxes', 'polygons', 'spans']) {
    for (final s in (a[key] as List? ?? const [])) {
      if (s is Map) add(s['class']);
    }
  }
  for (final inst in (a['instances'] as List? ?? const [])) {
    for (final k in (inst is Map ? inst['points'] as List? ?? const [] : const [])) {
      if (k is Map) add(k['name']);
    }
  }
  return out;
}

/// 사람이 붙인 완료 라벨 중에서 예시를 고릅니다. 클래스마다 [perClass]개까지 돌아가며 골라
/// 한 클래스에 몰리지 않게 하고, 모두 [maxTotal]개 이하. 확인한 라벨을 먼저 쓰고, 같은 조건이면
/// 데이터 순서대로 골라서 매번 같은 예시가 나옵니다(요청 캐시가 맞도록).
List<LabelExample> pickExamples(Project project, Iterable<LabelModel> labels, {int perClass = 2, int maxTotal = 8, Set<String> exclude = const {}}) {
  final codec = LabelCodec(project);
  final order = {for (final (i, d) in project.dataInfos.indexed) d.id: i};
  final pool = <(LabelModel, Map<String, dynamic>, Set<String>)>[];
  for (final m in labels) {
    if (exclude.contains(m.dataId) || !codec.hasItem(m.dataId) || !isHumanLabel(project, m.dataId)) continue;
    if (LabelValidator.getStatus(project, m) != LabelStatus.complete) continue;
    final a = LabelCodec.toAgent(m);
    if (a is! Map<String, dynamic>) continue;
    pool.add((m, a, answerClasses(a)));
  }
  int rank(LabelModel m) => project.review[m.dataId]?.status == ReviewStatus.approved ? 0 : 1;
  int pos(LabelModel m) => order[m.dataId] ?? order.length;
  pool.sort((x, y) {
    final r = rank(x.$1).compareTo(rank(y.$1));
    if (r != 0) return r;
    final p = pos(x.$1).compareTo(pos(y.$1));
    return p != 0 ? p : x.$1.dataId.compareTo(y.$1.dataId);
  });

  final chosen = <LabelExample>[];
  final used = <String>{};
  final count = <String, int>{};
  for (var round = 0; round < perClass && chosen.length < maxTotal; round++) {
    for (final c in project.classes) {
      if (chosen.length >= maxTotal) break;
      if ((count[c] ?? 0) > round) continue; // 앞서 고른 예시에 이미 들어 있음
      final hit = pool.where((e) => !used.contains(e.$1.dataId) && e.$3.contains(c)).firstOrNull;
      if (hit == null) continue;
      used.add(hit.$1.dataId);
      chosen.add(LabelExample(hit.$1.dataId, hit.$2));
      for (final k in hit.$3) {
        count[k] = (count[k] ?? 0) + 1;
      }
    }
  }
  // 그리는 종류에서 "아무것도 없음"인 라벨도 한 개 있으면 보여 줍니다(빈 답도 답이라는 것).
  if (chosen.length < maxTotal) {
    final empty = pool.where((e) => !used.contains(e.$1.dataId) && e.$3.isEmpty).firstOrNull;
    if (empty != null) chosen.add(LabelExample(empty.$1.dataId, empty.$2));
  }
  return chosen;
}

/// 모든 클래스에 예시가 하나 이상 있는지(기기 안 분류 모델이 예시를 쓰는 조건).
bool coversAllClasses(Project project, List<LabelExample> examples) {
  final seen = {for (final e in examples) ...answerClasses(e.answer)};
  return project.classes.every(seen.contains);
}

/// AI 답([ai])과 사람 답([human])이 같은지(둘 다 밖으로 보이는 형식). 비교할 수 없는 종류면 null.
/// 분류는 같은 클래스, 상자와 다각형은 같은 클래스끼리 겹침(IoU) 0.5 이상으로 모두 짝이 맞으면,
/// 텍스트 구간은 같은 위치와 클래스면 같다고 봅니다.
bool? answersAgree(LabelingMode mode, Map<String, dynamic>? ai, Map<String, dynamic>? human) {
  if (ai == null || human == null) return ai == human;
  switch (mode) {
    case LabelingMode.singleClassification:
      return ai['class'] == human['class'];
    case LabelingMode.crossClassification:
      return ai['relation'] == human['relation'];
    case LabelingMode.multiClassification:
      return answerClasses(ai).length == answerClasses(human).length && answerClasses(ai).containsAll(answerClasses(human));
    case LabelingMode.boundingBox:
      return _matchRects(_rects(ai['boxes'], _boxRect), _rects(human['boxes'], _boxRect));
    case LabelingMode.polygon:
      return _matchRects(_rects(ai['polygons'], _polyRect), _rects(human['polygons'], _polyRect));
    case LabelingMode.textSpan:
      Set<String> keys(Map<String, dynamic> a) => {
        for (final s in (a['spans'] as List? ?? const []))
          if (s is Map) '${s['class']}|${s['start']}|${s['end']}',
      };
      final x = keys(ai), y = keys(human);
      return x.length == y.length && x.containsAll(y);
    default:
      return null;
  }
}

typedef _Rect = (String cls, double x0, double y0, double x1, double y1);

List<_Rect> _rects(Object? list, _Rect? Function(Map) f) => [
  for (final s in (list as List? ?? const []))
    if (s is Map) ?f(s),
];

_Rect? _boxRect(Map b) {
  final x = b['x'], y = b['y'], w = b['w'], h = b['h'];
  if (b['class'] is! String || x is! num || y is! num || w is! num || h is! num) return null;
  return (b['class'] as String, x.toDouble(), y.toDouble(), (x + w).toDouble(), (y + h).toDouble());
}

_Rect? _polyRect(Map g) {
  final pts = [
    for (final p in (g['points'] as List? ?? const []))
      if (p is List && p.length >= 2 && p[0] is num && p[1] is num) ((p[0] as num).toDouble(), (p[1] as num).toDouble()),
  ];
  if (g['class'] is! String || pts.length < 3) return null;
  return (
    g['class'] as String,
    pts.map((p) => p.$1).reduce(min),
    pts.map((p) => p.$2).reduce(min),
    pts.map((p) => p.$1).reduce(max),
    pts.map((p) => p.$2).reduce(max),
  );
}

double _iou(_Rect a, _Rect b) {
  final w = min(a.$4, b.$4) - max(a.$2, b.$2), h = min(a.$5, b.$5) - max(a.$3, b.$3);
  if (w <= 0 || h <= 0) return 0;
  final inter = w * h;
  final union = (a.$4 - a.$2) * (a.$5 - a.$3) + (b.$4 - b.$2) * (b.$5 - b.$3) - inter;
  return union <= 0 ? 0 : inter / union;
}

/// 개수가 같고, 사람 상자마다 같은 클래스의 AI 상자 하나가 IoU 0.5 이상으로 짝지어지면 같음.
bool _matchRects(List<_Rect> ai, List<_Rect> human) {
  if (ai.length != human.length) return false;
  final free = [...ai];
  for (final h in human) {
    _Rect? best;
    var bestIou = 0.5;
    for (final a in free) {
      if (a.$1 != h.$1) continue;
      final v = _iou(a, h);
      if (v >= bestIou) {
        bestIou = v;
        best = a;
      }
    }
    if (best == null) return false;
    free.remove(best);
  }
  return true;
}

/// 기기 안 상자 찾기 모델의 클래스별 기준 점수를 사람이 그린 상자에 맞춥니다.
/// [samples]: 예시 항목마다 (낮은 기준으로 찾은 상자들, 사람 답). 클래스마다 후보 점수를 하나씩 기준으로 놓고
/// 사람 상자와 같은 클래스끼리 IoU 0.5 이상으로 짝지어 F1(맞게 찾은 것과 빠뜨린 것, 잘못 찾은 것의 균형)이
/// 가장 높은 점수를 고릅니다. 점수가 같으면 모델 기본값([fallback])에 가까운 쪽. 사람 상자가 없거나
/// 하나도 맞히지 못한 클래스는 기본값을 씁니다.
Map<String, double> calibrateThresholds(Project project, List<(List<LocalBox> found, Map<String, dynamic> human)> samples, double fallback) {
  final out = <String, double>{};
  for (final c in project.classes) {
    final per = [
      for (final (found, human) in samples)
        (
          [
            for (final b in found)
              if (projectClassOf(project, b.label) == c) (b.score, (c, b.xmin, b.ymin, b.xmax, b.ymax)),
          ]..sort((x, y) => y.$1.compareTo(x.$1)),
          [
            for (final r in _rects(human['boxes'], _boxRect))
              if (r.$1 == c) r,
          ],
        ),
    ];
    if (per.every((s) => s.$2.isEmpty)) continue;
    final candidates = {fallback, for (final s in per) ...s.$1.map((d) => d.$1)}.toList()..sort();
    var best = fallback, bestF1 = -1.0;
    for (final t in candidates) {
      var tp = 0, fp = 0, fn = 0;
      for (final (found, human) in per) {
        final free = [...human];
        for (final (score, r) in found) {
          if (score < t) break;
          _Rect? hit;
          var bestIou = 0.5;
          for (final h in free) {
            final v = _iou(r, h);
            if (v >= bestIou) {
              bestIou = v;
              hit = h;
            }
          }
          if (hit == null) {
            fp++;
          } else {
            tp++;
            free.remove(hit);
          }
        }
        fn += free.length;
      }
      final f1 = tp == 0 ? 0.0 : 2 * tp / (2 * tp + fp + fn);
      if (f1 > bestF1 + 1e-9 || ((f1 - bestF1).abs() <= 1e-9 && (t - fallback).abs() < (best - fallback).abs())) {
        bestF1 = f1;
        best = t;
      }
    }
    if (bestF1 > 0) out[c] = best;
  }
  return out;
}

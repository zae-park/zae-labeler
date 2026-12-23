// lib/src/features/review/logic/project_stats.dart
//
// 검수·통계 화면에 필요한 값을 한 번에 계산합니다(순수 함수, 저장소 접근 없음).
import '../../../core/models/label/classification_label_model.dart';
import '../../../core/models/label/label_model.dart';
import '../../../core/models/label/segmentation_label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../../core/logic/cross_pairing.dart';
import '../../../core/logic/label_validator.dart';

/// 검수 목록의 한 줄(탐색 단위: 데이터 1건, 교차 분류는 데이터 쌍).
class ReviewItem {
  /// 라벨링 화면의 탐색 위치(라벨링 화면을 이 위치로 엽니다)
  final int index;

  /// dataId(교차 분류는 pairId) — 라벨·검수 표시의 키
  final String id;

  /// 보여줄 이름(교차 분류는 "a ↔ b")
  final String name;
  final LabelStatus status;

  /// 이 항목에 쓰인 클래스(교차 분류는 relation)
  final Set<String> classes;

  /// 클래스별 개수(상자 수·칠한 칸 수, 분류는 1)
  final Map<String, int> counts;
  final ReviewMark? mark;

  /// AI 초벌 기록(확인 전·후). AI가 손대지 않았으면 null.
  final AiDraft? aiDraft;

  const ReviewItem({
    required this.index,
    required this.id,
    required this.name,
    required this.status,
    required this.classes,
    required this.counts,
    required this.mark,
    this.aiDraft,
  });
}

/// 클래스 하나의 통계.
class ClassStat {
  final String name;

  /// 이 클래스가 쓰인 항목 수
  final int items;

  /// 개수(상자 수·칠한 칸 수 — 분류에서는 [items]와 같음)
  final int instances;

  /// 프로젝트 클래스 목록에 없는(지워진) 클래스
  final bool unknown;

  const ClassStat({required this.name, required this.items, required this.instances, this.unknown = false});
}

class ProjectStats {
  final List<ReviewItem> items;
  final List<ClassStat> classes;
  final int complete, warning, incomplete;
  final int approved, needsFix, aiSuggested;

  /// 확인을 마친 AI 초벌: 그대로 확인 / 사람이 고친 뒤 확인
  final int aiAsIs, aiEdited;

  /// 사람이 고친 AI 초벌(확인 전 포함)
  final int aiEditedAll;

  const ProjectStats({
    required this.items,
    required this.classes,
    required this.complete,
    required this.warning,
    required this.incomplete,
    required this.approved,
    required this.needsFix,
    this.aiSuggested = 0,
    this.aiAsIs = 0,
    this.aiEdited = 0,
    this.aiEditedAll = 0,
  });

  /// AI 초벌이 하나라도 있었는지
  bool get hasAiDrafts => aiSuggested + aiAsIs + aiEdited > 0;

  /// 확인한 AI 초벌 중 고치지 않고 받아들인 비율(0~1). 확인한 게 없으면 null.
  double? get aiAcceptRate => aiAsIs + aiEdited == 0 ? null : aiAsIs / (aiAsIs + aiEdited);

  int get total => items.length;

  /// 아무 표시가 없는 항목(AI 제안은 따로 셈)
  int get unreviewed => total - approved - needsFix - aiSuggested;

  /// 사람이 아직 확인하지 않은 라벨(표시 없음 또는 AI 제안). "보이는 항목 확인"의 대상입니다.
  static bool awaitsApproval(ReviewItem i) => i.status != LabelStatus.incomplete && (i.mark == null || i.mark!.status == ReviewStatus.aiSuggested);

  /// 라벨이 있는(완료·경고) 항목 중 검수하지 않은 수
  int get labeledUnreviewed => items.where(awaitsApproval).length;

  double get progress => total == 0 ? 0 : complete / total;

  /// 개수 단위가 분류(항목당 1)와 다른 모드인지 — 상자 수·칠한 칸 수
  static bool countsInstances(LabelingMode mode) => switch (mode) {
    LabelingMode.boundingBox || LabelingMode.polygon || LabelingMode.singleClassSegmentation || LabelingMode.multiClassSegmentation => true,
    _ => false,
  };
}

/// 라벨 하나에서 클래스별 개수를 뽑습니다.
Map<String, int> classCountsOf(LabelModel? m) {
  if (m == null || !m.isLabeled) return const {};
  if (m is SingleClassificationLabelModel) {
    final l = m.label;
    return l == null || l.isEmpty ? const {} : {l: 1};
  }
  if (m is MultiClassificationLabelModel) return {for (final c in m.label ?? const <String>{}) c: 1};
  if (m is CrossClassificationLabelModel) {
    final r = m.label?.relation ?? '';
    return r.isEmpty ? const {} : {r: 1};
  }
  if (m is SegmentationLabelModel) {
    return {
      for (final s in m.label?.segments.values ?? const <Segment>[])
        if (s.indices.isNotEmpty) s.classLabel: s.indices.length,
    };
  }
  if (m is TimeSpanLabelModel) {
    final out = <String, int>{};
    for (final s in m.spans) {
      out[s.classLabel] = (out[s.classLabel] ?? 0) + 1;
    }
    return out;
  }
  if (m is BoundingBoxLabelModel) {
    final out = <String, int>{};
    for (final b in m.boxes) {
      out[b.classLabel] = (out[b.classLabel] ?? 0) + 1;
    }
    return out;
  }
  if (m is PolygonLabelModel) {
    final out = <String, int>{};
    for (final g in m.polygons.where((g) => g.isValid)) {
      out[g.classLabel] = (out[g.classLabel] ?? 0) + 1;
    }
    return out;
  }
  // 텍스트 구간: 클래스마다 구간 수
  if (m is TextSpanLabelModel) {
    final counts = <String, int>{};
    for (final s in m.spans) {
      counts[s.classLabel] = (counts[s.classLabel] ?? 0) + 1;
    }
    return counts;
  }
  // 키포인트: 이름마다 그 점이 찍힌 객체 수(항목당 1로 셈 — 객체 수는 행 요약에서)
  if (m is KeypointLabelModel)
    return {
      for (final i in m.instances)
        for (final k in i.points) k.name: 1,
    };
  return const {};
}

/// 진행 단위(id, 이름) 목록. 교차 분류는 데이터 쌍, 나머지는 데이터 1건.
List<(String, String)> reviewUnitsOf(Project project) {
  if (project.mode != LabelingMode.crossClassification) return [for (final d in project.dataInfos) (d.id, d.fileName)];
  final names = {for (final d in project.dataInfos) d.id: d.fileName};
  return [
    for (final p in generateCrossPairs([for (final d in project.dataInfos) d.id])) (p.pairId, '${names[p.sourceId]} ↔ ${names[p.targetId]}'),
  ];
}

/// 한 항목의 상태·클래스·검수 표시. 라벨 하나만 있으면 되므로 전체 통계 없이 한 항목을 볼 때 씁니다.
ReviewItem reviewItemOf(Project project, int index, String id, String name, LabelModel? label) {
  final counts = classCountsOf(label);
  return ReviewItem(
    index: index,
    id: id,
    name: name,
    status: LabelValidator.getStatus(project, label),
    classes: counts.keys.toSet(),
    counts: counts,
    mark: project.review[id],
    aiDraft: project.review.aiDraftOf(id),
  );
}

ProjectStats computeProjectStats(Project project, List<LabelModel> labels) {
  final byId = {for (final m in labels) m.dataId: m};
  final units = reviewUnitsOf(project);

  final items = <ReviewItem>[];
  final classItems = <String, int>{};
  final classInstances = <String, int>{};
  var complete = 0, warning = 0, approved = 0, needsFix = 0, aiSuggested = 0, aiAsIs = 0, aiEdited = 0, aiEditedAll = 0;

  for (var i = 0; i < units.length; i++) {
    final (id, name) = units[i];
    final item = reviewItemOf(project, i, id, name, byId[id]);
    final ReviewItem(:status, :counts, :mark, aiDraft: draft) = item;
    if (status == LabelStatus.complete) complete++;
    if (status == LabelStatus.warning) warning++;
    if (mark?.status == ReviewStatus.approved) approved++;
    if (mark?.status == ReviewStatus.needsFix) needsFix++;
    if (mark?.status == ReviewStatus.aiSuggested) aiSuggested++;
    if (draft != null) {
      if (draft.edited) aiEditedAll++;
      if (mark?.status == ReviewStatus.approved) draft.edited ? aiEdited++ : aiAsIs++;
    }
    for (final e in counts.entries) {
      classItems[e.key] = (classItems[e.key] ?? 0) + 1;
      classInstances[e.key] = (classInstances[e.key] ?? 0) + e.value;
    }
    items.add(item);
  }

  final known = project.classes.toSet();
  final classes = [
    for (final c in project.classes) ClassStat(name: c, items: classItems[c] ?? 0, instances: classInstances[c] ?? 0),
    for (final c in classItems.keys.where((c) => !known.contains(c)).toList()..sort())
      ClassStat(name: c, items: classItems[c]!, instances: classInstances[c]!, unknown: true),
  ];

  return ProjectStats(
    items: items,
    classes: classes,
    complete: complete,
    warning: warning,
    incomplete: units.length - complete - warning,
    approved: approved,
    needsFix: needsFix,
    aiSuggested: aiSuggested,
    aiAsIs: aiAsIs,
    aiEdited: aiEdited,
    aiEditedAll: aiEditedAll,
  );
}

enum StatusFilter { all, complete, warning, incomplete }

enum ReviewFilter {
  all,
  unreviewed,
  approved,
  needsFix,
  aiSuggested,

  /// 사람이 고친 AI 초벌(확인 전·후)
  aiEdited,

  /// 공동 작업에서 의견이 갈려 검수 대기 중인 항목
  disputed,
}

/// 검수 목록 거르기. [classFilter]가 있으면 그 클래스가 쓰인 항목만. [disputed]: 검수 대기 중인 항목 id.
List<ReviewItem> filterReviewItems(
  List<ReviewItem> items, {
  StatusFilter status = StatusFilter.all,
  ReviewFilter review = ReviewFilter.all,
  String? classFilter,
  String query = '',
  Set<String> disputed = const {},
}) {
  final q = query.trim().toLowerCase();
  return [
    for (final it in items)
      if (switch (status) {
            StatusFilter.all => true,
            StatusFilter.complete => it.status == LabelStatus.complete,
            StatusFilter.warning => it.status == LabelStatus.warning,
            StatusFilter.incomplete => it.status == LabelStatus.incomplete,
          } &&
          switch (review) {
            ReviewFilter.all => true,
            ReviewFilter.unreviewed => it.mark == null,
            ReviewFilter.approved => it.mark?.status == ReviewStatus.approved,
            ReviewFilter.needsFix => it.mark?.status == ReviewStatus.needsFix,
            ReviewFilter.aiSuggested => it.mark?.status == ReviewStatus.aiSuggested,
            ReviewFilter.aiEdited => it.aiDraft?.edited ?? false,
            ReviewFilter.disputed => disputed.contains(it.id),
          } &&
          (classFilter == null || it.classes.contains(classFilter)) &&
          (q.isEmpty || it.name.toLowerCase().contains(q)))
        it,
  ];
}

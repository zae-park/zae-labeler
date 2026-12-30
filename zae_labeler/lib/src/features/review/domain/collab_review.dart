// lib/src/features/review/domain/collab_review.dart
//
// 공동 작업 프로젝트의 검수 요약: 의견 불일치 항목, 품질 지표, 멤버 이름.
// 다른 기능(PC 에이전트 질문 도구 등)이 공동 작업 내부를 몰라도 쓸 수 있게 값만 담습니다.
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_review.dart';
import '../../cloud/cloud.dart' show ProjectSubmissions;
import 'quality_stats.dart';

/// 공동 작업 제출 현황: 지금 라벨 그대로 검수에 낸 항목과, 그중 아직 확인하지 않은 항목.
class SubmissionStatus {
  /// 항목 id → 낸 사람(uid)
  final Map<String, String> submitted;

  /// 냈지만 아직 확인하지 않은 항목(검수 화면의 "제출됨" 필터와 같음)
  final Set<String> waiting;
  const SubmissionStatus({this.submitted = const {}, this.waiting = const {}});

  static const empty = SubmissionStatus();

  /// [labels]: 항목 id → 지금 라벨. 낸 뒤 라벨이 바뀐 항목은 빠집니다(다시 내야 함).
  factory SubmissionStatus.of(ProjectSubmissions subs, Map<String, LabelModel?> labels, ReviewMark? Function(String id) markOf) {
    if (subs.isEmpty) return empty;
    final submitted = <String, String>{
      for (final id in subs.itemIds)
        if (labels.containsKey(id))
          if (subs.submitterOf(id, labels[id]) case final who?) id: who,
    };
    return SubmissionStatus(
      submitted: submitted,
      waiting: {
        for (final id in submitted.keys)
          if (markOf(id)?.status != ReviewStatus.approved) id,
      },
    );
  }

  /// 사람별 낸 수
  Map<String, int> get byUser {
    final out = <String, int>{};
    for (final who in submitted.values) {
      out[who] = (out[who] ?? 0) + 1;
    }
    return out;
  }
}

class CollabReview {
  /// 검수자가 정리해야 하는 의견 불일치 항목
  final Set<String> openDisputes;

  /// 정리를 마친 의견 불일치 항목
  final Set<String> resolvedDisputes;

  /// 품질 지표(셀 값이 없으면 null)
  final QualityReport? quality;

  /// uid → 보여줄 이름
  final Map<String, String> names;

  /// 로그인한 사용자 uid
  final String? me;

  /// 제출 기록(작업자가 검수에 낸 항목과 낼 때의 라벨 지문)
  final ProjectSubmissions submissions;

  const CollabReview({
    this.openDisputes = const {},
    this.resolvedDisputes = const {},
    this.quality,
    this.names = const {},
    this.me,
    this.submissions = ProjectSubmissions.empty,
  });

  /// 멤버 이름(나면 [meLabel], 모르면 [unknown])
  String nameOf(String uid, {String meLabel = 'me', String unknown = 'member'}) {
    if (uid == me) return meLabel;
    final n = names[uid]?.trim() ?? '';
    return n.isEmpty ? unknown : n;
  }
}

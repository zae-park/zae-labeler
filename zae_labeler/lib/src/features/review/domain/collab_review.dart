// lib/src/features/review/domain/collab_review.dart
//
// 공동 작업 프로젝트의 검수 요약: 의견 불일치 항목, 품질 지표, 멤버 이름.
// 다른 기능(PC 에이전트 질문 도구 등)이 공동 작업 내부를 몰라도 쓸 수 있게 값만 담습니다.
import 'quality_stats.dart';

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

  const CollabReview({this.openDisputes = const {}, this.resolvedDisputes = const {}, this.quality, this.names = const {}, this.me});

  /// 멤버 이름(나면 [meLabel], 모르면 [unknown])
  String nameOf(String uid, {String meLabel = 'me', String unknown = 'member'}) {
    if (uid == me) return meLabel;
    final n = names[uid]?.trim() ?? '';
    return n.isEmpty ? unknown : n;
  }
}

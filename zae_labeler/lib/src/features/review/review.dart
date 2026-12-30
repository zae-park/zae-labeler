// lib/src/features/review/review.dart
//
// review 기능의 공개 진입점: 검수·통계.
// 다른 기능은 이 파일만 불러옵니다(내부 파일을 직접 부르면 check_layers가 실패). 밖에 새 이름이 필요하면 여기에 추가하세요.
export 'application/review_providers.dart'
    show projectByIdProvider, projectSubmissionStatusProvider, readCollabReview, reviewLabelsProvider, reviewMarkProvider;
export 'domain/ai_action.dart' show AiAction, AiActionError, AiActionKind, AiActionState, aiActionMaxItems, aiActionMaxPerReply, parseAiAction;
export 'domain/collab_review.dart' show CollabReview, SubmissionStatus;
export 'domain/project_stats.dart' show ClassStat, ProjectStats, ReviewItem, computeProjectStats, reviewItemOf, reviewUnitsOf;
export 'domain/quality_stats.dart' show MemberQuality, QualityReport;
export 'presentation/ai_action_card.dart' show AiActionCard;
export 'presentation/review_mark_button.dart' show ReviewMarkButton, approvalFor, toggleReviewMark;
export 'presentation/prediction_import_dialog.dart' show canImportPredictions, importPredictions;
export 'presentation/review_page.dart' show ReviewPage;

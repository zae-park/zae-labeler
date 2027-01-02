// lib/src/features/autolabel/autolabel.dart
//
// autolabel 기능의 공개 진입점: API 키 자동 라벨링.
// 다른 기능은 이 파일만 불러옵니다(내부 파일을 직접 부르면 check_layers가 실패). 밖에 새 이름이 필요하면 여기에 추가하세요.
export 'data/claude_labeler.dart' show autoLabelModelName, autoLabelModels;
export 'application/auto_label_provider.dart' show autoLabelSettingsProvider;
export 'presentation/ask_ai_panel.dart' show AskAiButton, showAskAiPanel;
export 'presentation/auto_label_dialog.dart' show AutoLabelButton, autoLabelUndoMessage, canAutoLabel, showAutoLabelDialog, undoLastAutoLabelRun;
export 'application/auto_label_undo.dart' show lastAutoLabelRunProvider;
export 'presentation/model_hub_view.dart' show ModelHubView;
export 'presentation/smart_segment.dart' show smartSegmenterFor, smartSegmentModelState, smartSegmentModelName, smartSegmentOnGpu;
export 'application/local_models_provider.dart' show LocalModelStatus, LocalModelState;

// lib/src/features/label/label.dart
//
// label 기능의 공개 진입점: 라벨링 화면·라벨 유스케이스·내보내기.
// 다른 기능은 이 파일만 불러옵니다(내부 파일을 직접 부르면 check_layers가 실패). 밖에 새 이름이 필요하면 여기에 추가하세요.
export 'providers/label_di.dart' show labelUseCasesProvider;
export 'ui/dialogs/export_dialog.dart' show showExportDialog;
export 'ui/pages/labeling_page.dart' show LabelingPage;
export 'ui/widgets/quick_menu.dart' show isTouchPlatform;
export 'ui/widgets/segmentation_grid.dart' show segmentationColorFor;
export 'use_cases/label_use_cases.dart' show LabelUseCases, LabelingSummary;

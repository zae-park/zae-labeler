// lib/src/features/project/project.dart
//
// project 기능의 공개 진입점: 프로젝트 목록·편집.
// 다른 기능은 이 파일만 불러옵니다(내부 파일을 직접 부르면 check_layers가 실패). 밖에 새 이름이 필요하면 여기에 추가하세요.
export 'application/project_providers.dart' show projectListProvider, projectProgressProvider, projectSummaryProvider;
export 'presentation/widgets/mode_icon.dart' show LabelingModeAccent, LabelingModeIcon, ModeIconBox, fileTypeIcon, fileTypeName, kindDesc, kindLabel;

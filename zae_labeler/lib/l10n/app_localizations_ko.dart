// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get app_title => 'Zae-Labeler: 데이터 라벨링 앱';

  @override
  String get common_ok => '확인';

  @override
  String get common_cancel => '취소';

  @override
  String get common_error => '오류';

  @override
  String get common_warning => '경고';

  @override
  String get common_loading => '로딩중';

  @override
  String get common_success => '성공';

  @override
  String get splashPage_start => '시작하기';

  @override
  String get splashPage_error => '계정은 이미 가입되어 있었습니다. 다른 방법으로 다시 시도해주세요.';

  @override
  String get splashPage_google => 'Google 로그인';

  @override
  String get splashPage_github => 'Github 로그인';

  @override
  String get splashPage_guest => '비회원 로그인';

  @override
  String get splashPage_guest_guide => '비회원 모드';

  @override
  String get splashPage_guest_message =>
      '비회원 모드는 개발중인 app(외부링크)로 리다이렉팅됩니다. \n비회원 모드에서는 작업 내용이 브라우저에 저장되며, 작업 내용이 삭제될 수 있습니다. 이동할까요?';

  @override
  String get splashPage_guest_cancel => '아뇨';

  @override
  String get splashPage_guest_confirm => '네';

  @override
  String get projectList_title => '프로젝트';

  @override
  String get projectList_empty => '프로젝트가 없습니다. 프로젝트를 생성해주세요.';

  @override
  String get appbar_refresh => '새로고침';

  @override
  String get appbar_language => '언어 선택';

  @override
  String get appbar_project_create => '프로젝트 생성';

  @override
  String get appbar_project_import => '프로젝트 가져오기';

  @override
  String get projectTile_mode => '모드';

  @override
  String get projectTile_label => '라벨링';

  @override
  String get projectTile_edit => '수정';

  @override
  String get projectTile_download => '프로젝트 파일 내려받기';

  @override
  String get projectTile_delete => '삭제';

  @override
  String get projectTile_deleteEnsure => '프로젝트를 삭제하시겠습니까?';

  @override
  String get projectTile_deleteMessage => '프로젝트가 성공적으로 삭제되었습니다';

  @override
  String get configPage_title_create => '새 프로젝트 생성';

  @override
  String get configPage_title_edit => '프로젝트 수정';

  @override
  String get configPage_project_name => '프로젝트 이름';

  @override
  String get configPage_labeling_mode => '라벨링 모드';

  @override
  String get configPage_classes => '클래스';

  @override
  String get configPage_dataList => '데이터 목록';

  @override
  String get configPage_confirm => '확인';

  @override
  String get progressBar_complete => '라벨 있음';

  @override
  String get progressBar_incomplete => '라벨 없음';

  @override
  String get progressBar_warning => '경고';

  @override
  String labeling_status_summary(
    Object complete,
    Object warning,
    Object incomplete,
  ) {
    return '라벨 있음: $complete  |  주의: $warning  |  라벨 없음: $incomplete';
  }

  @override
  String get navigation_prev => '이전';

  @override
  String get navigation_next => '다음';

  @override
  String get project_name => '프로젝트 이름';

  @override
  String get labeling_mode => '라벨링 모드';

  @override
  String get add_class => '클래스 추가';

  @override
  String get class_list => '클래스 목록';

  @override
  String get save_project => '프로젝트 저장';

  @override
  String get select_directory => '디렉토리 선택';

  @override
  String get upload_file => '파일 업로드';

  @override
  String get message_import_project_failed => '프로젝트 가져오기에 실패했습니다.';

  @override
  String get message_import_project_success => '프로젝트 가져오기에 성공했습니다.';

  @override
  String get common_retry => '다시 시도';

  @override
  String get common_add => '추가';

  @override
  String get app_startFailed => '앱을 시작하지 못했습니다.';

  @override
  String get appbar_theme => '테마';

  @override
  String get appbar_refreshProgress => '진행률 새로고침';

  @override
  String get theme_system => '시스템 설정';

  @override
  String get theme_light => '라이트';

  @override
  String get theme_dark => '다크';

  @override
  String get mode_singleClassification => '항목 분류 (하나만)';

  @override
  String get mode_multiClassification => '항목 분류 (여러 개)';

  @override
  String get mode_crossClassification => '두 항목 비교';

  @override
  String get mode_singleClassSegmentation => '영역 칠하기 (있다/없다)';

  @override
  String get mode_multiClassSegmentation => '영역 칠하기 (여러 클래스)';

  @override
  String projectList_loadFailed(String error) {
    return '프로젝트를 불러오지 못했습니다: $error';
  }

  @override
  String projectTile_downloadFailed(String error) {
    return '다운로드에 실패했습니다: $error';
  }

  @override
  String get configPage_className => '클래스 이름';

  @override
  String get configPage_selectFiles => '파일 선택';

  @override
  String get configPage_selectDirectory => '데이터 폴더 선택';

  @override
  String get configPage_saving => '저장 중…';

  @override
  String get configPage_saveFailed => '프로젝트를 저장할 수 없습니다.';

  @override
  String configPage_created(String name) {
    return '\"$name\" 프로젝트를 만들었습니다.';
  }

  @override
  String configPage_updated(String name) {
    return '\"$name\" 프로젝트를 수정했습니다.';
  }

  @override
  String get configPage_nameRequired => '프로젝트 이름을 입력해 주세요.';

  @override
  String get labeling_initFailed => '라벨링 화면을 열지 못했습니다.';

  @override
  String get labeling_noData => '라벨링할 데이터가 없습니다.';

  @override
  String get labeling_crossNeedsTwo => '교차 분류에는 데이터가 2개 이상 필요합니다.';

  @override
  String get labeling_exportZip => '라벨 ZIP으로 내려받기';

  @override
  String get labeling_exportDone => '라벨을 내보냈습니다.';

  @override
  String labeling_exportFailed(String error) {
    return '내보내기에 실패했습니다: $error';
  }

  @override
  String labeling_position(String position, String name) {
    return '데이터 $position, $name';
  }

  @override
  String get segmentation_eraser => '지우개';

  @override
  String get segmentation_clear => '라벨 초기화';

  @override
  String get viewer_noImage => '표시할 이미지가 없습니다.';

  @override
  String get viewer_noJson => '불러온 JSON이 없습니다.';

  @override
  String get viewer_emptyJson => '비어 있는 JSON입니다.';

  @override
  String get viewer_unsupported => '지원되지 않는 파일 형식입니다.';

  @override
  String get notFound_title => '페이지를 찾을 수 없습니다';

  @override
  String get notFound_message => '존재하지 않는 페이지입니다.\n5초 후 홈으로 이동합니다.';

  @override
  String get notFound_goHome => '지금 이동하기';

  @override
  String get common_close => '닫기';

  @override
  String get labeling_classes => '클래스';

  @override
  String get labeling_autoAdvance => '라벨 선택 후 다음으로';

  @override
  String get labeling_nextIncomplete => '다음 빈 항목';

  @override
  String get labeling_allComplete => '모든 항목을 라벨링했습니다.';

  @override
  String get labeling_saving => '저장 중…';

  @override
  String get labeling_saved => '저장됨';

  @override
  String get labeling_saveFailed => '저장 실패';

  @override
  String get labeling_shortcuts => '단축키';

  @override
  String get labeling_source => '기준';

  @override
  String get labeling_target => '대상';

  @override
  String get shortcut_prevNext => '이전 / 다음 항목';

  @override
  String get shortcut_firstLast => '처음 / 마지막 항목';

  @override
  String get shortcut_nextIncomplete => '라벨이 없는 다음 항목';

  @override
  String get shortcut_selectClass => '클래스 1~9 선택';

  @override
  String get shortcut_help => '단축키 보기';

  @override
  String get shortcut_zoom => '확대/축소 (휠 누른 채 드래그: 이동)';

  @override
  String get shortcut_eraser => '지우개 켜기/끄기';

  @override
  String get shortcut_segTools => '브러시 / 채우기 / 엣지 따기';

  @override
  String get shortcut_edgeClose => '엣지 따기: 채우기 / 취소';

  @override
  String get shortcut_brush => '브러시 작게 / 크게';

  @override
  String get shortcut_undoRedo => '실행 취소 / 다시 실행';

  @override
  String get segmentation_brushSize => '브러시 크기';

  @override
  String get segmentation_resolution => '마스크 해상도 (한 변 칸 수)';

  @override
  String get segmentation_toolBrush => '브러시';

  @override
  String get segmentation_toolFill => '채우기';

  @override
  String get segmentation_toolEdge => '엣지 따기';

  @override
  String get segmentation_fillHint => '점을 누르면 이어진 비슷한 칸으로 퍼져 채웁니다.';

  @override
  String get segmentation_fillByColor => '이미지 색';

  @override
  String get segmentation_fillByMask => '칠한 영역';

  @override
  String get segmentation_tolerance => '색 허용 범위';

  @override
  String get segmentation_edgeHint =>
      '물체 경계를 따라 점을 찍으면 선이 경계에 붙습니다. 첫 점을 누르거나 Enter로 안쪽을 채웁니다. Backspace는 마지막 점 취소, Esc는 전체 취소.';

  @override
  String get segmentation_edgeClose => '외곽선 채우기';

  @override
  String get segmentation_opacity => '마스크 불투명도';

  @override
  String get segmentation_undo => '실행 취소';

  @override
  String get segmentation_redo => '다시 실행';

  @override
  String get segmentation_clearConfirm => '이 항목의 라벨을 모두 지울까요?';

  @override
  String get projectList_new => '새 프로젝트';

  @override
  String get projectList_search => '프로젝트 검색';

  @override
  String get projectList_sort => '정렬';

  @override
  String get sort_default => '기본 순서';

  @override
  String get sort_name => '이름순';

  @override
  String projectList_noMatch(String query) {
    return '\"$query\"와 일치하는 프로젝트가 없습니다.';
  }

  @override
  String get projectList_emptyTitle => '아직 프로젝트가 없어요';

  @override
  String get projectList_emptyBody =>
      '프로젝트는 라벨링할 이미지, 텍스트와 붙일 이름표를 한데 묶은 거예요. 처음이라면 예제부터 해 보세요.';

  @override
  String projectTile_dataCount(int count) {
    return '데이터 $count개';
  }

  @override
  String projectTile_classCount(int count) {
    return '클래스 $count개';
  }

  @override
  String get projectTile_more => '더 보기';

  @override
  String get projectTile_files => '내보내기와 백업';

  @override
  String get projectTile_exportHint => 'COCO, YOLO 등 학습용 형식으로 받기';

  @override
  String get projectTile_downloadHint => '설정과 라벨을 담은 파일 (다른 기기에서 가져오기)';

  @override
  String projectTile_progress(int complete, int total) {
    return '라벨 $complete / $total';
  }

  @override
  String get account_signedOut => '로그인하지 않음';

  @override
  String get account_localOnly => '프로젝트가 이 기기에만 저장됩니다.';

  @override
  String get account_syncInfo =>
      '로그인하면 프로젝트와 라벨을 여러 기기에서 이어서 작업할 수 있습니다.\n데이터 파일은 기기마다 따로 보관됩니다.';

  @override
  String get account_signIn => '로그인';

  @override
  String get account_signOut => '로그아웃';

  @override
  String get account_signOutConfirm => '로그아웃할까요? 계정에 저장된 프로젝트는 그대로 남습니다.';

  @override
  String get account_google => 'Google로 계속';

  @override
  String get account_github => 'GitHub로 계속';

  @override
  String get account_menu => '계정';

  @override
  String get settings_title => '설정';

  @override
  String get settings_appearance => '화면';

  @override
  String get settings_language => '언어';

  @override
  String get settings_labeling => '라벨링';

  @override
  String get settings_about => '정보';

  @override
  String get settings_build => '빌드';

  @override
  String get settings_help => '시작 안내 다시 보기';

  @override
  String get common_back => '이전';

  @override
  String get configPage_stepBasics => '이름과 모드';

  @override
  String get configPage_stepData => '데이터';

  @override
  String get configPage_create => '프로젝트 만들기';

  @override
  String get configPage_classHint =>
      '클래스는 붙일 이름표예요(예: 고양이, 개). 이름을 입력하고 Enter를 누르거나, 쉼표로 나눠 한 번에 붙여 넣어요.';

  @override
  String get configPage_classOrderHint =>
      '이름을 누르면 바꿀 수 있고, 손잡이를 끌면 순서가 바뀌어요. 앞의 9개에는 1~9 단축키가 붙어요.';

  @override
  String get configPage_noClasses => '아직 클래스가 없습니다.';

  @override
  String get configPage_noData => '아직 데이터가 없습니다. 라벨링할 파일을 추가하세요.';

  @override
  String get configPage_clearData => '모두 삭제';

  @override
  String configPage_clearDataConfirm(int count) {
    return '이 프로젝트의 데이터 $count개를 모두 삭제할까요?';
  }

  @override
  String get configPage_modeChangeTitle => '라벨링 모드를 바꿀까요?';

  @override
  String configPage_modeChangeBody(int count) {
    return '저장된 라벨 $count개가 삭제되며 되돌릴 수 없습니다.';
  }

  @override
  String get configPage_modeChange => '모드 변경';

  @override
  String get mode_desc_singleClassification => '항목마다 클래스를 하나만 고릅니다.';

  @override
  String get mode_desc_multiClassification => '항목마다 클래스를 여러 개 고를 수 있습니다.';

  @override
  String get mode_desc_crossClassification => '두 항목씩 짝지어 비교하고 관계를 라벨링합니다.';

  @override
  String get mode_desc_singleClassSegmentation => '한 클래스가 있는 곳을 칠합니다(이진 마스크).';

  @override
  String get mode_desc_multiClassSegmentation =>
      '영역을 칠하고, 픽셀마다 여러 클래스 중 하나를 붙입니다.';

  @override
  String get fileType_image => '이미지';

  @override
  String get fileType_series => '시계열';

  @override
  String get fileType_object => 'JSON';

  @override
  String get fileType_other => '기타';

  @override
  String get splash_tagline => '설치 없이 브라우저에서 바로 라벨링';

  @override
  String get splash_continueGuest => '로그인 없이 시작';

  @override
  String get splash_guestInfo => '로그인하지 않으면 프로젝트와 라벨은 이 브라우저에만 저장됩니다.';

  @override
  String splash_conflict(String email) {
    return '$email은(는) 다른 로그인 방법으로 가입되어 있습니다. 그 방법으로 먼저 로그인해 주세요.';
  }

  @override
  String get common_gotIt => '확인';

  @override
  String get export_title => '라벨 내보내기';

  @override
  String get export_formats => '형식';

  @override
  String get export_formatsHint => '하나 이상 고르세요. 여러 개를 고르면 ZIP 하나로 묶습니다.';

  @override
  String get export_options => '옵션';

  @override
  String get export_includeData => '원본 데이터 파일 포함';

  @override
  String get export_includeDataHint => 'ZIP 안의 data/ 폴더에 넣습니다.';

  @override
  String get export_labeledOnly => '라벨이 있는 항목만';

  @override
  String get export_resultZip => 'ZIP 파일 하나로 받습니다.';

  @override
  String get export_resultSingle => '파일 하나로 받습니다.';

  @override
  String get export_browserNote => '파일은 브라우저 안에서 만들어지며 어디에도 업로드되지 않습니다.';

  @override
  String get export_run => '내보내기';

  @override
  String get export_running => '준비 중…';

  @override
  String export_done(String name) {
    return '$name 파일을 내보냈습니다.';
  }

  @override
  String get export_noFormat => '형식을 하나 이상 고르세요.';

  @override
  String get fmt_appJson => 'ZAE Labeler JSON';

  @override
  String get fmt_appJson_desc => '모든 정보를 담은 앱 형식. 다시 가져올 수 있습니다.';

  @override
  String get fmt_csv => 'CSV';

  @override
  String get fmt_csv_desc => '항목마다 한 줄(상자, 다각형, 객체 모드는 도형마다). 엑셀에서 열립니다.';

  @override
  String get fmt_jsonl => 'JSON Lines';

  @override
  String get fmt_jsonl_desc => '한 줄에 항목 하나. 스크립트로 처리하기 좋습니다.';

  @override
  String get fmt_oneHotCsv => '원-핫 CSV';

  @override
  String get fmt_oneHotCsv_desc => '클래스마다 0/1 열. 학습 데이터로 바로 씁니다.';

  @override
  String get fmt_classFolders => '클래스별 폴더';

  @override
  String get fmt_classFolders_desc => '원본 파일을 클래스 이름 폴더에 나눠 담습니다. 이미지 분류 학습용.';

  @override
  String get fmt_pairCsv => '쌍 CSV';

  @override
  String get fmt_pairCsv_desc => '기준 파일, 대상 파일, 관계를 한 줄씩.';

  @override
  String get fmt_maskPng => '마스크 PNG';

  @override
  String get fmt_maskPng_desc => '원본 크기의 마스크. 픽셀 값이 클래스 번호입니다(classes.csv 참고).';

  @override
  String get fmt_coco => 'COCO JSON';

  @override
  String get fmt_coco_desc =>
      'COCO 형식 주석: 세그멘테이션은 RLE 마스크, 그 밖에는 상자, 다각형, 키포인트.';

  @override
  String get sync_title => '클라우드 동기화';

  @override
  String get sync_desc =>
      '작업은 항상 이 브라우저에 먼저 저장됩니다. 동기화를 켜면 \'지금 동기화\'를 누르거나 라벨링 화면을 나갈 때, 탭을 벗어날 때 변경 사항을 올립니다.';

  @override
  String get sync_needSignIn => '로그인하면 사용할 수 있습니다.';

  @override
  String get sync_now => '지금 동기화';

  @override
  String get sync_syncing => '동기화 중…';

  @override
  String sync_lastSynced(String time) {
    return '마지막 동기화 $time';
  }

  @override
  String get sync_never => '아직 동기화하지 않음';

  @override
  String sync_pending(int count) {
    return '올릴 변경이 있는 프로젝트 $count개';
  }

  @override
  String get sync_upToDate => '최신 상태';

  @override
  String sync_failed(String error) {
    return '동기화 실패: $error';
  }

  @override
  String get sync_done => '동기화 완료';

  @override
  String get sync_off => '클라우드 동기화가 꺼져 있음';

  @override
  String get session_title => '로그인 유지';

  @override
  String get session_hint => '이 기간 동안 앱을 쓰지 않으면 자동으로 로그아웃합니다.';

  @override
  String get session_browser => '브라우저를 닫을 때까지';

  @override
  String get session_days1 => '1일';

  @override
  String get session_days7 => '7일';

  @override
  String get session_days30 => '30일';

  @override
  String get session_forever => '직접 로그아웃할 때까지';

  @override
  String get session_clearOnSignOut => '로그아웃할 때 이 기기의 프로젝트 지우기';

  @override
  String get session_clearHint =>
      '먼저 변경 사항을 올린 뒤 지웁니다. 데이터 파일(이미지 등)은 클라우드에 없어 다음에 다시 골라야 합니다.';

  @override
  String get session_clearNeedsSync => '데이터를 잃지 않도록 클라우드 동기화를 켜야 쓸 수 있습니다.';

  @override
  String get session_signOutSyncFailed =>
      '변경 사항을 올리지 못해 로그아웃하지 않았고 아무것도 지우지 않았습니다.';

  @override
  String get session_cleared => '로그아웃하고 이 기기의 프로젝트를 지웠습니다.';

  @override
  String get data_linkFolder => '폴더 연결';

  @override
  String get data_linkFolderHint => '복사하지 않고 폴더에서 바로 읽습니다(크롬, 엣지).';

  @override
  String get data_filesHint => '파일을 이 브라우저에 복사해 둡니다.';

  @override
  String get data_addUrls => 'URL로 추가';

  @override
  String get data_urlsTitle => 'URL로 데이터 추가';

  @override
  String get data_urlsHint =>
      '한 줄에 http(s) 주소 하나. 서버가 이 사이트의 접근을 허용(CORS)해야 합니다.';

  @override
  String data_added(int count) {
    return '$count개를 추가했습니다.';
  }

  @override
  String get folder_gateTitle => '연결한 폴더 접근 허용';

  @override
  String get folder_gateBody =>
      '이 프로젝트는 컴퓨터의 폴더에서 파일을 바로 읽습니다. 브라우저를 다시 열면 접근 허용을 한 번 더 묻습니다.';

  @override
  String get folder_allow => '접근 허용';

  @override
  String get folder_relink => '폴더 다시 연결';

  @override
  String get folder_missing =>
      '이 브라우저에는 이 폴더의 연결 기록이 없습니다(다른 기기에서 만든 프로젝트 등). 같은 폴더를 다시 골라 주세요.';

  @override
  String get folder_unsupported =>
      '이 브라우저는 연결한 폴더를 열 수 없습니다. 컴퓨터의 크롬이나 엣지를 사용해 주세요.';

  @override
  String get folder_continue => '그대로 계속';

  @override
  String get folder_ready => '준비됨';

  @override
  String get folder_unknown => '연결한 폴더';

  @override
  String get mode_boundingBox => '박스';

  @override
  String get mode_desc_boundingBox => '객체에 사각형을 그리고 클래스를 붙입니다.';

  @override
  String get fmt_yolo => 'YOLO';

  @override
  String get fmt_yolo_desc =>
      '이미지마다 .txt(상자, 다각형은 YOLO-seg, 키포인트는 YOLO-pose)와 classes.txt.';

  @override
  String get bbox_boxes => '상자';

  @override
  String get bbox_hint =>
      '끌어서 새 상자, 눌러서 선택(다시 누르면 겹친 상자), 손잡이, 테두리로 크기, 안쪽을 끌어 이동';

  @override
  String get bbox_noBoxes => '아직 상자가 없습니다. 이미지 위를 끌어서 그려 보세요.';

  @override
  String get bbox_clear => '상자 모두 지우기';

  @override
  String get bbox_clearConfirm => '이 항목의 상자를 모두 지울까요?';

  @override
  String get shortcut_deleteBox => '선택한 상자 지우기';

  @override
  String get shortcut_deselect => '선택 해제';

  @override
  String get shortcut_boxClass => '클래스 고르기(선택한 상자도 바뀜)';

  @override
  String get review_title => '검수와 통계';

  @override
  String get review_needsFix => '수정 필요';

  @override
  String get review_note => '메모';

  @override
  String get review_noteHint => '무엇을 고쳐야 하나요? (선택)';

  @override
  String get review_approved => '확인됨';

  @override
  String get review_approve => '확인';

  @override
  String get review_markNeedsFix => '수정 필요';

  @override
  String get review_clear => '표시 지우기';

  @override
  String get review_markTooltip => '검수 표시';

  @override
  String get review_unreviewed => '미검수';

  @override
  String get review_all => '전체';

  @override
  String get review_overview => '요약';

  @override
  String get review_classes => '클래스 분포';

  @override
  String get review_items => '항목';

  @override
  String review_itemsCount(int count) {
    return '$count개 항목';
  }

  @override
  String review_boxesCount(int count) {
    return '상자 $count개';
  }

  @override
  String review_cellsCount(int count) {
    return '$count칸';
  }

  @override
  String get review_unknownClass => '프로젝트 클래스 목록에 없음';

  @override
  String get review_allClasses => '모든 클래스';

  @override
  String get review_search => '이름으로 찾기';

  @override
  String get review_noMatch => '조건에 맞는 항목이 없습니다.';

  @override
  String get review_approveShown => '보이는 항목 확인';

  @override
  String review_approveShownConfirm(Object count) {
    return '이 목록에서 라벨이 있는 $count개 항목을 확인으로 표시할까요?';
  }

  @override
  String get review_nothingToApprove => '이 목록에 확인할(라벨 있고 검수 안 한) 항목이 없습니다.';

  @override
  String get review_noLabel => '라벨 없음';

  @override
  String review_reviewedOf(Object done, Object total) {
    return '검수 $done / $total';
  }

  @override
  String get review_status => '상태';

  @override
  String get review_reviewFilter => '검수';

  @override
  String get review_clearFilters => '필터 해제';

  @override
  String get status_complete => '라벨 있음';

  @override
  String get status_warning => '경고';

  @override
  String get status_incomplete => '라벨 없음';

  @override
  String get shortcut_reviewApprove => '확인 표시(다시 누르면 해제)';

  @override
  String get shortcut_reviewNeedsFix => '수정 필요 표시(다시 누르면 해제)';

  @override
  String get review_class => '클래스';

  @override
  String get export_approvedOnly => '확인한 항목만';

  @override
  String export_approvedOnlyHint(int count) {
    return '검수에서 확인한 $count개 항목';
  }

  @override
  String get review_aiSuggested => 'AI 제안';

  @override
  String get agent_title => 'AI 에이전트 연결';

  @override
  String get agent_intro =>
      '이미 쓰고 있는 AI 에이전트(Claude, Cursor, VS Code 등)가 데이터를 보고 라벨을 제안하게 합니다. 에이전트는 이 컴퓨터의 작은 도우미 프로그램을 거쳐 이 탭과 바로 연결되고, 중간 서버는 없습니다. 에이전트가 보는 이미지는 그 에이전트의 AI 서비스로 전송됩니다.';

  @override
  String get agent_toggle => '이 탭 연결';

  @override
  String get agent_statusOff => '꺼짐';

  @override
  String get agent_statusSearching =>
      '에이전트 앱을 기다리는 중입니다. 아래에서 에이전트에 zae-labeler를 추가하고 앱을 켜 두세요.';

  @override
  String agent_statusConnected(String client) {
    return '$client 연결됨';
  }

  @override
  String get agent_statusConnectedUnknown => '연결됨';

  @override
  String get agent_statusReplaced => '다른 zae-labeler 탭이 연결을 가져갔습니다.';

  @override
  String get agent_statusUnsupported =>
      '컴퓨터에서 쓸 수 있어요: PC 브라우저(크롬, 엣지) 또는 데스크톱 앱';

  @override
  String get agent_takeBack => '이 탭으로 연결';

  @override
  String get agent_permissionHint =>
      '처음에는 브라우저가 \"로컬 네트워크의 기기 접근\"을 허용할지 물을 수 있습니다. 허용을 누르세요. 이 컴퓨터의 에이전트 도우미와만 통신합니다.';

  @override
  String get agent_installTitle => '1. 에이전트에 zae-labeler 추가';

  @override
  String get agent_installOnce => '앱마다 한 번만 하면 됩니다. 쓰는 앱을 고르세요.';

  @override
  String get agent_claudeDesktopDesc => '확장 파일을 받아 열면 Claude Desktop이 설치합니다.';

  @override
  String get agent_download => '확장 받기';

  @override
  String get agent_deepLinkDesc =>
      '앱이 열리고 zae-labeler를 추가할지 묻습니다. 아무 일도 없으면 앱을 먼저 설치하세요.';

  @override
  String agent_addTo(String app) {
    return '$app에 추가';
  }

  @override
  String get agent_getApp => '앱 받기';

  @override
  String get agent_runInTerminal => '터미널에서 실행:';

  @override
  String get agent_otherApps => '다른 앱';

  @override
  String get agent_otherAppsDesc => '앱의 MCP 서버 설정에 넣으세요:';

  @override
  String get agent_nodeHint =>
      'Cursor, VS Code, 터미널 설정은 Node.js 18 이상이 필요해요(Claude는 필요 없음).';

  @override
  String get agent_useTitle => '2. 에이전트에게 부탁하기';

  @override
  String get agent_reviewHint =>
      '에이전트가 저장한 라벨은 검수 화면에 \"AI 제안\"으로 표시되어 직접 확인할 수 있습니다.';

  @override
  String agent_examplePrompt(String project) {
    return 'zae-labeler로 “$project” 프로젝트에서 라벨이 없는 항목을 라벨링해 줘.';
  }

  @override
  String get agent_examplePromptAny =>
      'zae-labeler로 내 프로젝트에서 라벨이 없는 항목을 라벨링해 줘.';

  @override
  String get agent_askHint => '프로젝트에 대해 물어볼 수도 있습니다:';

  @override
  String agent_exampleQuestion(String project) {
    return 'zae-labeler로 “$project” 프로젝트가 어디까지 됐고 다음에 뭘 하면 좋을지 알려 줘.';
  }

  @override
  String get agent_exampleQuestionAny =>
      'zae-labeler로 내 프로젝트가 어디까지 됐고 다음에 뭘 하면 좋을지 알려 줘.';

  @override
  String get agent_copy => '복사';

  @override
  String get agent_copied => '복사했습니다';

  @override
  String get agent_activity => '활동';

  @override
  String get agent_activityEmpty => '아직 없습니다.';

  @override
  String get agent_clear => '지우기';

  @override
  String get data_dropHere => '놓으면 데이터에 추가합니다';

  @override
  String get data_dropHint => '파일, 폴더, ZIP을 여기로 끌어다 놓아도 됩니다.';

  @override
  String get predict_import => '라벨 가져오기';

  @override
  String get predict_formats =>
      'JSON, JSONL, CSV, COCO, YOLO, Pascal VOC, Label Studio, 또는 이를 묶은 ZIP';

  @override
  String predict_found(int count) {
    return '데이터와 맞는 라벨: $count개';
  }

  @override
  String predict_existing(int count) {
    return '이미 라벨이 있는 항목: $count개';
  }

  @override
  String get predict_overwrite => '기존 라벨도 바꾸기';

  @override
  String get predict_approvedKept =>
      '가져온 라벨은 \"AI 제안\"으로 표시되어 검수할 수 있습니다. 확인한 라벨은 바꾸지 않습니다.';

  @override
  String predict_unmatched(int count) {
    return '이 프로젝트에서 찾지 못한 이름: $count개';
  }

  @override
  String predict_invalid(int count) {
    return '읽을 수 없는 예측: $count개';
  }

  @override
  String get predict_notFound => '찾지 못함';

  @override
  String get predict_nothing => '이 프로젝트 데이터와 맞는 예측이 없습니다.';

  @override
  String predict_importCount(int count) {
    return '$count개 가져오기';
  }

  @override
  String predict_done(int count) {
    return '$count개를 AI 제안으로 가져왔습니다';
  }

  @override
  String predict_failed(String error) {
    return '파일을 읽지 못했습니다: $error';
  }

  @override
  String get ai_autoLabel => 'AI 자동 라벨링';

  @override
  String get ai_keyLabel => 'Anthropic API 키';

  @override
  String get ai_keyHelp =>
      'platform.claude.com에서 키를 만들 수 있습니다. 키는 이 브라우저에만 보관되고 로그아웃하면 지워집니다. 사용 요금은 키의 계정에 청구됩니다.';

  @override
  String get ai_privacy => '파일은 우리 서버를 거치지 않고 이 기기에서 Anthropic으로 바로 전송됩니다.';

  @override
  String get ai_model => '모델';

  @override
  String get ai_modelHint => 'Opus가 가장 정확하고, Haiku가 가장 저렴합니다.';

  @override
  String get ai_forgetKey => '키 지우기';

  @override
  String ai_scopeUnlabeled(int count) {
    return '라벨 없는 항목 ($count개)';
  }

  @override
  String ai_scopeAll(int count) {
    return '사람 라벨까지 승인 안 된 모든 항목 ($count개)';
  }

  @override
  String get ai_limit => '개수';

  @override
  String get ai_limitAll => '전체';

  @override
  String get ai_start => '시작';

  @override
  String get ai_stop => '멈추기';

  @override
  String ai_progress(int done, int total, int saved) {
    return '$total개 중 $done개 처리, $saved개 저장';
  }

  @override
  String ai_failedCount(int count) {
    return '$count개 실패';
  }

  @override
  String ai_stopped(String error) {
    return '멈춤: $error';
  }

  @override
  String ai_finished(int count) {
    return '$count개를 AI 제안으로 저장했습니다. 이 화면에서 검수하세요.';
  }

  @override
  String get ai_nothing => '라벨링할 항목이 없습니다.';

  @override
  String get mode_polygon => '다각형';

  @override
  String get mode_desc_polygon => '객체의 윤곽을 다각형으로 따고 클래스를 붙입니다.';

  @override
  String get mode_keypoint => '키포인트';

  @override
  String get mode_desc_keypoint =>
      '객체마다 이름 붙은 점(관절, 랜드마크 등)을 찍습니다. 클래스가 점 이름입니다.';

  @override
  String get keypoint_nameLabel => '키포인트 이름';

  @override
  String get keypoint_nameHint =>
      '점 이름을 순서대로 넣으세요(예: nose, left_eye, right_eye). 객체마다 하나씩 찍습니다.';

  @override
  String review_polygonsCount(int count) {
    return '다각형 $count개';
  }

  @override
  String get polygon_polygons => '다각형';

  @override
  String get polygon_hint =>
      '클릭해 점 찍기, 첫 점을 누르거나 Enter로 닫기, 도형을 눌러 선택, 점을 끌어 옮기기';

  @override
  String get polygon_noPolygons => '아직 다각형이 없습니다. 이미지를 클릭해 시작하세요.';

  @override
  String get polygon_clear => '다각형 모두 지우기';

  @override
  String get polygon_clearConfirm => '이 항목의 다각형을 모두 지울까요?';

  @override
  String get polygon_finish => '도형 닫기';

  @override
  String get polygon_cancel => '그리던 도형 취소';

  @override
  String polygon_points(int count) {
    return '점 $count개';
  }

  @override
  String get shortcut_finishPolygon => '그리던 도형 닫기';

  @override
  String get shortcut_polygonEsc => '그리던 도형 취소 또는 선택 해제';

  @override
  String get keypoint_hint =>
      '점 이름을 고르고 이미지를 클릭, 다음 빈 점이 자동으로 골라집니다, 점을 끌어 옮기기';

  @override
  String keypoint_object(int n) {
    return '객체 $n';
  }

  @override
  String get keypoint_addObject => '새 객체';

  @override
  String get keypoint_deleteObject => '객체 지우기';

  @override
  String get keypoint_hidden => '가려짐';

  @override
  String keypoint_placed(int placed, int total) {
    return '점 $placed/$total';
  }

  @override
  String get keypoint_clear => '객체 모두 지우기';

  @override
  String get keypoint_clearConfirm => '이 항목의 객체를 모두 지울까요?';

  @override
  String get keypoint_noNames => '먼저 프로젝트 설정에서 키포인트 이름을 추가하세요.';

  @override
  String get shortcut_deletePoint => '선택한 점 지우기';

  @override
  String get shortcut_toggleHidden => '선택한 점의 가려짐 표시 바꾸기';

  @override
  String get shortcut_newObject => '새 객체 시작';

  @override
  String get shortcut_deletePolygon => '선택한 다각형 지우기';

  @override
  String get ai_defaultModel => 'AI 자동 라벨링 기본 모델';

  @override
  String get ai_keySaved => '이 브라우저에 API 키가 저장되어 있습니다';

  @override
  String get ai_keyNone => '저장된 API 키가 없습니다. 검수 화면에서 AI 자동 라벨링을 시작할 때 입력하세요.';

  @override
  String get agent_skillTitle => 'Claude Code 스킬 (선택)';

  @override
  String get agent_skillDesc =>
      '라벨링 작업 지침을 Claude Code 스킬(~/.claude/skills/zae-labeler)로 설치해, Claude가 매번 같은 순서와 규칙으로 작업합니다. 터미널에서 실행:';

  @override
  String get agent_promptsHint =>
      'MCP 프롬프트를 지원하는 에이전트에서는 \"label_project\", \"fix_flagged\", \"project_status\", \"review_disputes\"도 고를 수 있습니다(예: Claude Code의 /mcp__zae-labeler__label_project). 전체 지침이 함께 전달됩니다.';

  @override
  String get fileType_text => '텍스트';

  @override
  String get mode_textSpan => '텍스트 구간';

  @override
  String get mode_desc_textSpan =>
      '.txt / .md 문서에서 단어를 골라 클래스를 붙입니다(개체명, 키워드, 개인정보 등).';

  @override
  String get textSpan_notText =>
      '텍스트 파일이 아닙니다. 텍스트 구간 라벨링은 .txt, .md 파일에서 할 수 있습니다.';

  @override
  String get textSpan_hint =>
      '본문에서 단어를 끌어 고른 뒤 클래스를 누르세요(숫자 1–9 / Enter). 표시된 구간을 누르면 골라지고, 다른 클래스를 누르면 바뀌며, Delete로 지웁니다.';

  @override
  String get textSpan_delete => '구간 지우기';

  @override
  String get textSpan_clear => '구간 모두 지우기';

  @override
  String get textSpan_clearConfirm => '이 항목의 구간을 모두 지울까요?';

  @override
  String textSpan_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '구간 $count개',
      zero: '아직 구간 없음',
    );
    return '$_temp0';
  }

  @override
  String get shortcut_tagSpan => '고른 단어에 클래스 붙이기';

  @override
  String get common_more => '더보기';

  @override
  String get segmentation_advanced => '고급 설정';

  @override
  String get segmentation_settings => '도구 설정';

  @override
  String get segmentation_inputHintDesktop =>
      '휠: 확대/축소, Shift+휠: 브러시 크기, 휠 드래그: 이동, 오른쪽 클릭/휠 클릭: 빠른 메뉴';

  @override
  String get segmentation_inputHintTouch => '길게 누르기: 빠른 메뉴, 두 손가락: 확대/이동';

  @override
  String get key_wheel => '휠';

  @override
  String get key_rightClick => '오른쪽 클릭';

  @override
  String get key_middleClick => '휠 클릭';

  @override
  String get shortcut_brushWheel => '브러시 크기 (채우기: 허용 범위)';

  @override
  String get shortcut_quickMenu => '빠른 도구 메뉴 (터치: 길게 누르기)';

  @override
  String get itemBrowser_title => '항목';

  @override
  String get itemBrowser_open => '항목 찾기';

  @override
  String get itemBrowser_search => '파일 이름, 번호, 메모';

  @override
  String get itemBrowser_all => '전체';

  @override
  String get itemBrowser_empty => '조건에 맞는 항목이 없습니다.';

  @override
  String get itemBrowser_list => '목록';

  @override
  String get itemBrowser_grid => '썸네일';

  @override
  String itemBrowser_count(int shown, int total) {
    return '$total개 중 $shown개';
  }

  @override
  String get shortcut_itemBrowser => '항목 찾기 (검색, 필터)';

  @override
  String get activity_title => '작업 이력';

  @override
  String get activity_open => '작업 이력 보기';

  @override
  String get activity_progress => '진행 추이';

  @override
  String get activity_noProgress => '아직 기록된 진행 상황이 없습니다. 라벨링을 하면 날마다 기록됩니다.';

  @override
  String get activity_today => '오늘';

  @override
  String get activity_yesterday => '어제';

  @override
  String activity_todayDelta(int n) {
    return '오늘 +$n';
  }

  @override
  String get activity_people => '작업자';

  @override
  String get activity_everyone => '모두';

  @override
  String get activity_me => '나 (이 기기)';

  @override
  String get activity_agent => 'PC 에이전트';

  @override
  String get activity_unknownUser => '알 수 없는 사용자';

  @override
  String get activity_empty => '아직 작업 이력이 없습니다.';

  @override
  String get activity_loadMore => '이전 기록 더 보기';

  @override
  String activity_labeled(String name) {
    return '$name 라벨링';
  }

  @override
  String activity_cleared(String name) {
    return '$name 라벨 지움';
  }

  @override
  String activity_reviewApproved(String name) {
    return '$name 확인';
  }

  @override
  String activity_reviewNeedsFix(String name) {
    return '$name 수정 필요';
  }

  @override
  String activity_reviewAiSuggested(String name) {
    return '$name AI 제안 표시';
  }

  @override
  String activity_reviewCleared(String name) {
    return '$name 검수 표시 지움';
  }

  @override
  String activity_items(int count) {
    return '항목 $count개';
  }

  @override
  String activity_predictionsImported(int count) {
    return '예측 결과 $count개 가져옴';
  }

  @override
  String activity_agentLabeled(int count) {
    return '에이전트가 라벨 $count건 저장';
  }

  @override
  String get activity_justNow => '방금';

  @override
  String activity_minutesAgo(int n) {
    return '$n분 전';
  }

  @override
  String activity_hoursAgo(int n) {
    return '$n시간 전';
  }

  @override
  String activity_daysAgo(int n) {
    return '$n일 전';
  }

  @override
  String activity_last(String when) {
    return '최근 작업 $when';
  }

  @override
  String activity_lastBy(String when, String who) {
    return '최근 작업 $when, $who';
  }

  @override
  String get activity_recent => '최근 작업';

  @override
  String get canvas_inputHintDesktop =>
      '오른쪽 클릭/휠 클릭: 빠른 메뉴, 휠: 확대/축소, 휠 드래그: 이동';

  @override
  String get canvas_inputHintTouch => '길게 누르기: 빠른 메뉴, 두 손가락: 확대/이동';

  @override
  String get canvas_removeLastPoint => '마지막 점 지우기';

  @override
  String get canvas_objects => '목록';

  @override
  String get classify_swipeHint => '좌우로 밀어 항목 이동, 두 손가락으로 확대';

  @override
  String get classify_wheelHint => '휠: 확대/축소, ←/→: 이전 / 다음';

  @override
  String textSpan_tagAs(String name) {
    return '$name(으)로 표시';
  }

  @override
  String get textSpan_inputHintTouch =>
      '단어를 고른 뒤 클래스를 누르세요(선택 메뉴에도 있습니다). 표시된 구간을 누르면 골라집니다.';

  @override
  String get review_keyboardHint => '↑↓ / J K: 이동, Enter: 열기, A: 확인, F: 수정 필요';

  @override
  String get review_swipeHint => '오른쪽으로 밀면 확인, 왼쪽으로 밀면 수정 필요';

  @override
  String get configPage_changeMode => '다른 모드로 바꾸기';

  @override
  String get configPage_hideModes => '다른 모드 접기';

  @override
  String get configPage_submitShortcut => 'Ctrl/⌘+Enter';

  @override
  String get agent_heroOff => '연결이 꺼져 있습니다';

  @override
  String get agent_heroOffDesc => '켜면 이 탭이 이 컴퓨터의 에이전트 앱과 연결됩니다.';

  @override
  String get agent_heroWaiting => '에이전트 앱을 기다리는 중';

  @override
  String get agent_heroWaitingDesc =>
      '에이전트 앱이 켜져 있으면 자동으로 연결돼요. 이미 켜져 있었다면 완전히 종료했다가 다시 여세요.';

  @override
  String get agent_heroConnectedDesc =>
      '이제 에이전트에게 라벨링을 부탁하세요. 결과는 검수 화면에 AI 제안으로 표시됩니다.';

  @override
  String get agent_turnOn => '연결 켜기';

  @override
  String get agent_turnOff => '연결 끄기';

  @override
  String get agent_pickApp => '1. 쓰는 에이전트 앱 고르기';

  @override
  String get agent_pickAppHint => 'Node.js가 없거나 앱 하나만 추가하고 싶을 때 쓰세요.';

  @override
  String get agent_stepsDesktop => '확장을 받아 파일을 열고, Claude 앱에서 설치를 누르세요.';

  @override
  String get agent_stepsTerminal => '터미널에 붙여넣고 실행하세요.';

  @override
  String get agent_withSkill => '라벨링 작업 지침(스킬)도 함께 설치';

  @override
  String get agent_afterAdd => '추가한 뒤 필요하면 앱을 다시 시작하세요. 위 상태가 \"연결됨\"으로 바뀝니다.';

  @override
  String get agent_noNodeNeeded => '다른 설치는 필요 없습니다.';

  @override
  String get projectList_searchHint => '이름, 파일, 클래스, 작업자, 메모';

  @override
  String projectList_matchClass(String names) {
    return '클래스: $names';
  }

  @override
  String projectList_matchFile(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '파일 $count개: $name 등',
      one: '파일: $name',
    );
    return '$_temp0';
  }

  @override
  String projectList_matchActor(String names) {
    return '작업자: $names';
  }

  @override
  String get classSuggest_addDataFirst =>
      '데이터를 먼저 넣으면 폴더, 파일 이름에서 클래스를 찾아 드려요.';

  @override
  String get classSuggest_fromFolders => '폴더 이름에서 찾은 클래스';

  @override
  String get classSuggest_fromFileNames => '파일 이름에서 찾은 클래스';

  @override
  String get classSuggest_useAll => '모두 쓰기';

  @override
  String get collab_title => '공동 작업';

  @override
  String get collab_roleOwner => '소유자';

  @override
  String get collab_roleEditor => '편집';

  @override
  String get collab_roleViewer => '보기';

  @override
  String collab_failed(String error) {
    return '공동 작업 처리 실패: $error';
  }

  @override
  String get collab_started => '공동 작업을 시작했어요. 초대 링크를 만들어 보내 보세요.';

  @override
  String get collab_linkCopied => '초대 링크를 복사했어요';

  @override
  String get collab_linksRevoked => '초대 링크를 모두 끊었어요';

  @override
  String get collab_end => '공동 작업 끝내기';

  @override
  String get collab_endConfirm =>
      '모든 멤버가 이 프로젝트에 더는 접근할 수 없게 됩니다. 내 기기의 프로젝트와 라벨은 개인 프로젝트로 남아요.';

  @override
  String get collab_leave => '프로젝트에서 나가기';

  @override
  String collab_leaveConfirm(String name) {
    return '\"$name\"에서 나가면 이 기기에서도 프로젝트가 지워집니다. 다시 들어오려면 초대가 필요해요.';
  }

  @override
  String get collab_remove => '내보내기';

  @override
  String collab_removeConfirm(String name) {
    return '$name님을 이 프로젝트에서 내보낼까요?';
  }

  @override
  String get collab_needSignIn =>
      '공동 작업은 로그인해야 쓸 수 있어요. 별도 서버 없이, 로그인에 쓰는 클라우드에 라벨이 함께 저장돼요.';

  @override
  String get collab_signIn => '로그인';

  @override
  String get collab_introTogether =>
      '같은 프로젝트를 여러 사람이 나눠서 라벨링해요. 초대 링크로 편집 또는 보기 권한을 줄 수 있어요.';

  @override
  String get collab_introMerge =>
      '라벨은 저절로 합쳐져요. 두 사람이 같은 항목을 서로 다르게 고치면 충돌로 표시되고, 어느 라벨을 남길지 고를 수 있어요.';

  @override
  String get collab_introData =>
      '소유자가 데이터 파일을 자기 Google Drive에 두고 멤버와 공유해요(웹). URL 데이터는 그대로 보여요.';

  @override
  String get collab_start => '공동 작업 시작';

  @override
  String collab_members(int count) {
    return '멤버 $count명';
  }

  @override
  String collab_me(String name) {
    return '$name (나)';
  }

  @override
  String collab_labelCount(int count) {
    return '라벨 $count개';
  }

  @override
  String get collab_invite => '초대';

  @override
  String get collab_inviteHint =>
      '링크를 받은 사람이 로그인하고 열면 고른 권한으로 참여해요. 링크는 7일 동안 쓸 수 있어요.';

  @override
  String get collab_createLink => '초대 링크 만들기';

  @override
  String get collab_copy => '복사';

  @override
  String get collab_linkValid =>
      '7일 동안 유효, 받은 사람은 누구나 참여할 수 있으니 필요한 사람에게만 보내세요.';

  @override
  String get collab_revokeLinks => '초대 링크 모두 끊기';

  @override
  String get collab_viewerNote =>
      '보기 권한이에요. 라벨을 볼 수는 있지만 이 기기에서 고친 라벨은 공유되지 않아요.';

  @override
  String get collab_joinTitle => '공동 작업 참여';

  @override
  String get collab_joinNeedSignIn =>
      '초대를 받으려면 먼저 로그인해야 해요. 로그인하면 이어서 참여할 수 있어요.';

  @override
  String get collab_joinField => '초대 링크 또는 코드';

  @override
  String get collab_inviteInvalid => '초대 링크가 올바르지 않거나 이미 끊긴 링크예요.';

  @override
  String get collab_inviteExpired => '초대 링크가 만료됐어요. 새 링크를 받아 주세요.';

  @override
  String get collab_alreadyMember => '이미 참여한 프로젝트예요.';

  @override
  String collab_joinBody(String inviter, String role) {
    return '$inviter님이 $role 권한으로 초대했어요. 참여하면 프로젝트와 라벨을 받아 와요.';
  }

  @override
  String get collab_join => '참여하기';

  @override
  String collab_joined(String name) {
    return '\"$name\" 프로젝트에 참여했어요';
  }

  @override
  String get collab_menu => '공동 작업';

  @override
  String get collab_joinMenu => '초대로 참여';

  @override
  String collab_badge(int count) {
    return '$count명';
  }

  @override
  String get collab_viewOnly => '보기 전용';

  @override
  String get collab_deleteShared =>
      '모든 멤버에게서 프로젝트가 지워집니다. 공동 작업을 끝내고 내 기기에만 남기려면 \'공동 작업 끝내기\'를 쓰세요.';

  @override
  String get data_relink => '같은 파일 다시 연결';

  @override
  String get data_relinkHint => '다른 기기나 공동 작업 멤버가 넣은 파일을 이 기기의 같은 이름 파일과 연결해요.';

  @override
  String data_relinked(int count) {
    return '파일 $count개를 다시 연결했어요';
  }

  @override
  String projectList_matchNote(int count, String note, String item) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '메모 $count개: \"$note\" ($item) 등',
      one: '메모: \"$note\" ($item)',
    );
    return '$_temp0';
  }

  @override
  String itemBrowser_matchNote(String note) {
    return '메모: $note';
  }

  @override
  String get collab_signInRequired => '로그인 필요';

  @override
  String get collabSetup_title => '공동 작업 시작 준비';

  @override
  String get collabSetup_intro => '받은 프로젝트를 이 기기에서 작업할 수 있게 준비해요.';

  @override
  String get collabSetup_ownerIntro =>
      '멤버가 작업할 수 있게 데이터를 올리고, 이 기기에서 쓸 수 있는 데이터를 확인해요.';

  @override
  String get collabSetup_stepProject => '프로젝트 받음';

  @override
  String collabSetup_stepLabels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '라벨 $count개 받음',
      zero: '아직 라벨 없음',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_stepData => '데이터 연결';

  @override
  String collabSetup_dataReady(int ready, int total) {
    return '$total개 중 $ready개 준비됨';
  }

  @override
  String get collabSetup_scanning => '데이터 확인 중…';

  @override
  String collabSetup_srcLocal(int count) {
    return '이 기기 $count';
  }

  @override
  String collabSetup_srcUrl(int count) {
    return '인터넷 주소 $count';
  }

  @override
  String collabSetup_srcCloud(int count) {
    return '받을 수 있음 $count';
  }

  @override
  String collabSetup_srcFolder(int count) {
    return '폴더 연결 필요 $count';
  }

  @override
  String collabSetup_srcMissing(int count) {
    return '아직 공유 안 됨 $count';
  }

  @override
  String get collabSetup_downloadAll => '모두 받기';

  @override
  String get collabSetup_upload => '데이터 올리기';

  @override
  String collabSetup_uploadHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이 기기에 있는 $count개를 아직 올리지 않았어요.',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_linkFiles => '같은 파일 연결';

  @override
  String get collabSetup_linkFolder => '폴더 연결';

  @override
  String get collabSetup_missingHint =>
      '소유자가 올리면 받을 수 있어요. 같은 파일을 가지고 있다면 직접 연결하세요.';

  @override
  String collabSetup_progress(int done, int total) {
    return '$done / $total';
  }

  @override
  String collabSetup_uploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개를 올렸어요',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_uploadSkipped(int tooLarge, int overQuota, int failed) {
    return '건너뜀: 너무 큼 $tooLarge, Drive 공간 부족 $overQuota, 읽기 실패 $failed';
  }

  @override
  String collabSetup_downloaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개를 받았어요',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_linked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개를 연결했어요',
      zero: '이름이 같은 파일이 없어요',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_storageFailed => 'Google Drive에 연결하지 못했어요.';

  @override
  String get collabSetup_stepImport => '이전 작업 가져오기 (선택)';

  @override
  String get collabSetup_importHint =>
      '같은 데이터로 혼자 하던 프로젝트가 있다면, 파일 이름이 같은 항목의 라벨을 가져와요. 더 새로운 라벨만 덮어써요.';

  @override
  String get collabSetup_importFrom => '가져올 프로젝트';

  @override
  String get collabSetup_import => '가져오기';

  @override
  String collabSetup_imported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '라벨 $count개를 가져왔어요',
      zero: '가져올 라벨이 없어요',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_noCandidates => '같은 종류의 개인 프로젝트가 없어요';

  @override
  String get collabSetup_viewerImport => '보기 권한은 라벨을 가져올 수 없어요.';

  @override
  String get collabSetup_done => '완료';

  @override
  String get collabSetup_later => '나중에';

  @override
  String get collabSetup_resume => '시작 준비 이어서 하기';

  @override
  String get collabSetup_open => '데이터 연결 상태';

  @override
  String get itemBrowser_conflict => '검수 대기';

  @override
  String projectList_conflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '검수 대기 $count',
    );
    return '$_temp0';
  }

  @override
  String get collab_introDataSoon =>
      '웹에서는 소유자 Google Drive로 데이터 파일을 주고받아요. 다른 곳에서는 URL 데이터는 그대로 보이고, 폴더, 파일 데이터는 멤버가 각자 같은 파일을 연결하면 돼요.';

  @override
  String get featureRequest_button => '이 기능 요청하기';

  @override
  String get featureRequest_privacy => '요청하면 이름과 이메일이 운영자에게 전달돼요.';

  @override
  String get featureRequest_sent => '요청을 보냈어요. 고마워요!';

  @override
  String get featureRequest_already => '요청했어요';

  @override
  String get featureRequest_title => '기능 요청';

  @override
  String get featureRequest_none => '아직 요청이 없어요.';

  @override
  String get featureRequest_howTo =>
      '파일 공유를 켜려면: Blaze 요금제 전환 → 규칙 배포 → app_config/features의 collab_data를 true로.';

  @override
  String get featureRequest_collabData => '데이터 파일 공유';

  @override
  String get featureRequest_copyEmail => '이메일 복사';

  @override
  String get featureRequest_dismiss => '처리 완료';

  @override
  String get data_addBucket => '클라우드 저장소';

  @override
  String get data_addBucketHint =>
      'Amazon S3, Google Cloud Storage, NAS(S3 호환) 폴더를 연결해요';

  @override
  String get data_checkUrls => 'URL 데이터 점검';

  @override
  String get bucket_title => '클라우드 저장소 연결';

  @override
  String get bucket_checkTitle => 'URL 데이터 점검';

  @override
  String get bucket_kindS3 => 'Amazon S3';

  @override
  String get bucket_kindGcs => 'Google Cloud';

  @override
  String get bucket_kindNas => 'NAS, 기타';

  @override
  String get bucket_inputLabel => '버킷 주소 또는 파일 주소 목록';

  @override
  String get bucket_inputHint =>
      '콘솔 주소를 그대로 붙여 넣어도 돼요. 비공개 버킷은 서명된 주소 목록을 붙여 넣으세요.';

  @override
  String get bucket_nasHint =>
      '브라우저는 SMB, NFS 공유 폴더를 직접 열 수 없어요. NAS 폴더가 이 컴퓨터에 연결돼 있다면 폴더로 연결하세요. 아니면 NAS의 S3 호환 기능을 켜고 그 주소를 넣으세요.';

  @override
  String get bucket_paste => '붙여넣고 점검';

  @override
  String get bucket_check => '점검';

  @override
  String get bucket_recheck => '다시 점검';

  @override
  String bucket_import(int count) {
    return '$count개 가져오기';
  }

  @override
  String bucket_progress(int done, int total) {
    return '$total단계 중 $done단계 통과';
  }

  @override
  String get bucket_step_address => '주소 확인';

  @override
  String get bucket_step_list => '파일 목록 읽기';

  @override
  String get bucket_step_files => '파일 형식';

  @override
  String get bucket_step_download => '브라우저에서 내려받기';

  @override
  String get bucket_step_expiry => '주소 만료';

  @override
  String get bucket_waiting => '앞 단계가 끝나면 확인해요';

  @override
  String get bucket_running => '확인하는 중…';

  @override
  String bucket_ok_urls(int count) {
    return '파일 주소 $count개';
  }

  @override
  String bucket_ok_list(int count) {
    return '파일 $count개를 찾았어요';
  }

  @override
  String bucket_ok_files(int count) {
    return '가져올 수 있는 파일 $count개';
  }

  @override
  String get bucket_ok_download => '이 브라우저에서 파일을 읽을 수 있어요';

  @override
  String bucket_ok_expiry(String date) {
    return '$date까지 쓸 수 있어요';
  }

  @override
  String get bucket_skip_list => '파일 주소를 직접 넣어 건너뛰었어요';

  @override
  String get bucket_skip_expiry => '만료 없음(공개 주소)';

  @override
  String get bucket_p_badAddress =>
      '주소를 알아볼 수 없어요. s3://버킷/폴더, gs://버킷/폴더, 콘솔 주소 또는 파일 주소를 넣어 주세요.';

  @override
  String get bucket_p_blocked =>
      '서버는 응답했지만 브라우저가 읽지 못했어요. 이 앱 주소에 대한 CORS 허용이 없거나 버킷 이름이 틀렸어요.';

  @override
  String get bucket_p_unreachable =>
      '서버에 닿지 않아요. 주소와 인터넷 연결을 확인하세요. NAS라면 HTTPS로 접속할 수 있어야 해요.';

  @override
  String get bucket_p_denied => '권한이 없어요(비공개 버킷). 공개로 열거나 서명된 주소를 만들어 주세요.';

  @override
  String get bucket_p_notFound => '버킷이나 파일을 찾지 못했어요. 이름을 확인하세요.';

  @override
  String get bucket_p_wrongRegion => '버킷이 다른 리전에 있어요. 리전을 골라 주세요.';

  @override
  String bucket_p_httpError(int status) {
    return '서버 오류(HTTP $status)';
  }

  @override
  String get bucket_p_badResponse => '목록 응답을 읽지 못했어요. S3 호환 저장소인지 확인하세요.';

  @override
  String bucket_p_noFiles(int count) {
    return '$count개 중 지원하는 형식(이미지, CSV, JSON, 텍스트)의 파일이 없어요.';
  }

  @override
  String bucket_p_unsupported(int count, int skipped) {
    return '가져올 파일 $count개, 지원하지 않는 형식 $skipped개는 건너뛰어요';
  }

  @override
  String bucket_p_truncated(int count) {
    return '파일이 너무 많아 앞의 $count개만 가져와요. 폴더를 좁혀 보세요.';
  }

  @override
  String get bucket_p_expired => '주소가 만료됐어요. 서명된 주소를 새로 만들어 주세요.';

  @override
  String bucket_p_expiresSoon(String date) {
    return '$date에 만료돼요. 오래 쓰려면 폴더를 공개로 열거나 기간을 늘려 다시 만드세요.';
  }

  @override
  String get bucket_fix_publicWarn => '이 버킷(폴더)의 파일을 주소를 아는 누구나 볼 수 있게 돼요.';

  @override
  String get bucket_fix_signedHint =>
      '실행 결과를 모두 복사한 뒤 \'붙여넣고 점검\'을 누르세요. 최대 7일 동안 쓸 수 있어요.';

  @override
  String get bucket_fix_gcsSignedHint =>
      'GCS는 서비스 계정이 필요해요. 명령의 SERVICE_ACCOUNT_EMAIL을 바꿔 실행하세요.';

  @override
  String get bucket_fix_corsHint => '버킷의 기존 CORS 설정을 덮어써요.';

  @override
  String get bucket_fix_region => '리전';

  @override
  String get bucket_fix_folder => '연결된 폴더로 가져오기';

  @override
  String get bucket_fix_console => '콘솔 권한 화면 열기';

  @override
  String get bucket_fix_showCommand => '명령 보기';

  @override
  String get bucket_copied =>
      '복사했어요. 열린 터미널(CloudShell)에 붙여 넣고 Enter를 누른 뒤 \'다시 점검\'을 누르세요.';

  @override
  String get bucket_copiedNas =>
      '복사했어요. NAS에 접속되는 터미널(aws CLI)에서 실행한 뒤 \'다시 점검\'을 누르세요.';

  @override
  String get bucket_emptyClipboard => '클립보드가 비어 있어요.';

  @override
  String get bucket_fixName_cors => 'CORS 허용';

  @override
  String get bucket_fixName_public => '공개 읽기';

  @override
  String get bucket_fixName_signed => '서명 주소';

  @override
  String bucket_fix_copyShell(String name) {
    return '$name 명령 복사 + 터미널 열기';
  }

  @override
  String bucket_fix_copy(String name) {
    return '$name 명령 복사';
  }

  @override
  String get bucket_importNone => '가져오기';

  @override
  String get bucket_regionAuto => '리전: 자동';

  @override
  String get bucket_guideToggle => '주소는 어디서 찾나요?';

  @override
  String get bucket_guideConsoleS3 => 'S3 콘솔 열기';

  @override
  String get bucket_guideConsoleGcs => 'Cloud Storage 콘솔 열기';

  @override
  String get bucket_guideS3_1 => 'AWS 콘솔에서 S3 → 범용 버킷 목록을 엽니다.';

  @override
  String get bucket_guideS3_2 => '가져올 버킷 이름을 누르고, 필요하면 폴더까지 들어갑니다.';

  @override
  String get bucket_guideS3_3 =>
      '폴더를 선택하고 \'S3 URI 복사\'를 누르거나, 브라우저 주소창의 주소를 그대로 복사해 여기에 붙여 넣습니다.';

  @override
  String get bucket_guideS3_4 =>
      '리전은 버킷 목록의 \'AWS 리전\' 열에 있어요. 콘솔 주소를 붙여 넣으면 자동으로 채워져요.';

  @override
  String get bucket_guideGcs_1 =>
      'Google Cloud 콘솔에서 Cloud Storage → 버킷을 엽니다. 위쪽에서 프로젝트가 맞는지 확인하세요.';

  @override
  String get bucket_guideGcs_2 => '버킷 이름을 누르고 가져올 폴더까지 들어갑니다.';

  @override
  String get bucket_guideGcs_3 =>
      '폴더 경로 옆 복사 버튼으로 gs:// 경로를 복사하거나, 브라우저 주소창의 주소를 그대로 복사해 여기에 붙여 넣습니다.';

  @override
  String get bucket_guideNas_1 =>
      'NAS 관리 화면에서 S3 호환 서비스를 켭니다(예: MinIO, QNAP QuObjects).';

  @override
  String get bucket_guideNas_2 =>
      '그 서비스 설정에서 접속 주소(https://호스트:포트)와 버킷 이름을 확인합니다.';

  @override
  String get bucket_guideNas_3 =>
      'https://호스트:포트/버킷/폴더 형태로 넣습니다. 이 브라우저에서 HTTPS로 열려야 해요.';

  @override
  String get bucket_regionTip => 'S3 버킷 목록의 \'AWS 리전\' 열에 있어요. 모르면 자동으로 두세요.';

  @override
  String get data_addDrive => 'Google Drive';

  @override
  String get data_addDriveHint => 'Google Drive에서 고른 파일을 가져와요';

  @override
  String get drive_title => 'Google Drive에서 가져오기';

  @override
  String get drive_intro =>
      '이 앱은 고른 파일만 읽을 수 있어요(drive.file 권한). 폴더째 가져오려면 폴더를 열고 파일을 함께 선택하세요(Shift 또는 Ctrl+A).';

  @override
  String get drive_pick => 'Google Drive에서 파일 고르기';

  @override
  String get drive_pickAgain => '다시 고르기';

  @override
  String drive_import(int count) {
    return '$count개 가져오기';
  }

  @override
  String get drive_step_config => '설정 확인';

  @override
  String get drive_step_load => 'Google 구성 요소 불러오기';

  @override
  String get drive_step_auth => 'Google 권한';

  @override
  String get drive_step_pick => '파일 고르기';

  @override
  String get drive_step_download => '내려받기';

  @override
  String get drive_ok_config => '준비됐어요';

  @override
  String get drive_ok_load => '불러왔어요';

  @override
  String get drive_ok_auth => '고른 파일을 읽을 권한을 받았어요';

  @override
  String drive_ok_pick(int count) {
    return '$count개를 골랐어요';
  }

  @override
  String drive_ok_download(int count) {
    return '$count개를 내려받았어요';
  }

  @override
  String drive_downloading(int done, int total) {
    return '$done/$total개 내려받는 중';
  }

  @override
  String drive_skipped(int count) {
    return '$count개는 형식이 맞지 않거나 너무 커서 건너뜀';
  }

  @override
  String drive_failedSome(int count) {
    return '$count개는 내려받지 못했어요';
  }

  @override
  String get drive_p_notConfigured =>
      '운영자 설정이 필요해요: Google OAuth 클라이언트 ID가 아직 없어요.';

  @override
  String get drive_p_unsupported => 'Google Drive 가져오기는 웹 브라우저에서만 쓸 수 있어요.';

  @override
  String get drive_p_scriptFailed =>
      'Google 구성 요소를 불러오지 못했어요. 인터넷 연결과 광고 차단기를 확인하세요.';

  @override
  String get drive_p_popupBlocked =>
      '로그인 팝업이 막혔어요. 주소창 오른쪽의 팝업 차단 아이콘에서 허용한 뒤 다시 고르세요.';

  @override
  String get drive_p_popupClosed => '로그인 창이 닫혔어요. \'다시 고르기\'를 누르세요.';

  @override
  String get drive_p_consentDenied =>
      '파일 읽기 권한을 받지 못했어요. 권한 화면에서 Google Drive 항목을 체크해 주세요.';

  @override
  String get drive_p_cancelled => '파일을 고르지 않았어요.';

  @override
  String get drive_p_apiDisabled =>
      '이 앱의 Google Drive API가 꺼져 있어요. 운영자에게 알려 주세요.';

  @override
  String get drive_p_noPermission => '권한이 없거나 만료됐어요. 권한을 다시 받아 주세요.';

  @override
  String get drive_p_notFound => '파일을 찾지 못했어요.';

  @override
  String get drive_p_network => '내려받는 중 네트워크 오류가 났어요.';

  @override
  String drive_p_noUsable(int count) {
    return '고른 $count개 중 가져올 수 있는 파일(이미지, CSV, JSON, 텍스트, 100MB 이하)이 없어요.';
  }

  @override
  String get drive_fix_retry => '다시 불러오기';

  @override
  String get drive_fix_consent => '권한 다시 받기';

  @override
  String get drive_fix_enableApi => 'Drive API 켜기(운영자)';

  @override
  String get drive_fix_enablePicker => 'Picker API 켜기(운영자)';

  @override
  String get drive_adminHint =>
      '운영자: Google Cloud 콘솔에서 Google Drive API와 Google Picker API를 켜고, 브라우저 API 키가 두 API를 허용하는지 확인하세요.';

  @override
  String get admin_title => '운영자 화면';

  @override
  String get admin_menu => '운영자 화면';

  @override
  String get admin_refresh => '새로 고침';

  @override
  String get admin_summary => '요약';

  @override
  String get admin_requests => '기능 요청';

  @override
  String get admin_shared => '공유 프로젝트';

  @override
  String admin_sharedActive(int count) {
    return '최근 7일 활동 $count';
  }

  @override
  String get admin_invites => '유효한 초대';

  @override
  String get admin_users => '가입자';

  @override
  String get admin_usersHint => '콘솔, 일일 알림에서 확인';

  @override
  String get admin_statsDenied =>
      '개수를 보려면 최신 Firestore 규칙이 필요해요. 배포: firebase deploy --only firestore:rules';

  @override
  String admin_statsFailed(String error) {
    return '개수를 불러오지 못했어요: $error';
  }

  @override
  String get admin_switches => '기능 스위치';

  @override
  String get admin_switchesHint => 'Firestore의 app_config/features에서 바꿔요.';

  @override
  String get admin_switchCollab => '공동 작업 데이터 공유(collab_data)';

  @override
  String get admin_on => '켜짐';

  @override
  String get admin_off => '꺼짐';

  @override
  String get admin_edit => '바꾸러 가기';

  @override
  String admin_admins(int count) {
    return '운영자 $count명';
  }

  @override
  String get admin_links => '바로 가기';

  @override
  String get admin_linkUsers => '가입자 목록(Firebase Authentication)';

  @override
  String get admin_linkFirestore => '데이터(Firestore)';

  @override
  String get admin_linkApis => '사용 중인 API(Google Cloud)';

  @override
  String get admin_linkOauth => 'OAuth 클라이언트, API 키';

  @override
  String get admin_linkUsage => '사용량, 요금';

  @override
  String get admin_linkDigest => '일일 알림 이슈(GitHub)';

  @override
  String get admin_linkActions => '워크플로 실행 기록(GitHub Actions)';

  @override
  String get drive_p_rateLimited => '지금 Google 요청이 너무 많아요. 1분쯤 뒤 다시 골라 주세요.';

  @override
  String drive_overBudget(int count, String limit) {
    return '한 번에 $limit까지만 가져와서 $count개는 건너뜀. 나머지는 한 번 더 가져오세요.';
  }

  @override
  String get drive_fix_pickAgain => '다시 고르기';

  @override
  String get taxo_kindTitle => '무엇에 라벨을 붙이나요?';

  @override
  String get taxo_classesTitle => '라벨 하나에 클래스';

  @override
  String get taxo_group_item => '데이터 전체';

  @override
  String get taxo_group_region => '이미지 안의 영역';

  @override
  String get taxo_group_span => '구간';

  @override
  String get taxo_kind_item => '항목 분류';

  @override
  String get taxo_kind_item_desc => '파일(이미지, 텍스트, 시계열)마다 클래스를 붙여요.';

  @override
  String get taxo_kind_pair => '두 항목 비교';

  @override
  String get taxo_kind_pair_desc => '두 항목의 관계를 라벨링해요.';

  @override
  String get taxo_kind_mask => '영역 칠하기';

  @override
  String get taxo_kind_mask_desc => '격자 위에 픽셀을 칠해요(세그멘테이션).';

  @override
  String get taxo_kind_box => '박스';

  @override
  String get taxo_kind_box_desc => '객체에 사각형을 그려요(객체 탐지).';

  @override
  String get taxo_kind_polygon => '다각형';

  @override
  String get taxo_kind_polygon_desc => '객체 윤곽을 따요(인스턴스 세그멘테이션).';

  @override
  String get taxo_kind_point => '키포인트';

  @override
  String get taxo_kind_point_desc => '관절처럼 이름 붙은 점을 찍어요.';

  @override
  String get taxo_kind_textSpan => '텍스트 구간';

  @override
  String get taxo_kind_textSpan_desc => '문서에서 단어를 골라요(개체명, 개인정보 등).';

  @override
  String get taxo_kind_timeSpan => '시계열 구간';

  @override
  String get taxo_kind_timeSpan_desc => '시계열에서 시작~끝 구간을 골라요(이벤트, 이상 구간).';

  @override
  String get taxo_classes_exclusive => '하나만';

  @override
  String get taxo_classes_multiLabel => '여러 개';

  @override
  String get taxo_classes_binary => '있다/없다';

  @override
  String get taxo_classes_exclusive_hint => '항목마다 클래스를 하나만 골라요.';

  @override
  String get taxo_classes_multiLabel_hint => '항목마다 클래스를 여러 개 고를 수 있어요.';

  @override
  String get taxo_classes_binary_hint => '클래스 하나가 있는 곳만 표시해요.';

  @override
  String get taxo_fixed_attrs => '표시마다 클래스 하나, 태그는 여러 개 붙일 수 있어요.';

  @override
  String get taxo_fixed => '라벨마다 클래스 하나.';

  @override
  String get mode_timeSeriesSpan => '시계열 구간';

  @override
  String get mode_desc_timeSeriesSpan =>
      '시계열(.csv) 그래프를 끌어 구간(이벤트, 이상, 동작)에 클래스를 붙여요.';

  @override
  String get timeSpan_notSeries =>
      '시계열 파일이 아니에요. 시계열 구간 라벨링은 .csv 파일에서 쓸 수 있어요.';

  @override
  String get timeSpan_hint =>
      '그래프를 끌어 고른 클래스로 구간을 표시하세요(1–9로 클래스 선택). 구간을 누르면 골라지고, 다른 클래스를 누르면 바뀌며, Delete로 지웁니다.';

  @override
  String get timeSpan_inputHintTouch => '그래프를 끌어 구간을 표시하세요. 구간을 누르면 골라져요.';

  @override
  String get timeSpan_delete => '구간 지우기';

  @override
  String get timeSpan_clear => '구간 모두 지우기';

  @override
  String get timeSpan_clearConfirm => '이 항목의 구간을 모두 지울까요?';

  @override
  String timeSpan_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '구간 $count개',
      zero: '구간 없음',
    );
    return '$_temp0';
  }

  @override
  String timeSpan_samples(int count) {
    return '샘플 $count개';
  }

  @override
  String get timeSpan_zoomIn => '확대';

  @override
  String get timeSpan_zoomOut => '축소';

  @override
  String get timeSpan_zoomFit => '전체 보기';

  @override
  String get timeSpan_zoomHintDesktop =>
      '휠: 확대, 축소, Shift+휠, 가로 스크롤, 휠 끌기: 이동, 트랙패드는 두 손가락 오므리기';

  @override
  String get timeSpan_zoomHintTouch => '두 손가락: 확대, 이동';

  @override
  String get timeSpan_overview => '전체 그래프 — 끌어서 보는 위치 이동';

  @override
  String get tags_title => '태그';

  @override
  String get tags_selectMark => '태그 — 표시를 고르면 붙일 수 있어요';

  @override
  String get tags_sectionTitle => '태그 (선택)';

  @override
  String get tags_sectionHint =>
      '표시마다 붙이는 추가 속성이에요(예: 가려짐, 잘림, 불확실). 표시마다 클래스는 하나, 태그는 여러 개 붙일 수 있어요.';

  @override
  String get tags_inputHint => '태그 추가 (쉼표 또는 Enter)';

  @override
  String tags_remove(String name) {
    return '$name 태그 지우기';
  }

  @override
  String get quality_title => '공동 작업 품질';

  @override
  String get quality_noConflicts => '기록된 의견 불일치가 없어요.';

  @override
  String quality_conflictAgreement(int count, String percent) {
    return '의견 불일치 $count건, 평균 일치도 $percent';
  }

  @override
  String get quality_member => '멤버';

  @override
  String get quality_labels => '라벨';

  @override
  String get quality_approval => '확인 비율';

  @override
  String get quality_approvalHint => '이 멤버의 라벨 중 검수받은 것에서 확인된 비율';

  @override
  String get quality_needsFix => '수정 필요';

  @override
  String get quality_reviews => '검수';

  @override
  String get quality_conflicts => '불일치';

  @override
  String get quality_agreementHint =>
      '이 멤버가 낀 의견 불일치 수와 후보 라벨끼리 평균적으로 얼마나 가까웠는지(100% = 같음)';

  @override
  String get quality_me => '나';

  @override
  String get quality_unknown => '(알 수 없음)';

  @override
  String get collab_roleReviewer => '검수';

  @override
  String get collab_reviewerNote =>
      '검수 권한이에요. 라벨링하고, 멤버끼리 의견이 갈린 항목을 확정할 수 있어요.';

  @override
  String get collab_disputeNote =>
      '멤버끼리 같은 항목을 다르게 라벨링하면 서버에 먼저 올라간 값을 두고 \'검수 대기\'로 묶어요. 소유자나 검수자가 검수 화면에서 확정해요.';

  @override
  String get dispute_title => '의견 불일치';

  @override
  String get dispute_someone => '다른 멤버';

  @override
  String dispute_openBody(String names) {
    return '$names와(과) 의견이 달라요, 검수 대기';
  }

  @override
  String get dispute_serverKept => '확정할 때까지 서버에 먼저 올라간 값이 유지돼요.';

  @override
  String get dispute_review => '비교하고 확정';

  @override
  String get dispute_view => '후보 보기';

  @override
  String get dispute_intro => '멤버별 라벨이에요. 하나를 골라 확정하면 결정과 메모가 모두에게 공유돼요.';

  @override
  String get dispute_pick => '이 값으로';

  @override
  String get dispute_acceptCurrent => '지금 값으로 확정';

  @override
  String get dispute_current => '이 기기의 지금 값';

  @override
  String get dispute_noteLabel => '메모(선택)';

  @override
  String get dispute_noteHint => '모든 멤버에게 보여요';

  @override
  String get dispute_customHint =>
      '직접 고친 값으로 확정하려면 라벨링 화면에서 고친 뒤 \'지금 값으로 확정\'을 누르세요.';

  @override
  String get dispute_onlyResolvers => '소유자나 검수자가 확정할 수 있어요.';

  @override
  String get dispute_resolved => '확정했어요';

  @override
  String dispute_failed(String error) {
    return '확정하지 못했어요: $error';
  }

  @override
  String dispute_resolvedBy(String name) {
    return '$name님이 확정했어요';
  }

  @override
  String dispute_chose(String name) {
    return '선택: $name의 라벨';
  }

  @override
  String get dispute_choseCustom => '선택: 직접 고친 라벨';

  @override
  String dispute_note(String note) {
    return '메모: $note';
  }

  @override
  String get dispute_dismiss => '확인';

  @override
  String dispute_marks(int count) {
    return '표시 $count개';
  }

  @override
  String get dispute_noPreview => '미리보기 없음, 라벨링 화면에서 확인';

  @override
  String get review_disputed => '검수 대기';

  @override
  String export_excludeDisputed(int count) {
    return '검수 대기 $count개 항목 빼기';
  }

  @override
  String get export_excludeDisputedHint => '의견이 갈린 항목은 확정하기 전까지 빼요.';

  @override
  String get collab_doubleCheck => '블라인드 이중 라벨링';

  @override
  String get collab_doubleCheckHint =>
      '고른 비율만큼의 항목은 두 멤버가 서로의 라벨을 보지 않고 따로 라벨링해요. 같으면 일치로 기록되고, 다르면 검수 대기로 묶여요. 진짜 일치도(κ)를 볼 수 있어요.';

  @override
  String get collab_doubleCheckOff => '끔';

  @override
  String collab_doubleCheckOn(int percent) {
    return '항목의 $percent%는 두 사람이 따로 라벨링해요. 내가 라벨링하기 전까지 다른 멤버의 라벨이 보이지 않아요.';
  }

  @override
  String dispute_checkOpenBody(String names) {
    return '이중 라벨링 결과가 $names와(과) 달라요, 검수 대기';
  }

  @override
  String quality_doubleCheck(int count, String percent, String kappa) {
    return '블라인드 이중 라벨링 $count건, 일치도 $percent, κ $kappa';
  }

  @override
  String get quality_kappaHint =>
      'κ(Cohen\'s kappa)는 우연히 맞을 확률을 뺀 일치도예요. 1이면 완전히 같고 0이면 우연 수준이에요. 하나만 고르는 분류에서 보여요.';

  @override
  String get collab_assign => '항목 배정';

  @override
  String get collab_assignHint =>
      '고른 멤버에게 항목을 나눠 맡깁니다. 이중 라벨링 표본은 다음 멤버도 함께 맡습니다. 배정은 안내용이라 편집 권한이 있으면 다른 항목도 라벨링할 수 있어요.';

  @override
  String get collab_assignOn =>
      '항목이 배정되어 있어요. 항목 목록의 \'내 담당\' 필터로 맡은 항목만 볼 수 있어요.';

  @override
  String collab_assignedCount(int count) {
    return '담당 $count개';
  }

  @override
  String get itemBrowser_mine => '내 담당';

  @override
  String get quality_assigned => '담당 진행';

  @override
  String get quality_assignedHint => '항목 배정에서 맡은 항목 중 라벨을 붙인 수 / 맡은 수';

  @override
  String get agent_setupTitle => '모든 앱에 한 번에';

  @override
  String get agent_setupDesc =>
      '이 컴퓨터의 Claude, Claude Code, Cursor, VS Code, Codex를 찾아 모두 추가합니다.';

  @override
  String get agent_setupNote =>
      '끝나면 에이전트 앱을 완전히 종료했다가 다시 여세요. 웹페이지는 보안상 컴퓨터에 설치된 앱을 볼 수 없어서, 이 명령이 대신 찾아 줍니다.';

  @override
  String get agent_manualTitle => 'Claude Code, Codex, 다른 앱 (터미널)';

  @override
  String get agent_claudeDesktopPart => 'Claude 데스크톱 앱';

  @override
  String get agent_claudeCodePart => 'Claude Code (터미널, 데스크톱 앱의 Code 탭)';

  @override
  String get agent_copilotDesc =>
      'VS Code에서는 GitHub Copilot 채팅의 에이전트 모드가 이 도구를 씁니다.';

  @override
  String get agent_troubleTitle => '연결이 안 되나요?';

  @override
  String get agent_trouble1 =>
      '에이전트 앱을 완전히 종료(트레이, 메뉴 막대 포함)했다가 다시 여세요. 도우미는 앱과 함께 켜집니다.';

  @override
  String get agent_trouble2 =>
      'Claude에서는 설정 → 확장에서 zae-labeler가 켜져 있는지 확인하고 새 대화를 여세요.';

  @override
  String get sync_permissionDenied =>
      '접근 권한이 바뀐 공동 작업이 있어 일부를 동기화하지 못했어요. 라벨은 이 기기에 그대로 있습니다.';

  @override
  String get agent_addTitle => '1. 쓰는 에이전트 앱에 추가';

  @override
  String get agent_addDesc =>
      '쓰는 앱의 버튼을 누르고 앱에서 확인을 누르세요. 연결이 안 되면 앱을 완전히 종료했다가 다시 여세요.';

  @override
  String get agent_addClaudeHint => '받은 파일을 열고 설치를 누르세요. Node.js 필요 없음';

  @override
  String get agent_addAppHint => 'Cursor가 열리면 설치를 누르세요';

  @override
  String get agent_addCopilotHint => 'GitHub Copilot용. VS Code가 열려요';

  @override
  String get agent_manualDesc => '터미널 도구를 쓰거나, 이 컴퓨터의 모든 앱에 한 번에 추가할 때 쓰세요.';

  @override
  String get agent_desktopTitle => '버튼 한 번으로 연결';

  @override
  String get agent_desktopDesc =>
      '이 PC의 Claude, Claude Code, Cursor, VS Code, Codex를 찾아 모두 추가합니다. 원래 설정은 .bak으로 남겨요.';

  @override
  String get agent_desktopButton => '에이전트 앱 찾아서 연결';

  @override
  String get agent_desktopScanning => '앱을 찾는 중…';

  @override
  String get agent_desktopNoNode =>
      'Node.js가 없어 아래 Claude 확장만 쓸 수 있어요. 다른 앱도 연결하려면 Node.js 18 이상을 설치하고 다시 눌러 주세요.';

  @override
  String get agent_desktopNone => '이 PC에서 에이전트 앱을 찾지 못했어요. 앱을 설치한 뒤 다시 눌러 주세요.';

  @override
  String get agent_desktopRestart => '위 앱을 완전히 종료했다가 다시 열면 연결됩니다.';

  @override
  String get agent_resultAdded => '추가함';

  @override
  String get agent_resultUpdated => '갱신함(이미 추가돼 있었음)';

  @override
  String get agent_resultFailed => '설정 파일을 고치지 못했어요';

  @override
  String get agent_addEachTitle => '또는 앱 하나씩 추가';

  @override
  String get agent_otherTitle => '이 PC의 다른 앱에도 연결';

  @override
  String get agent_otherDesc =>
      '이 PC의 Claude Code, Cursor, VS Code, Codex를 찾아 모두 추가합니다. 원래 설정은 .bak으로 남겨요.';

  @override
  String get agent_otherButton => '다른 앱 찾아서 연결';

  @override
  String get agent_setupFailed =>
      '도우미에 연결하지 못했어요. 에이전트 앱의 zae-labeler를 다시 추가(최신으로)한 뒤 다시 눌러 주세요.';

  @override
  String get agent_useNowTitle => '에이전트에게 부탁하기';

  @override
  String get agent_addEachDesc => 'Claude 확장 또는 Cursor, VS Code 버튼';

  @override
  String get agent_addDescWeb =>
      '쓰는 앱의 버튼을 누르고 앱에서 확인을 누르세요. 한 앱이 연결되면 나머지 앱은 여기서 버튼 하나로 추가할 수 있어요.';

  @override
  String get agent_noAgentHint =>
      '에이전트 앱이 없나요? API 키로도 라벨링할 수 있어요: 검수 화면 → AI 자동 라벨링(✨).';

  @override
  String get agent_resultExtension => 'Claude 확장으로 연결돼 있음';

  @override
  String get agent_trouble3 =>
      '가능하면 크롬이나 엣지를 쓰세요. Cursor, VS Code, Claude Code, Codex는 Node.js 18 이상도 필요해요.';

  @override
  String agent_restartApps(String apps) {
    return '$apps를 완전히 종료했다가 다시 열면 연결됩니다.';
  }

  @override
  String get agent_pressedHint => '앱에서 확인을 누르세요. 연결되면 초록색으로 바뀌어요';

  @override
  String get agent_stepPermission => '브라우저에서 허용';

  @override
  String get agent_stepPermissionDone => '허용됨';

  @override
  String get agent_stepPermissionDenied => '막혀 있어요. 허용해야 연결돼요';

  @override
  String get agent_permissionDeniedHow =>
      '주소창 왼쪽 아이콘 → 사이트 설정 → \"로컬 네트워크 액세스\"를 허용으로 바꾼 뒤 돌아오세요.';

  @override
  String get agent_checkAgain => '다시 확인';

  @override
  String get agent_stepAdd => '에이전트 앱에 추가';

  @override
  String get agent_stepAddTodo => '쓰는 앱의 버튼을 누르세요';

  @override
  String get agent_stepAddPressed => '앱에서 확인하기를 기다리는 중';

  @override
  String get agent_stepAddDone => '추가됨';

  @override
  String get agent_stepConnect => '앱과 연결';

  @override
  String get agent_stepConnectWaiting => '에이전트 앱을 기다리는 중…';

  @override
  String get agent_stepAsk => '에이전트에게 부탁하기';

  @override
  String get agent_stepAskTodo => '아래 문장을 에이전트에게 보내 보세요';

  @override
  String get agent_stepAskDone => '에이전트가 작업을 시작했어요';

  @override
  String get agent_allDone => '연결 완료';

  @override
  String get agent_stepPermissionAsk => '브라우저가 물으면 허용을 누르세요';

  @override
  String get splash_featClassify => '항목 분류';

  @override
  String get splash_featBox => '박스 그리기';

  @override
  String get splash_featSeg => '영역 칠하기';

  @override
  String get splash_featAgent => 'AI 자동 라벨링';

  @override
  String get splash_or => '또는';

  @override
  String get splash_subline => '데이터는 서버에 올리지 않고 내 기기에만 저장됩니다.';

  @override
  String get splash_featPolygon => '다각형 윤곽';

  @override
  String get splash_featKeypoint => '키포인트 찍기';

  @override
  String get splash_featTimeseries => '텍스트, 시계열 구간';

  @override
  String get splash_featCollab => '함께 라벨링';

  @override
  String get splash_featReview => '검수, 결과 비교';

  @override
  String get splash_featExport => 'COCO, YOLO로 내보내기';

  @override
  String get common_clear => '지우기';

  @override
  String get projectList_statProjects => '프로젝트';

  @override
  String get projectList_statActive => '진행 중';

  @override
  String projectList_statDone(int percent) {
    return '라벨링 ($percent%)';
  }

  @override
  String data_acceptsTitle(String kind) {
    return '$kind에 쓸 수 있는 데이터';
  }

  @override
  String data_skippedByFormat(int count, String kind) {
    return '$kind에서 열 수 없는 형식이라 파일 $count개를 건너뛰었어요.';
  }

  @override
  String data_incompatible(int count, String kind) {
    return '지금 데이터 중 $count개는 $kind에서 열 수 없는 형식이에요.';
  }

  @override
  String get data_removeIncompatible => '맞지 않는 데이터 빼기';

  @override
  String data_removedIncompatible(int count) {
    return '데이터 $count개를 뺐어요.';
  }

  @override
  String get data_incompatibleRow => '이 라벨링에서 열 수 없는 형식';

  @override
  String labeling_incompatibleTitle(String kind) {
    return '$kind에서 열 수 없는 파일이에요';
  }

  @override
  String labeling_incompatibleBody(String type) {
    return '$type 파일은 여기서 라벨링할 수 없어요. 프로젝트 편집에서 빼거나 다음 항목으로 넘어가세요.';
  }

  @override
  String get keypoint_pointsTitle => '점 이름';

  @override
  String get segmentation_toolsTitle => '도구';

  @override
  String get status_aiDraft => 'AI 제안';

  @override
  String labeling_aiDraftTitle(String agent) {
    return '$agent의 제안';
  }

  @override
  String get labeling_aiDraftBody => '맞으면 확인을 누르고, 틀리면 고친 뒤 확인하세요.';

  @override
  String get labeling_aiDraftEdited => '고침';

  @override
  String get labeling_aiConfirmNext => '확인하고 다음';

  @override
  String get review_aiAccuracy => 'AI 제안 정확도';

  @override
  String review_aiAcceptRate(int percent, int count) {
    return '$count개 확인 중 $percent% 그대로';
  }

  @override
  String get review_aiNoneConfirmed => '아직 확인한 AI 제안 없음';

  @override
  String get review_aiAsIs => '그대로 확인';

  @override
  String get review_aiEdited => '사람이 고침';

  @override
  String get review_aiPending => '확인 대기';

  @override
  String get agent_disconnectTitle => '연결 해제';

  @override
  String get agent_disconnectDesc =>
      '이 PC의 에이전트 앱(Claude, Cursor, VS Code, Codex)에서 zae-labeler를 빼고, 여기의 연결도 끕니다. 에이전트 구독(요금제)은 해지되지 않아요.';

  @override
  String get agent_disconnectButton => '에이전트 앱에서 연결 해제';

  @override
  String get agent_disconnectConfirmTitle => '에이전트 연결을 해제할까요?';

  @override
  String get agent_disconnectConfirmBody =>
      '에이전트가 더 이상 프로젝트를 읽거나 라벨을 넣을 수 없어요. 프로젝트와 라벨은 그대로 남고, 언제든 다시 연결할 수 있어요.';

  @override
  String get agent_disconnectConfirm => '연결 해제';

  @override
  String get agent_disconnectManual =>
      '도우미가 연결돼 있지 않으면 브라우저는 앱 설정을 고칠 수 없어요. 터미널에서 아래 명령을 실행하거나, 각 앱의 MCP 설정에서 \"zae-labeler\"를 지우세요.';

  @override
  String get agent_disconnectFailed => '도우미에 닿지 못했어요. 아래 명령을 써 보세요.';

  @override
  String get agent_disconnectNone => '이 PC에 연결된 에이전트 앱이 없었어요.';

  @override
  String agent_disconnectRestart(String apps) {
    return '$apps를 완전히 종료했다가 다시 열면 연결 해제가 끝나요.';
  }

  @override
  String get agent_resultRemoved => '연결 해제됨';

  @override
  String get agent_resultNotRegistered => '연결돼 있지 않았음';

  @override
  String get agent_resultRemoveExtension =>
      'Claude 설정 → 확장 프로그램에서 zae-labeler를 제거하세요';

  @override
  String collabSetup_shareRequested(String email) {
    return 'Google 계정($email)을 남겼어요. 소유자가 앱을 열어 폴더를 공유하면 받을 수 있어요.';
  }

  @override
  String collabSetup_sharedMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '멤버 $count명에게 Drive 폴더를 공유했어요',
    );
    return '$_temp0';
  }

  @override
  String collabSetup_shareMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '멤버 $count명에게 공유',
    );
    return '$_temp0';
  }

  @override
  String get collabSetup_shareMembersHint =>
      'Google Drive를 연결한 멤버가 기다리고 있어요. 프로젝트 폴더를 보기 권한으로 공유해요.';

  @override
  String get collabSetup_ownerUploads =>
      '데이터 파일은 소유자가 자기 Google Drive에 올려 공유해요.';

  @override
  String get collabSetup_memberDriveHint =>
      '받을 때 Google 계정을 연결해요. 처음에는 Drive 창에서 파일을 모두 골라 주세요(앱은 고른 파일만 읽어요).';

  @override
  String get collabSetup_driveWebOnly =>
      '데이터 파일은 웹에서 Google Drive로 주고받아요. 여기서는 같은 파일을 직접 연결해 주세요.';

  @override
  String get collabSetup_linkShare => '링크가 있는 사람 누구나 받기';

  @override
  String get collabSetup_linkShareHint =>
      '멤버가 Google 로그인 없이 바로 받아요. 폴더 주소를 아는 사람은 누구나 파일을 볼 수 있어요.';

  @override
  String collabSetup_driveUsage(String size) {
    return '소유자 Google Drive에 $size 보관 중';
  }

  @override
  String get drive_p_quotaExceeded => 'Google Drive 저장 공간이 가득 찼어요.';

  @override
  String get driveBackup_title => 'Google Drive 보관';

  @override
  String get driveBackup_intro =>
      '이 프로젝트의 데이터 파일을 내 Google Drive ‘ZAE Labeler’ 폴더에 보관하고, 다른 기기에서 받아요.';

  @override
  String get driveBackup_connect => 'Google Drive 연결';

  @override
  String driveBackup_status(int here, int drive, int total) {
    return '이 기기 $here개, Drive $drive개, 전체 $total개';
  }

  @override
  String driveBackup_upload(int count) {
    return 'Drive에 올리기 ($count)';
  }

  @override
  String driveBackup_download(int count) {
    return '이 기기로 받기 ($count)';
  }

  @override
  String get driveBackup_synced => '모두 맞춰져 있어요.';

  @override
  String driveBackup_missing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개는 이 기기에도 Drive에도 없어요.',
    );
    return '$_temp0';
  }

  @override
  String get driveBackup_webOnly => 'Google Drive 보관은 웹에서 쓸 수 있어요.';

  @override
  String get projectTile_drive => 'Google Drive 보관';

  @override
  String get projectTile_driveHint => '내 다른 기기와 데이터 파일 주고받기';

  @override
  String get fmt_vocXml => 'Pascal VOC XML';

  @override
  String get fmt_vocXml_desc =>
      '이미지마다 Annotations/ 폴더에 XML 하나(픽셀 좌표 상자). TensorFlow, MMDetection 등 대부분의 탐지 도구가 읽습니다.';

  @override
  String get fmt_conll => 'CoNLL (BIO)';

  @override
  String get fmt_conll_desc =>
      '한 줄에 토큰 하나와 B-/I-/O 태그, 문장 사이는 빈 줄. 개체명 인식 학습용입니다.';

  @override
  String get fmt_labelStudio => 'Label Studio JSON';

  @override
  String get fmt_labelStudio_desc =>
      'Label Studio로 가져올 수 있는 작업 목록. 다른 라벨링 도구에서 이어서 작업할 때 씁니다.';

  @override
  String get fmt_huggingFace => 'Hugging Face 데이터셋';

  @override
  String get fmt_huggingFace_desc =>
      '파일과 metadata.jsonl — datasets.load_dataset(\"imagefolder\")로 바로 읽습니다. 텍스트 구간은 tokens, ner_tags.';

  @override
  String get prediction_asConfirmed => '확정 라벨로 저장';

  @override
  String predict_newClasses(int count) {
    return '프로젝트에 없는 클래스 $count개';
  }

  @override
  String get predict_addClasses => '프로젝트 클래스에 추가하기';

  @override
  String predict_skipNewClass(int count) {
    return '이 클래스를 쓰는 $count개 항목은 건너뜁니다';
  }

  @override
  String get predict_confirmedKept =>
      '\"AI 제안\" 표시 없이 일반 라벨로 저장합니다. 확인한 라벨은 바꾸지 않습니다.';

  @override
  String get export_preview => '미리보기';

  @override
  String get export_previewEmpty => '아직 라벨이 없어 빈 결과로 보여 드려요.';

  @override
  String get export_previewFailed => '미리보기를 만들지 못했어요.';

  @override
  String export_previewMoreFiles(int count) {
    return '외 $count개 파일';
  }

  @override
  String common_showAllCount(int count) {
    return '모두 보기 ($count개)';
  }

  @override
  String get common_collapse => '접기';

  @override
  String projectImport_withLabels(String name, int count) {
    return '$name을(를) 라벨 $count개와 함께 가져왔습니다.';
  }

  @override
  String get bbox_classForNew => '새 상자';

  @override
  String get bbox_classForSelected => '이 상자';

  @override
  String get bbox_nextBox => '다음 상자 (Tab)';

  @override
  String get bbox_duplicate => '복제';

  @override
  String get bbox_zoomToBox => '이 상자로 확대';

  @override
  String get bbox_reviewDone => '상자를 모두 둘러봤어요';

  @override
  String get shortcut_nudgeBox => '선택한 상자 조금씩 옮기기 (Shift: 크게)';

  @override
  String get shortcut_cycleBoxes => '상자 하나씩 확대해 보기';

  @override
  String get guide_title => '사용법';

  @override
  String get guide_open => '사용법 보기';

  @override
  String guide_banner(String kind) {
    return '$kind 라벨링이 처음이라면 사용법을 먼저 보세요(1분)';
  }

  @override
  String get guide_next => '다음';

  @override
  String get guide_prev => '이전';

  @override
  String get guide_done => '시작하기';

  @override
  String get guide_skip => '건너뛰기';

  @override
  String get guide_sampleClasses => '차,사람,신호등';

  @override
  String get guide_box1_t => '끌어서 그리기';

  @override
  String get guide_box1_b => '클래스를 고르고, 물체의 한 모서리에서 반대 모서리까지 끌어요.';

  @override
  String get guide_box2_t => '클래스 바로 고치기';

  @override
  String get guide_box2_b => '클래스를 잘못 골랐다면 그 상자 위의 꼬리표를 눌러 바꿔요.';

  @override
  String get guide_box3_t => '눌러서 고르고 고치기';

  @override
  String get guide_box3_b =>
      '상자를 누르면 손잡이가 생겨요. 끌어서 크기와 위치를 바꾸고, 칩을 누르면 클래스가 바뀌어요.';

  @override
  String get guide_box4_t => '겹친 상자 고르기';

  @override
  String get guide_box4_b =>
      '겹친 곳을 누르면 작은 상자가 먼저 골라져요. 같은 자리를 다시 누르면 겹친 상자를 차례로 골라요.';

  @override
  String get guide_box5_t => '하나씩 확인하기';

  @override
  String get guide_box5_b =>
      '\"다음 상자\" 버튼을 누르면 상자를 하나씩 확대해서 보여 줘요. AI 제안이나 남이 그린 상자를 살펴볼 때 편해요.';

  @override
  String get guide_zoom_t => '확대해서 정확하게';

  @override
  String get guide_zoom_bTouch =>
      '두 손가락으로 확대, 이동해요. 그리거나 크기를 바꾸는 동안 손가락 위에 돋보기가 떠요. 길게 누르면 빠른 메뉴가 열려요.';

  @override
  String get guide_zoom_bDesktop =>
      '휠로 확대하고, 휠을 누른 채 끌어 이동해요(트랙패드는 핀치). 오른쪽 클릭하면 빠른 메뉴가 열려요.';

  @override
  String get guide_nav_t => '다음 항목으로';

  @override
  String get guide_nav_bTouch =>
      '아래 \"다음\"으로 넘어가요. 가운데 번호를 누르면 전체 항목 목록이 열려요. 저장은 자동이에요.';

  @override
  String get guide_nav_bDesktop =>
      '← →로 넘기고, N은 라벨이 없는 다음 항목이에요. ?를 누르면 단축키를 모두 볼 수 있어요. 저장은 자동이에요.';

  @override
  String get guide_poly1_t => '점을 찍어 그리기';

  @override
  String get guide_poly1_b => '물체의 윤곽을 따라 눌러 점을 찍어요. 첫 점을 다시 누르면 도형이 닫혀요.';

  @override
  String get guide_poly2_t => '점과 도형 고치기';

  @override
  String get guide_poly2_b => '도형을 눌러 고른 뒤 점을 끌어 옮기거나, 안쪽을 끌어 통째로 옮겨요.';

  @override
  String get guide_point1_t => '이름 순서대로 점 찍기';

  @override
  String get guide_point1_b => '점 이름을 고르고 이미지를 눌러요. 다음 빈 점이 자동으로 골라져요.';

  @override
  String get guide_point2_t => '점 옮기기';

  @override
  String get guide_point2_b => '찍은 점을 끌어 옮겨요. 가려진 점은 \"가려짐\"으로 표시할 수 있어요.';

  @override
  String get guide_mask1_t => '브러시로 칠하기';

  @override
  String get guide_mask1_b => '클래스를 고르고 물체 위를 문질러 칠해요. 넘친 곳은 지우개로 지워요.';

  @override
  String get guide_mask2_t => '채우기, 엣지 따기';

  @override
  String get guide_mask2_b =>
      '채우기는 누른 곳과 비슷한 영역을 한 번에 칠하고, 엣지 따기는 경계를 따라 점을 찍으면 안쪽을 채워요.';

  @override
  String get guide_cls1_t => '클래스 고르기';

  @override
  String get guide_cls1_b => '맞는 클래스를 누르면 다음 항목으로 넘어가요(설정에서 끌 수 있어요).';

  @override
  String get guide_text1_t => '단어 끌어 고르기';

  @override
  String get guide_text1_b => '본문에서 단어를 끌어 고른 뒤 클래스를 눌러요.';

  @override
  String get guide_text2_t => '구간 고치기';

  @override
  String get guide_text2_b => '표시된 구간을 누르면 골라져요. 다른 클래스를 누르면 바뀌고, 지울 수도 있어요.';

  @override
  String get guide_series1_t => '그래프에서 구간 끌기';

  @override
  String get guide_series1_b => '클래스를 고르고 그래프를 끌어 구간을 표시해요.';

  @override
  String get guide_series2_t => '구간 고치기';

  @override
  String get guide_series2_b => '표시된 구간을 누르면 골라져요. 다른 클래스를 누르면 바뀌고, 지울 수도 있어요.';

  @override
  String get guide_title_project => '새 프로젝트 사용법';

  @override
  String get guide_title_review => '검수 화면 사용법';

  @override
  String get guide_title_collab => '공동 작업 사용법';

  @override
  String get guide_pc1_t => '이름과 라벨링 종류';

  @override
  String get guide_pc1_b => '이름을 적고 작업 종류를 골라요. 종류에 맞는 데이터만 받아요.';

  @override
  String get guide_pc2_t => '데이터 넣기';

  @override
  String get guide_pc2_bTouch =>
      '\"파일 선택\"이나 \"폴더 선택\"으로 넣어요. ZIP은 풀어서 넣고, 인터넷 주소 목록도 붙여 넣을 수 있어요. 데이터는 이 기기에만 저장돼요.';

  @override
  String get guide_pc2_bDesktop =>
      '파일, 폴더, ZIP을 창에 끌어다 놓거나 버튼으로 골라요. 인터넷 주소 목록도 붙여 넣을 수 있어요. 데이터는 이 기기에만 저장돼요.';

  @override
  String get guide_pc3_t => '클래스(이름표) 정하기';

  @override
  String get guide_pc3_b =>
      '파일 이름에서 찾은 후보를 눌러 추가하고, 끌어서 순서를 바꿔요. 앞의 9개는 1~9 키로 골라요.';

  @override
  String get guide_pc4_t => '라벨링 시작';

  @override
  String get guide_pc4_b => '프로젝트 카드의 \"라벨링\"을 누르면 시작해요. 저장은 자동이에요.';

  @override
  String get guide_rv1_t => '한눈에 보기';

  @override
  String get guide_rv1_b => '요약에서 얼마나 라벨링됐는지 봐요. 필터로 볼 항목만 추려요.';

  @override
  String get guide_rv2_t => '확인 / 수정 필요 표시';

  @override
  String get guide_rv2_bTouch =>
      '항목을 오른쪽으로 밀면 확인, 왼쪽으로 밀면 수정 필요예요. 수정 필요에는 메모를 남길 수 있어요.';

  @override
  String get guide_rv2_bDesktop =>
      '↑↓로 고르고 A는 확인, F는 수정 필요예요. Enter로 그 항목을 열어 바로 고쳐요.';

  @override
  String get guide_rv3_t => 'AI 제안';

  @override
  String get guide_rv3_b =>
      'AI가 붙였거나 다른 도구에서 가져온 라벨은 \"AI 초벌\"으로 보여요. 하나씩 열어 맞으면 확인하고, 아니면 고쳐요.';

  @override
  String get guide_rv4_t => '내보내기';

  @override
  String get guide_rv4_b =>
      '형식을 고르면 미리보기를 보고 받을 수 있어요. 여러 형식을 고르면 ZIP 하나로 묶어요.';

  @override
  String get guide_cb1_t => '초대 링크 보내기';

  @override
  String get guide_cb1_b => '권한을 골라 초대 링크를 만들어요. 링크는 7일 동안 쓸 수 있어요.';

  @override
  String get guide_cb2_t => '권한 나누기';

  @override
  String get guide_cb2_b =>
      '편집: 라벨링할 수 있어요. 검수: 엇갈린 라벨도 정해요. 보기: 읽기만 해요. 멤버 목록에서 언제든 바꿔요.';

  @override
  String get guide_cb3_t => '데이터 나누기';

  @override
  String get guide_cb3_b =>
      '소유자가 데이터를 자기 Google Drive에 올리면 멤버가 받아요. 같은 파일을 가진 멤버는 직접 연결해도 돼요.';

  @override
  String get guide_cb4_t => '엇갈린 라벨 확정';

  @override
  String get guide_cb4_b =>
      '두 사람이 같은 항목을 다르게 라벨링하면 \"검수 대기\"로 묶여요. 소유자나 검수자가 검수 화면에서 남길 쪽을 골라요.';

  @override
  String get guide_sampleProject => '도로 객체 탐지';

  @override
  String get askAi_title => 'AI에게 묻기';

  @override
  String get askAi_intro =>
      '이 프로젝트(진행, 예시가 부족한 클래스, 먼저 볼 항목, 팀 품질)나 앱 사용법을 물어보세요.';

  @override
  String get askAi_privacy =>
      '프로젝트 이름, 클래스, 개수, 파일 이름, 라벨이 이 기기에서 Anthropic으로 전송됩니다. 데이터 파일은 보내지 않습니다. 요금은 키의 계정에 청구됩니다.';

  @override
  String get askAi_hint => '질문을 입력하세요';

  @override
  String get askAi_send => '보내기';

  @override
  String get askAi_new => '새 대화';

  @override
  String get askAi_thinking => '생각하는 중…';

  @override
  String askAi_usingTool(String tool) {
    return '$tool 확인하는 중…';
  }

  @override
  String askAi_usedTools(String tools) {
    return '확인한 정보: $tools';
  }

  @override
  String get askAi_toolStatus => '진행 상황';

  @override
  String get askAi_toolProject => '프로젝트 설정';

  @override
  String get askAi_toolQuality => '팀 품질';

  @override
  String get askAi_toolActivity => '최근 작업';

  @override
  String get askAi_toolItems => '항목 목록';

  @override
  String get askAi_q1 => '어디까지 됐고 다음에 뭘 하면 좋을까?';

  @override
  String get askAi_q2 => '예시가 부족한 클래스가 있어?';

  @override
  String get askAi_q3 => '무엇부터 검수하면 좋을까?';

  @override
  String get askAi_q4 => '팀의 라벨 품질은 어때?';

  @override
  String get askAi_truncated => '답이 길어서 잘렸습니다.';

  @override
  String get askAi_keyNeeded => 'AI에게 물으려면 Anthropic API 키를 넣으세요.';

  @override
  String get askAi_saveKey => '키 저장';

  @override
  String get askAi_errorAuth => 'API 키가 거부되었습니다. 키를 확인하세요.';

  @override
  String get askAi_errorNetwork => 'Anthropic에 연결하지 못했습니다. 인터넷 연결을 확인하세요.';

  @override
  String get askAi_errorBusy => 'Anthropic이 바쁩니다. 잠시 뒤 다시 시도하세요.';

  @override
  String get askAi_errorRefusal => 'Claude가 이 질문에는 답하지 않았습니다. 다르게 물어보세요.';

  @override
  String askAi_error(String error) {
    return '답을 받지 못했습니다: $error';
  }

  @override
  String get driveAuto_switch => '자동 보관';

  @override
  String get driveAuto_switchHint =>
      'Drive가 연결돼 있으면 새 파일을 바로 올려요. 다른 기기에서 열면 없는 파일을 받으라고 알려 드려요.';

  @override
  String driveAuto_uploading(int done, int total) {
    return 'Drive에 올리는 중 $done/$total';
  }

  @override
  String driveAuto_downloading(int done, int total) {
    return 'Drive에서 받는 중 $done/$total';
  }

  @override
  String get driveAuto_failed => 'Drive 동기화에 실패했어요.';

  @override
  String driveAuto_missingHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이 기기에 없는 파일이 $count개 있어요.',
    );
    return '$_temp0';
  }

  @override
  String get driveAuto_download => 'Drive에서 받기';

  @override
  String driveAuto_notUploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '아직 Drive에 올리지 않은 파일이 $count개 있어요.',
    );
    return '$_temp0';
  }

  @override
  String get driveAuto_connectUpload => '연결하고 올리기';

  @override
  String get myPage_title => '마이페이지';

  @override
  String get myPage_work => '내 작업';

  @override
  String get myPage_noWork => '이 기기에 기록된 작업이 아직 없어요.';

  @override
  String get myPage_last7 => '최근 7일';

  @override
  String get myPage_last30 => '최근 30일';

  @override
  String get myPage_activeDays => '작업한 날(30일)';

  @override
  String myPage_breakdown(int labels, int reviews, int ai) {
    return '최근 30일: 라벨 $labels, 검수 $reviews, AI, 에이전트 $ai';
  }

  @override
  String myPage_lastWork(String when) {
    return '마지막 작업 $when';
  }

  @override
  String get myPage_workHint => '이 기기에 남은 작업 이력으로 셉니다.';

  @override
  String get myPage_twoWeeksAgo => '2주 전';

  @override
  String get myPage_today => '오늘';

  @override
  String myPage_projects(int count) {
    return '내 프로젝트 ($count)';
  }

  @override
  String get myPage_noProjects => '아직 프로젝트가 없어요.';

  @override
  String myPage_progress(int done, int total) {
    return '라벨 $done/$total';
  }

  @override
  String get myPage_personal => '개인';

  @override
  String get myPage_shared => '공동 작업';

  @override
  String myPage_myWork(int count) {
    return '내 작업 $count건(30일)';
  }

  @override
  String get myPage_device => '이 기기';

  @override
  String myPage_deviceCounts(int projects, int items) {
    return '프로젝트 $projects개, 항목 $items개';
  }

  @override
  String myPage_storage(String used, String quota) {
    return '이 브라우저에서 $quota 중 $used 사용';
  }

  @override
  String get myPage_persisted => '공간이 부족해도 브라우저가 이 데이터를 지우지 않아요.';

  @override
  String get myPage_notPersisted =>
      '공간이 부족하면 브라우저가 이 데이터를 지울 수 있어요. 클라우드 동기화를 켜 두면 사본이 남아요.';

  @override
  String get myPage_deviceHint =>
      '데이터 파일(이미지, 텍스트 등)은 Google Drive에 보관하지 않으면 이 기기에만 있어요.';

  @override
  String get myPage_persist => '브라우저에 보관 유지 요청';

  @override
  String get myPage_persistDenied =>
      '이번에는 브라우저가 허용하지 않았어요. 사이트를 쓰는 빈도 등으로 브라우저가 정해요.';

  @override
  String get clearDevice_title => '이 기기 비우기';

  @override
  String get clearDevice_confirm =>
      '먼저 변경 사항을 모두 올린 뒤, 이 기기의 프로젝트, 라벨, 데이터 파일을 지우고 프로젝트와 라벨을 클라우드에서 다시 받아요. Google Drive에 보관하지 않은 데이터 파일은 다시 골라야 해요.';

  @override
  String get clearDevice_action => '비우기';

  @override
  String get clearDevice_done => '이 기기를 비우고 프로젝트를 다시 받았어요.';

  @override
  String get clearDevice_failed => '변경 사항을 올리지 못해 아무것도 지우지 않았어요.';

  @override
  String get clearDevice_hint => '공간을 비워요. 프로젝트와 라벨은 클라우드에서 다시 받아요.';

  @override
  String get askAi_toolHowTo => '사용법 안내';

  @override
  String get askAi_q5 => '이 프로젝트를 YOLO로 내보내려면 어떻게 해?';

  @override
  String get feedback_menu => '의견, 기능 요청 보내기';

  @override
  String get feedback_title => '의견, 기능 요청';

  @override
  String get feedback_intro => '필요한 기능이나 불편했던 점을 알려 주세요. 개발자가 모두 읽어요.';

  @override
  String get feedback_kindFeature => '기능 요청';

  @override
  String get feedback_kindProblem => '불편, 문제';

  @override
  String get feedback_kindOther => '기타';

  @override
  String get feedback_hint =>
      '무엇이 있으면 좋을까요? 예: \"데스크톱 앱에서도 데이터 파일을 Google Drive에 보관하고 싶어요.\"';

  @override
  String get feedback_privacy =>
      '답장할 수 있도록 계정 이메일과 기기 종류, 앱 언어를 함께 보내요. 다른 사용자에게는 보이지 않아요.';

  @override
  String get feedback_send => '보내기';

  @override
  String get feedback_sent => '보내 주셔서 고마워요!';

  @override
  String get feedback_failed => '보내지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요.';

  @override
  String get feedback_signInNeeded => '앱에서 보내려면 로그인해 주세요. 답장을 드릴 수 있어요.';

  @override
  String get feedback_github => 'GitHub에 올리기';

  @override
  String get feedback_githubPublic => 'GitHub 이슈는 공개돼요. 개인 정보나 데이터는 적지 마세요.';

  @override
  String get feedback_none => '아직 받은 의견이 없어요.';

  @override
  String get feedback_adminSection => '의견, 기능 요청';

  @override
  String get feedback_wantDesktopDrive => '데스크톱 앱에서도 쓰고 싶어요';

  @override
  String get feedback_desktopDriveText =>
      '데스크톱 앱에서도 데이터 파일을 Google Drive에 보관하고 싶어요.';

  @override
  String askAi_actApprove(Object count) {
    return '$count개 항목을 확인으로 표시';
  }

  @override
  String askAi_actNeedsFix(Object count) {
    return '$count개 항목을 수정 필요로 돌려보내기';
  }

  @override
  String askAi_actClear(Object count) {
    return '$count개 항목의 검수 표시 지우기';
  }

  @override
  String askAi_actOpen(Object name) {
    return '라벨링 화면에서 열기: $name';
  }

  @override
  String get askAi_actAutoLabel => '라벨이 없는 항목에 AI 자동 라벨링 열기';

  @override
  String askAi_actNote(Object note) {
    return '메모: $note';
  }

  @override
  String askAi_actMore(Object count) {
    return '외 $count개';
  }

  @override
  String askAi_actSkipped(Object count) {
    return '$count개는 뺐어요(없는 항목, 아직 라벨 없음, 이미 표시됨).';
  }

  @override
  String get askAi_actRun => '실행';

  @override
  String get askAi_actOpenButton => '열기';

  @override
  String get askAi_actDismiss => '안 함';

  @override
  String get askAi_actDone => '완료했어요.';

  @override
  String get askAi_actDismissed => '실행하지 않았어요.';

  @override
  String get askAi_actFailed => '실행하지 못했어요. 검수, 통계 화면에서 다시 해 주세요.';

  @override
  String get askAi_toolPropose => '제안';

  @override
  String get projectTile_askAiHint => '진행, 품질, 사용법을 물어봐요';

  @override
  String get feedback_respond => '상태, 답 남기기';

  @override
  String get feedback_delete => '지우기';

  @override
  String get feedback_statusReceived => '받음';

  @override
  String get feedback_statusReviewing => '검토 중';

  @override
  String get feedback_statusPlanned => '계획함';

  @override
  String get feedback_statusDone => '완료';

  @override
  String get feedback_statusDeclined => '하지 않음';

  @override
  String get feedback_replyHint => '보낸 분께 보일 한 줄 답(선택)';

  @override
  String get feedback_replyVisible => '답은 보낸 분의 마이페이지에 보여요. 이메일은 보이지 않아요.';

  @override
  String get feedback_replySave => '저장';

  @override
  String get feedback_requestThis => '이게 필요해요';

  @override
  String get feedback_mineTitle => '내 의견';

  @override
  String get feedback_mineSend => '의견 보내기';

  @override
  String get feedback_mineEmpty => '아직 보낸 의견이 없어요. 불편하거나 필요한 기능이 있으면 알려 주세요.';

  @override
  String get feedback_mineIntro => '보낸 의견과 처리 상태예요.';

  @override
  String feedback_mineReply(Object reply) {
    return '답: $reply';
  }

  @override
  String get feedback_wantFormat => '다른 형식도 넣고 싶어요';

  @override
  String feedback_dataFormatText(Object kind) {
    return '$kind에서 이런 파일도 넣고 싶어요: ';
  }

  @override
  String get feedback_noFormat => '원하는 형식이 없나요?';

  @override
  String get feedback_exportFormatText => '이 형식으로도 내보내고 싶어요: ';

  @override
  String get feedback_importFormatText => '이 형식의 예측 결과도 가져오고 싶어요: ';

  @override
  String get feedback_wantMode => '원하는 라벨링이 없나요?';

  @override
  String get feedback_labelingModeText => '이런 라벨링도 하고 싶어요: ';

  @override
  String get askAi_actRequest => '기능 요청 보내기';

  @override
  String get feedback_wait => '잠시 후 다시 보내 주세요(1분에 한 번).';

  @override
  String get feedback_duplicate => '이미 받은 의견이에요. 고마워요!';

  @override
  String get feedback_guestNote =>
      '로그인하지 않아도 보낼 수 있어요. 답은 이 기기의 마이페이지 \"내 의견\"에서 볼 수 있어요.';

  @override
  String get feedback_report => '알리기';

  @override
  String feedback_errorText(Object message) {
    return '이런 문제가 있었어요: $message';
  }

  @override
  String agentProposal_title(Object count) {
    return 'PC 에이전트의 제안 ($count개 기다림)';
  }

  @override
  String timeSpan_formatColumn(String column, int total) {
    return '열 $total개 중 $column 열만 그립니다';
  }

  @override
  String timeSpan_columnNth(int n) {
    return '$n번째';
  }

  @override
  String get timeSpan_formatIndex => '시간, 번호로 보이는 열은 건너뛰었습니다';

  @override
  String timeSpan_formatSkipped(int count) {
    return '비어 있거나 숫자가 아닌 칸 $count개를 건너뛰었습니다';
  }

  @override
  String timeSpan_formatRagged(int count) {
    return '칸 수가 다른 줄이 $count개 있습니다';
  }

  @override
  String get nav_guide => '가이드';

  @override
  String get nav_feedback => '의견';

  @override
  String get nav_admin => '운영자';

  @override
  String get nav_label => '주 메뉴';

  @override
  String get projectTile_notStarted => '시작 전';

  @override
  String projectTile_members(int count) {
    return '멤버 $count명';
  }

  @override
  String get nav_agent => 'PC 연결';

  @override
  String get projectList_newMenu => '프로젝트 추가 방법 더 보기';

  @override
  String get projectList_createNew => '새로 만들기';

  @override
  String get nav_todo => '할 일';

  @override
  String get nav_activity => '활동';

  @override
  String get todo_attention => '확인할 일';

  @override
  String get todo_continue => '이어서 하기';

  @override
  String todo_conflicts(int count) {
    return '라벨 충돌 $count건';
  }

  @override
  String todo_warnings(int count) {
    return '경고 표시 $count개';
  }

  @override
  String get todo_setup => '공동 작업 설정 마무리';

  @override
  String get todo_empty => '지금 할 일이 없습니다.';

  @override
  String get todo_emptyHint => '라벨링을 시작한 프로젝트가 여기에 모여, 이어서 작업할 수 있습니다.';

  @override
  String get activityFeed_hint => '모든 프로젝트의 최근 작업';

  @override
  String todo_remaining(int count) {
    return '남은 항목 $count개';
  }

  @override
  String get todo_resume => '이어서 라벨링';

  @override
  String get todo_recent => '최근 활동';

  @override
  String get todo_seeAll => '전체 보기';

  @override
  String get todo_allClear => '확인할 일이 없습니다.';

  @override
  String get todo_noContinue => '라벨링을 시작한 프로젝트가 여기에 나타납니다.';

  @override
  String get todo_goProjects => '프로젝트로 가기';

  @override
  String get nav_models => '모델';

  @override
  String get hub_title => 'AI 모델';

  @override
  String get hub_intro => '라벨링을 도와줄 AI를 연결하고 프로젝트에 바로 적용합니다.';

  @override
  String get hub_connected => '연결한 AI';

  @override
  String get hub_claudeTitle => 'Claude (Anthropic API)';

  @override
  String get hub_claudeDesc =>
      '이미지와 글을 보고 라벨을 제안합니다. 내 API 키로 이 기기에서 바로 호출합니다.';

  @override
  String get hub_keySet => '키 입력';

  @override
  String get hub_keyChange => '키 바꾸기';

  @override
  String get hub_agentTitle => 'PC 에이전트 (MCP)';

  @override
  String get hub_agentDesc =>
      'Claude Desktop, Cursor 등 이미 쓰는 에이전트가 데이터를 보고 라벨을 제안합니다.';

  @override
  String get hub_agentOpen => '연결 설정';

  @override
  String get hub_importTitle => '내 모델 예측 가져오기';

  @override
  String get hub_importDesc =>
      '직접 돌린 모델의 결과(COCO, YOLO, JSON 등)를 가져와 검수 화면에서 확인합니다.';

  @override
  String get hub_pickProject => '프로젝트 고르기';

  @override
  String get hub_apply => '프로젝트에 적용';

  @override
  String get hub_importPredictions => '예측 가져오기';

  @override
  String get hub_unsupportedMode => '이 종류는 아직 AI 자동 라벨링을 지원하지 않습니다';

  @override
  String get hub_noProjects => '프로젝트를 만들면 여기서 AI를 적용할 수 있습니다.';

  @override
  String get hub_statusReady => '사용 가능';

  @override
  String get hub_statusNeedsKey => '키 필요';

  @override
  String get hub_statusOff => '연결 안 됨';

  @override
  String get hub_statusUnsupported => '컴퓨터에서만';

  @override
  String get local_title => '오픈 모델';

  @override
  String get local_intro =>
      'Apache, MIT 라이선스 모델을 이 브라우저에 받아 씁니다. 파일은 기기 밖으로 나가지 않습니다.';

  @override
  String get local_runsHere =>
      '이 기기에서 실행하며 파일을 어디에도 보내지 않습니다. 처음에는 모델을 받느라 시간이 걸립니다.';

  @override
  String get local_taskClassify => '분류';

  @override
  String get local_taskDetect => '박스';

  @override
  String get local_taskCoco => '박스, 80종';

  @override
  String get local_descClassify => '학습 없이 클래스 이름만으로 이미지를 분류합니다.';

  @override
  String get local_descDetect => '클래스 이름으로 물체를 찾아 박스를 칩니다.';

  @override
  String get local_descCoco =>
      '흔한 물체 80종(person, car, dog…)을 찾습니다. 클래스 이름을 영어로 맞춰 주세요.';

  @override
  String local_sizeApprox(int mb) {
    return '약 ${mb}MB';
  }

  @override
  String local_size(int mb) {
    return '${mb}MB';
  }

  @override
  String get local_download => '받기';

  @override
  String get local_remove => '지우기';

  @override
  String local_downloading(int pct) {
    return '받는 중 $pct%';
  }

  @override
  String get local_ready => '받음';

  @override
  String get local_failed => '받지 못함';

  @override
  String get local_webOnly => '웹 앱(크롬, 엣지)에서 쓸 수 있습니다.';

  @override
  String get local_desktopHint =>
      '거기서 AI로 먼저 라벨링하면 라벨은 이 앱과 휴대폰으로 동기화되고, Drive 보관을 켜면 파일도 따라와요.';

  @override
  String get segmentation_toolSmart => 'AI 선택';

  @override
  String get segmentation_smartHint => '물체를 누르면 AI가 영역을 칠합니다. 점을 더 찍어 다듬으세요.';

  @override
  String segmentation_smartModel(String model) {
    return '$model (CPU)';
  }

  @override
  String get segmentation_smartBusy => '영역을 찾는 중…';

  @override
  String segmentation_smartFailed(String error) {
    return 'AI 선택 실패: $error';
  }

  @override
  String get local_taskSegment => '영역';

  @override
  String get local_descSegment => '‘AI 선택’ 도구용입니다. 물체를 누르면 영역을 따 줍니다.';

  @override
  String get segmentation_smartAdd => '더하기';

  @override
  String get segmentation_smartSubtract => '빼기';

  @override
  String segmentation_smartPoints(int count) {
    return '점 $count개';
  }

  @override
  String get segmentation_smartDone => '완료';

  @override
  String get segmentation_smartCancel => '취소';

  @override
  String segmentation_smartModelGpu(String model) {
    return '$model (GPU)';
  }

  @override
  String get shortcut_smartSubtract => 'AI 선택: 그 부분 빼기';

  @override
  String get key_click => '클릭';

  @override
  String get local_gpuTitle => '그래픽카드 가속 (WebGPU)';

  @override
  String get local_gpuDesc => '더 빠르지만 받는 파일이 약 4배 큽니다. 안 되면 CPU로 돌립니다.';

  @override
  String get local_gpuUnavailable => '이 브라우저는 지원하지 않아 CPU로 돌립니다.';

  @override
  String get local_gpuPhone => '휴대폰은 기본으로 꺼 둡니다.';

  @override
  String get local_deviceTitle => '이 기기:';

  @override
  String local_deviceGpu(String name) {
    return 'GPU $name';
  }

  @override
  String local_deviceMemory(String gb) {
    return '메모리 ${gb}GB';
  }

  @override
  String local_deviceFree(String size) {
    return '남은 공간 $size';
  }

  @override
  String get local_fitOk => '이 기기에서 돌아갈 듯';

  @override
  String get local_fitHard => '이 기기엔 버거울 듯';

  @override
  String get local_whyNoSpace => '저장 공간 부족';

  @override
  String get local_whyLowSpace => '저장 공간 빠듯';

  @override
  String get local_whyLowMemory => '메모리가 모자랄 수 있음';

  @override
  String get local_whyPhone => '휴대폰엔 무거울 수 있음';

  @override
  String get local_whySlowCpu => 'GPU 없이는 느릴 수 있음';

  @override
  String get local_test => '시험 실행';

  @override
  String get local_testRunning => '시험 실행 중…';

  @override
  String local_testOk(String sec, String device) {
    return '시험 통과, $sec초, $device';
  }

  @override
  String local_testFailed(String error) {
    return '시험 실패: $error';
  }

  @override
  String get projectList_statToday => '오늘 라벨링';

  @override
  String get projectList_statAttention => '확인할 일';

  @override
  String todo_todayDone(int count) {
    return '오늘 $count개 라벨링';
  }

  @override
  String todo_moreActive(int count) {
    return '진행 중 $count개 더';
  }

  @override
  String get local_groupClassify => '항목 분류';

  @override
  String get local_groupBox => '박스';

  @override
  String get local_groupRegion => '영역 칠하기, 다각형';

  @override
  String local_groupFits(int count) {
    return '내 프로젝트 $count개에 쓸 수 있음';
  }

  @override
  String get local_groupNoFit => '아직 맞는 프로젝트 없음';

  @override
  String get local_recommended => '추천';

  @override
  String hub_lastUse(String project, int count, String when) {
    return '최근 적용: $project, 제안 $count개, $when';
  }

  @override
  String get configPage_defaultName => '새 프로젝트';

  @override
  String configPage_classExamples(String examples) {
    return '예: $examples';
  }

  @override
  String get configPage_useExamples => '예시로 채우기';

  @override
  String get configPage_needClass => '클래스를 하나 이상 넣으면 만들 수 있어요.';

  @override
  String get configPage_noDataTitle => '데이터 없이 넘어갈까요?';

  @override
  String get configPage_noDataBody =>
      '라벨링할 파일이 아직 없습니다. 나중에 프로젝트 설정에서 추가할 수 있어요.';

  @override
  String get configPage_addDataNow => '데이터 넣기';

  @override
  String get configPage_skipData => '나중에 넣기';

  @override
  String get projectTile_addData => '데이터 추가';

  @override
  String get projectTile_noData => '데이터 없음';

  @override
  String get projectList_trySample => '예제로 체험하기';

  @override
  String get projectList_trySampleHint =>
      '도형 이미지 9장, 1분이면 충분해요. 다 해 보고 지워도 돼요.';

  @override
  String get sample_name => '예제: 도형 분류';

  @override
  String get sample_circle => '동그라미';

  @override
  String get sample_square => '네모';

  @override
  String get sample_triangle => '세모';

  @override
  String get review_changedSinceApproval => '확인한 뒤 라벨이 바뀌었어요. 다시 확인해 주세요.';

  @override
  String get review_changedShort => '확인 뒤 바뀜';

  @override
  String projectTile_approved(int approved) {
    return '확인 $approved';
  }

  @override
  String projectTile_changed(int count) {
    return '확인 뒤 바뀜 $count';
  }

  @override
  String projectList_statApproved(int percent) {
    return '확인 ($percent%)';
  }

  @override
  String get submit_action => '제출';

  @override
  String get submit_title => '검수에 제출';

  @override
  String get submit_hint => '검수자는 제출한 라벨만 봅니다. 제출한 뒤 고치면 다시 제출하세요.';

  @override
  String get submit_selectAll => '모두 선택';

  @override
  String submit_button(int count) {
    return '$count개 제출';
  }

  @override
  String get submit_none => '새로 제출할 라벨이 없습니다';

  @override
  String submit_done(int count) {
    return '$count개를 제출했습니다';
  }

  @override
  String get submit_failed => '제출하지 못했습니다. 연결을 확인하고 다시 시도하세요.';

  @override
  String get submit_warning => '문제 있음';

  @override
  String get submit_resubmit => '제출 뒤 고침';

  @override
  String get submit_submitted => '제출됨';

  @override
  String get submit_withdraw => '제출 취소';

  @override
  String get submit_current => '이 항목 제출';

  @override
  String get review_submitted => '제출됨';

  @override
  String review_submittedBy(String name) {
    return '$name 제출';
  }

  @override
  String get labeling_export => '내보내기';

  @override
  String get projectTile_continue => '이어서';

  @override
  String get activity_trendSoon => '이틀 이상 기록되면 추이 선이 보여요.';

  @override
  String get common_undo => '되돌리기';

  @override
  String review_approvedOne(String name) {
    return '확인했어요: $name';
  }

  @override
  String review_approvedMany(int count) {
    return '$count개를 확인했어요';
  }

  @override
  String get review_viewList => '목록';

  @override
  String get review_viewGrid => '격자';

  @override
  String get review_viewByClass => '클래스별';

  @override
  String get review_previewEmpty => '항목을 고르면 여기서 크게 보여요';

  @override
  String get review_openInLabeling => '라벨링 화면에서 열기';

  @override
  String get review_noPreview => '그림이 없는 항목이에요. 라벨링 화면에서 데이터를 보세요.';

  @override
  String review_position(int index, int total) {
    return '$index / $total';
  }

  @override
  String get dispute_compare => '겹쳐 보기';

  @override
  String get dispute_compareHint => '사람마다 다른 색으로 겹쳤어요. 이름을 눌러 켜고 끌 수 있어요.';

  @override
  String projectTile_submitted(int count) {
    return '제출 $count';
  }

  @override
  String get projectTile_submittedTip => '작업자가 검수에 냈지만 아직 확인하지 않은 라벨';

  @override
  String get common_save => '저장';

  @override
  String get review_noteTitle => '수정 요청 메모';

  @override
  String get review_noteDelete => '메모 지우기';

  @override
  String get review_reasonClass => '클래스가 틀림';

  @override
  String get review_reasonBounds => '경계가 부정확';

  @override
  String get review_reasonMissing => '빠진 표시 있음';

  @override
  String get review_reasonExtra => '필요 없는 표시';

  @override
  String get review_reasonUnclear => '판단하기 어려움';

  @override
  String get review_notePeek => '메모';

  @override
  String get local_fitNote =>
      '브라우저가 알려 준 기기 정보(메모리, 저장 공간)로 어림한 결과예요. 확실히 알려면 시험 실행을 눌러 보세요.';

  @override
  String get review_addNote => '메모 달기';

  @override
  String get review_editNote => '메모 고치기';

  @override
  String get firstSteps_title => '첫 걸음';

  @override
  String get firstSteps_body => '네 단계를 한 번씩 해 보면 전체 흐름을 익힐 수 있어요.';

  @override
  String get firstSteps_create => '프로젝트 만들기';

  @override
  String get firstSteps_label => '라벨 붙이기';

  @override
  String get firstSteps_review => '검수해 보기';

  @override
  String get firstSteps_export => '내보내기';

  @override
  String get firstSteps_go => '해 보기';

  @override
  String get firstSteps_allDone => '모든 단계를 해 봤어요. 이제 내 데이터로 시작해 보세요.';

  @override
  String get firstSteps_showOnList => '프로젝트 목록에 다시 보이기';

  @override
  String get tip_review => '여기서 라벨을 확인하거나 수정 필요로 표시해요. 검수가 처음이라면 사용법을 먼저 보세요.';

  @override
  String get tip_project =>
      '데이터를 넣고 붙일 이름표(클래스)를 정하면 바로 라벨링할 수 있어요. 처음이라면 사용법을 먼저 보세요.';

  @override
  String get firstSteps_createHint => '데이터와 이름표를 한데 묶어요';

  @override
  String get firstSteps_labelHint => '항목마다 맞는 이름표를 골라요';

  @override
  String get firstSteps_reviewHint => '맞으면 확인, 틀리면 수정 필요로 표시해요';

  @override
  String get firstSteps_exportHint => '학습에 쓸 파일(COCO, YOLO 등)로 받아요';

  @override
  String get projectList_orOwnData => '또는 내 데이터로 시작';

  @override
  String get data_pickFolder => '폴더 고르기';

  @override
  String get data_pickFiles => '파일 고르기';

  @override
  String get data_moreSources => '다른 곳에서';

  @override
  String get data_dropTitle => '폴더나 파일을 여기로 끌어다 놓으세요';

  @override
  String get data_addTitle => '라벨링할 데이터를 넣으세요';

  @override
  String get data_sourceBodyFolder =>
      '폴더는 복사하지 않고 그 자리에서 읽어요. 고른 파일은 이 브라우저에 보관해요. ZIP도 돼요.';

  @override
  String get data_sourceBodyFiles => '고른 파일은 이 브라우저에 보관해요. ZIP도 돼요.';

  @override
  String get data_dropMore => '더 넣으려면 이 화면 아무 데나 끌어다 놓으세요.';

  @override
  String data_classesFoundFolders(int count) {
    return '폴더 이름에서 클래스 후보 $count개를 찾았어요.';
  }

  @override
  String data_classesFoundFiles(int count) {
    return '파일 이름에서 클래스 후보 $count개를 찾았어요.';
  }

  @override
  String data_classesAdded(int count) {
    return '이름에서 찾은 클래스 $count개를 넣었어요. 다음 단계에서 고칠 수 있어요.';
  }

  @override
  String get data_useAsClasses => '클래스로 넣기';

  @override
  String quick_ready(int count, int classes) {
    return '데이터 $count개와 폴더 이름에서 찾은 클래스 $classes개를 넣었어요. 확인하고 만들기를 누르세요. 이름과 라벨링 종류는 1단계에서 바꿀 수 있어요.';
  }

  @override
  String quick_readyNoClass(int count) {
    return '데이터 $count개를 넣었어요. 붙일 클래스(이름표)를 정하고 만들기를 누르세요.';
  }

  @override
  String get projectList_quickFolder => '폴더로 바로 시작';

  @override
  String get projectList_quickFiles => '파일로 바로 시작';

  @override
  String get projectList_quickHint =>
      '폴더 이름이 프로젝트 이름, 하위 폴더 이름이 클래스가 돼요. 이 화면에 폴더를 끌어다 놓아도 돼요.';

  @override
  String get projectList_dropToStart => '놓으면 새 프로젝트로 시작해요';

  @override
  String get class_rename => '클래스 이름 바꾸기';

  @override
  String class_renamedLabels(int count) {
    return '라벨 $count개의 이름도 같이 바꿨어요.';
  }

  @override
  String class_deleteTitle(String name) {
    return '\"$name\" 클래스를 지울까요?';
  }

  @override
  String class_deleteInUse(int count) {
    return '이 클래스로 붙인 라벨이 $count개 있어요. 지워도 라벨은 남지만, 클래스 목록에 없는 이름이 돼요. 이름만 바꾸려면 지우지 말고 이름 바꾸기를 쓰세요.';
  }

  @override
  String data_showFiles(int count) {
    return '파일 목록 보기 ($count)';
  }

  @override
  String get ai_examplesTitle => '사람 라벨 참고';

  @override
  String ai_examplesOn(int count) {
    return '사람이 붙인 라벨 $count개를 예시로 함께 보내서 이 프로젝트의 기준을 따르게 합니다. 요청이 커지지만, 두 번째 항목부터는 예시 부분이 캐시되어 비용이 줄어듭니다.';
  }

  @override
  String ai_examplesLocal(int count) {
    return '사람이 붙인 라벨 $count개로 이 프로젝트에서 클래스마다 어떤 모습인지 기준을 잡습니다.';
  }

  @override
  String get ai_examplesNone =>
      '아직 사람이 붙이거나 확인한 라벨이 없습니다. 몇 개 붙이고 나면 예시로 참고합니다.';

  @override
  String get ai_examplesNeedAll => '이 모델이 예시를 쓰려면 클래스마다 사람 라벨이 하나 이상 있어야 합니다.';

  @override
  String ai_checkButton(int count) {
    return '사람 라벨 $count개로 먼저 맞춰 보기';
  }

  @override
  String get ai_checkHint => '예시로 쓰지 않은 사람 라벨에 AI를 돌려 비교합니다. 결과는 저장하지 않습니다.';

  @override
  String get ai_checkRunning => '사람 라벨과 비교하는 중';

  @override
  String ai_checkResult(int agreed, int total) {
    return '사람 라벨 $total개 중 $agreed개가 같았습니다.';
  }

  @override
  String ai_checkFailed(int count) {
    return '$count개는 확인하지 못했습니다.';
  }

  @override
  String ai_examplesThreshold(int count) {
    return '사람이 라벨을 붙인 항목 $count개에 모델을 먼저 돌려서, 클래스마다 상자를 남길 기준 점수를 맞춥니다.';
  }

  @override
  String ai_scopeAiDrafts(int count) {
    return '확인 안 한 AI 초벌 다시 하기 ($count개)';
  }

  @override
  String get ai_scopeAllHint => '사람이 붙이거나 고친 라벨도 AI 답으로 바꿉니다.';

  @override
  String get ai_overwriteTitle => '사람 라벨을 바꿀까요?';

  @override
  String ai_overwriteBody(int count) {
    return '사람이 붙이거나 고친 라벨 $count개가 AI 답으로 바뀝니다. 끝난 뒤 되돌릴 수 있습니다.';
  }

  @override
  String get ai_overwriteConfirm => '바꾸기';

  @override
  String get ai_undo => '이번 AI 초벌 되돌리기';

  @override
  String ai_undone(int count) {
    return '$count개를 AI 초벌 전으로 되돌렸습니다.';
  }

  @override
  String ai_undoKept(int count) {
    return '$count개는 그 뒤에 사람이 고치거나 확인해서 그대로 두었습니다.';
  }

  @override
  String get labeling_aiDraftBodyWorker =>
      '맞으면 그대로 두고, 틀리면 고치세요. 제출하면 검수자가 확인합니다.';

  @override
  String get labeling_aiNext => '다음';

  @override
  String get ai_reviewNow => '지금 확인하기';

  @override
  String get review_discardDrafts => '보이는 AI 초벌 버리기';

  @override
  String review_discardDraftsConfirm(int count) {
    return '아무도 고치지 않은 AI 초벌 $count개의 라벨을 지울까요? 사람이 고친 초벌은 그대로 둡니다.';
  }

  @override
  String get review_discard => '버리기';

  @override
  String review_discarded(int count) {
    return 'AI 초벌 $count개를 버렸습니다.';
  }

  @override
  String get submit_aiDraft => 'AI 초벌 그대로(아직 안 봄)';

  @override
  String get stage_empty => '빈칸';

  @override
  String get stage_aiDraft => 'AI 초벌';

  @override
  String get stage_labeled => '라벨 있음';

  @override
  String get stage_submitted => '제출됨';

  @override
  String get stage_needsFix => '수정 필요';

  @override
  String get stage_approved => '승인됨';

  @override
  String get stage_changed => '승인 뒤 바뀜';

  @override
  String get labeling_changedTitle => '승인한 뒤 바뀐 라벨입니다';

  @override
  String get labeling_changedBody => '이대로 두면 검수자가 다시 확인합니다.';

  @override
  String get review_sortLowConfidence => '확신 낮은 순';

  @override
  String review_confidence(int percent) {
    return '확신 $percent%';
  }

  @override
  String get review_noScore => '점수 없음';

  @override
  String get labeling_needsFixTitle => '검수자가 수정을 요청했습니다';

  @override
  String get labeling_needsFixBody => '라벨을 고치면 검수자가 다시 확인합니다.';

  @override
  String get labeling_needsFixSubmit => '라벨을 고친 뒤 검수에 다시 내 주세요.';

  @override
  String get labeling_fixedTitle => '고쳤습니다. 검수를 기다립니다';

  @override
  String get labeling_fixedBody => '검수자가 승인하면 끝납니다.';

  @override
  String get labeling_fixedSubmit => '검수에 다시 내면 검수자가 승인할 수 있습니다.';

  @override
  String get review_fixedSinceFlag => '요청 뒤 고침';

  @override
  String export_unreviewedWarn(int ai, int fix) {
    return '확인하지 않은 AI 초벌 $ai개와 수정 필요 $fix개도 함께 나갑니다.';
  }

  @override
  String get cycle_review => '검수';

  @override
  String get cycle_byHand => '직접 라벨링';

  @override
  String get cycle_fixAgain => '고쳐서 다시';

  @override
  String get cycle_changed => '승인 뒤 바꾸면 다시 검수';

  @override
  String get guide_cycle_t => '라벨링에서 승인까지';

  @override
  String get guide_cycle_b => '수정 필요로 돌아오면 고쳐서 다시 검수를 받아요. 승인한 뒤 바꾸면 다시 검수해요.';

  @override
  String get firstSteps_cycle => '흐름 보기';

  @override
  String get flow_kind => '이름과 종류';

  @override
  String get flow_data => '데이터';

  @override
  String get flow_classes => '클래스';

  @override
  String get flow_labeling => '라벨링';

  @override
  String get flow_suggest => '이름에서 후보';

  @override
  String get flow_invite => '초대 링크';

  @override
  String get flow_submit => '제출';

  @override
  String get flow_readOnly => '읽기만';

  @override
  String get flow_agent => 'PC 에이전트';

  @override
  String get flow_import => '예측 가져오기';

  @override
  String get flow_examples => '사람 라벨 예시';

  @override
  String get flow_checkFix => '확인, 고치기';

  @override
  String get guide_pc0_t => '프로젝트 한눈에';

  @override
  String get guide_pc0_b =>
      '만들고, 라벨링하고, 검수해서 내보내요. 데이터를 먼저 넣으면 파일 이름에서 클래스 후보를 찾아 줘요.';

  @override
  String get guide_cb0_t => '공동 작업 한눈에';

  @override
  String get guide_cb0_b =>
      '소유자가 초대 링크로 멤버를 불러요. 편집 멤버가 제출한 라벨을 검수 멤버가 승인하거나 돌려보내요.';

  @override
  String get guide_ai0_t => 'AI 초벌 한눈에';

  @override
  String get guide_ai0_b =>
      '어느 길로 돌리든 결과는 AI 초벌로 들어와요. 사람이 확인하거나 고치면 라벨이 되고, 사람 라벨 몇 개를 예시로 주면 더 잘 맞춰요.';

  @override
  String get guide_title_ai => 'AI 초벌 사용법';
}

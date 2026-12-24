// lib/src/features/data/data.dart
//
// data 기능의 공개 진입점: 데이터 읽기·가져오기(버킷·드라이브).
// 다른 기능은 이 파일만 불러옵니다(내부 파일을 직접 부르면 check_layers가 실패). 밖에 새 이름이 필요하면 여기에 추가하세요.
export 'bucket/ui/bucket_connect_dialog.dart' show showBucketConnectDialog, showUrlDoctorDialog;
export 'drive/drive_import.dart' show driveConfigProvider;
export 'drive/ui/drive_import_dialog.dart' show showDriveImportDialog;
export 'services/adaptive_unified_data_loader.dart' show AdaptiveUnifiedDataLoader;
export 'services/unified_data_decoder.dart' show decodeText, inlineBytesOf;
export 'services/unified_data_service.dart' show UnifiedDataService;

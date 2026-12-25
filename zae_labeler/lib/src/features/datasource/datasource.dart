// lib/src/features/datasource/datasource.dart
//
// data 기능의 공개 진입점: 데이터 읽기·가져오기(버킷·드라이브).
// 다른 기능은 이 파일만 불러옵니다(내부 파일을 직접 부르면 check_layers가 실패). 밖에 새 이름이 필요하면 여기에 추가하세요.
export 'presentation/bucket_connect_dialog.dart' show showBucketConnectDialog, showUrlDoctorDialog;
export 'application/drive_import.dart' show DriveConfig, driveConfigProvider, driveGatewayProvider;
export 'data/drive_files.dart' show DriveEntry, DriveFilesAbout, DriveFilesApi, driveDataIdOf;
export 'data/drive_gateway.dart' show DriveException, DriveFile, DriveGateway, DriveProblem;
export 'presentation/drive_import_dialog.dart' show driveProblemText, showDriveImportDialog;
export 'data/adaptive_unified_data_loader.dart' show AdaptiveUnifiedDataLoader;
export 'domain/unified_data_decoder.dart' show decodeText, inlineBytesOf;
export 'data/unified_data_service.dart' show UnifiedDataService;
export 'domain/image_compat.dart' show displayableImageBytes, isTiff, tiffSizeOf;
export 'domain/zip_entries.dart' show ZipEntry, expandZip, isZipName;

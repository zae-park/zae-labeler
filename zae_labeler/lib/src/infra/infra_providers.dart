// lib/src/infra/infra_providers.dart
//
// 플랫폼 구현(저장소·파일·공유·선택기)을 내주는 provider.
// 런타임에만 만들 수 있는 것은 bootstrap()에서 루트 ProviderScope로 override 합니다.
// 테스트에서는 storageHelperProvider(또는 switchableStorageProvider)만 override하면 하위 그래프가 따라옵니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/di/providers.dart';
import 'files/local_file_store_factory.dart';
import 'folder/folder_access.dart';
import 'pickers/data_info_picker.dart';
import 'share/interface_share_helper.dart';
import 'storage/interface_storage_helper.dart';
import 'storage/switchable_storage_helper.dart';
import 'storage/sync_tracker.dart';

Never _mustOverride(String name) => throw UnimplementedError('$name must be overridden in the root ProviderScope (see bootstrap.dart).');

/// 기기(로컬) 스토리지. 동기화 엔진이 변경 기록 없이 직접 읽고 쓸 때 사용합니다.
final switchableStorageProvider = Provider<SwitchableStorageHelper>((ref) => _mustOverride('switchableStorageProvider'));

final shareHelperProvider = Provider<ShareHelperInterface>((ref) => _mustOverride('shareHelperProvider'));

/// 앱 코드가 사용하는 스토리지 인터페이스: 항상 로컬(기기)에 저장하고, 바뀐 것을 동기화용으로 기록합니다.
final storageHelperProvider = Provider<StorageHelperInterface>(
  (ref) => SyncTrackingStorageHelper(ref.watch(switchableStorageProvider), ref.watch(syncTrackerProvider)),
);

/// 아직 클라우드에 올리지 않은 변경 목록.
final syncTrackerProvider = Provider<SyncTracker>((ref) => SyncTracker(ref.watch(sharedPreferencesProvider)));

/// 연결한 폴더에서 파일을 바로 읽기(웹: 크롬·엣지). 다른 플랫폼은 지원 안 함.
final folderAccessProvider = Provider<FolderAccess>((ref) => defaultFolderAccess);

/// 데이터 파일 원본을 보관하는 기기 내 저장소(웹: IndexedDB, 데스크톱: 앱 데이터 폴더). 클라우드로 올리지 않습니다.
final localFileStoreProvider = Provider<LocalFileStore>((ref) => defaultLocalFileStore);

/// 플랫폼 인지형 Picker (Web은 업로드 후 URL, Native는 절대경로)
final dataInfoPickerProvider = Provider<DataInfoPicker>((ref) => createDataInfoPicker());

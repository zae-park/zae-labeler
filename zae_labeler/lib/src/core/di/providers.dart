// lib/src/core/di/providers.dart
//
// 앱 전역 의존성 그래프 (Riverpod).
//
// - 런타임에만 만들 수 있는 값(FirebaseAuth, SharedPreferences 기반 서비스, 스토리지 등)은
//   `bootstrap()` 결과로 루트 `ProviderScope`에서 override 합니다.
// - Repository / UseCase는 스토리지 provider로부터 파생되므로 override할 필요가 없습니다.
//   테스트에서는 `storageHelperProvider`만 override하면 하위 그래프가 모두 따라옵니다.
// - 스토리지 핫스왑은 `SwitchableStorageHelper`가 내부 delegate를 바꾸는 방식이므로
//   Repository/UseCase 인스턴스는 재생성되지 않아도 항상 현재 스토리지를 사용합니다.
import 'dart:ui' show Locale;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/label/repository/label_repository.dart';
import '../../features/label/use_cases/label_use_cases.dart';
import '../../features/project/logic/project_validator.dart';
import '../../features/project/repository/project_repository.dart';
import '../../features/project/use_cases/edit_project_use_case.dart';
import '../../features/project/use_cases/project_use_cases.dart';
import '../../platform_helpers/files/local_file_store_factory.dart';
import '../../platform_helpers/folder/folder_access.dart';
import '../../platform_helpers/pickers/data_info_picker.dart';
import '../../platform_helpers/share/interface_share_helper.dart';
import '../../platform_helpers/storage/interface_storage_helper.dart';
import '../../features/sync/sync_tracker.dart';
import '../../platform_helpers/storage/switchable_storage_helper.dart';
import '../services/locale_service.dart';
import '../services/user_preference_service.dart';
import '../use_cases/app_use_cases.dart';

Never _mustOverride(String name) => throw UnimplementedError('$name must be overridden in the root ProviderScope (see bootstrap.dart).');

// ─────────────────────────────────────────────────────────────────────────────
// Runtime handles (root ProviderScope에서 override)
// ─────────────────────────────────────────────────────────────────────────────

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) => _mustOverride('firebaseAuthProvider'));

/// 기기(로컬) 스토리지. 동기화 엔진이 변경 기록 없이 직접 읽고 쓸 때 사용합니다.
final switchableStorageProvider = Provider<SwitchableStorageHelper>((ref) => _mustOverride('switchableStorageProvider'));

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) => _mustOverride('sharedPreferencesProvider'));

/// 기기(시스템) 로케일. 저장된 언어가 없을 때 기본값으로 사용합니다.
final systemLocaleProvider = Provider<Locale>((ref) => const Locale('en'));

final shareHelperProvider = Provider<ShareHelperInterface>((ref) => _mustOverride('shareHelperProvider'));

// ─────────────────────────────────────────────────────────────────────────────
// Storage → Repository → UseCase
// ─────────────────────────────────────────────────────────────────────────────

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

final projectRepositoryProvider = Provider<ProjectRepository>(
  (ref) => ProjectRepository(storageHelper: ref.watch(storageHelperProvider), files: ref.watch(localFileStoreProvider)),
);

final labelRepositoryProvider = Provider<LabelRepository>((ref) => LabelRepository(storageHelper: ref.watch(storageHelperProvider)));

final labelUseCasesProvider = Provider<LabelUseCases>((ref) => LabelUseCases.from(ref.watch(labelRepositoryProvider), ref.watch(projectRepositoryProvider)));

final projectUseCasesProvider = Provider<ProjectUseCases>((ref) {
  final projectRepo = ref.watch(projectRepositoryProvider);
  final labelRepo = ref.watch(labelRepositoryProvider);
  final editor = EditProjectUseCase(projectRepository: projectRepo, labelRepository: labelRepo, validator: ProjectValidator());
  return ProjectUseCases.from(projectRepo, labelRepo: labelRepo, editor: editor);
});

final appUseCasesProvider = Provider<AppUseCases>(
  (ref) => AppUseCases.from(project: ref.watch(projectUseCasesProvider), label: ref.watch(labelUseCasesProvider)),
);

// ─────────────────────────────────────────────────────────────────────────────
// Preferences / Platform services
// ─────────────────────────────────────────────────────────────────────────────

final userPreferenceServiceProvider = Provider<UserPreferenceService>((ref) => UserPreferenceService(ref.watch(sharedPreferencesProvider)));

final localeServiceProvider = Provider<LocaleService>((ref) => LocaleService(ref.watch(sharedPreferencesProvider)));

/// 플랫폼 인지형 Picker (Web은 업로드 후 URL, Native는 절대경로)
final dataInfoPickerProvider = Provider<DataInfoPicker>((ref) => createDataInfoPicker());

/// 저장소 내용이 밖에서 바뀔 때(클라우드에서 받아 옴 등) 1씩 증가합니다.
/// 저장소 내용을 캐시하는 provider(프로젝트 목록, 진행률 요약)는 이것을 watch해 자동으로 다시 읽습니다.
class StorageRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final storageRevisionProvider = NotifierProvider<StorageRevision, int>(StorageRevision.new);

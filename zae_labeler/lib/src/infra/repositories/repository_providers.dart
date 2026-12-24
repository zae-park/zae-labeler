// lib/src/infra/repositories/repository_providers.dart
//
// 프로젝트·라벨 저장소 provider. 두 저장소는 서로 모르고 스토리지만 씁니다.
// 기능(project·label)은 이 provider로 저장소를 받아 유스케이스를 만듭니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../infra_providers.dart';
import 'label_repository.dart';
import 'project_repository.dart';

final projectRepositoryProvider = Provider<ProjectRepository>(
  (ref) => ProjectRepository(storageHelper: ref.watch(storageHelperProvider), files: ref.watch(localFileStoreProvider)),
);

final labelRepositoryProvider = Provider<LabelRepository>((ref) => LabelRepository(storageHelper: ref.watch(storageHelperProvider)));

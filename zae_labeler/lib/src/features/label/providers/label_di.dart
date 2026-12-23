// lib/src/features/label/providers/label_di.dart
//
// 라벨 저장소(Repository)와 유스케이스 provider. 저장소 provider에서 파생됩니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../infra/infra_providers.dart';
import '../../project/providers/project_di.dart';
import '../repository/label_repository.dart';
import '../use_cases/label_use_cases.dart';

final labelRepositoryProvider = Provider<LabelRepository>((ref) => LabelRepository(storageHelper: ref.watch(storageHelperProvider)));

final labelUseCasesProvider = Provider<LabelUseCases>((ref) => LabelUseCases.from(ref.watch(labelRepositoryProvider), ref.watch(projectRepositoryProvider)));

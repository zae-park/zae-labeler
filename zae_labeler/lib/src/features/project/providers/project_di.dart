// lib/src/features/project/providers/project_di.dart
//
// 프로젝트 유스케이스 provider. 저장소 provider(infra)에서 파생됩니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../infra/repositories/repository_providers.dart';
import '../logic/project_validator.dart';
import '../use_cases/edit_project_use_case.dart';
import '../use_cases/project_use_cases.dart';

export '../../../infra/repositories/repository_providers.dart' show projectRepositoryProvider;

final projectUseCasesProvider = Provider<ProjectUseCases>((ref) {
  final projectRepo = ref.watch(projectRepositoryProvider);
  final labelRepo = ref.watch(labelRepositoryProvider);
  final editor = EditProjectUseCase(projectRepository: projectRepo, labelRepository: labelRepo, validator: ProjectValidator());
  return ProjectUseCases.from(projectRepo, labelRepo: labelRepo, editor: editor);
});

// lib/src/features/label/providers/label_di.dart
//
// 라벨 유스케이스 provider. 저장소 provider(infra)에서 파생됩니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../infra/repositories/repository_providers.dart';
import '../use_cases/label_use_cases.dart';

export '../../../infra/repositories/repository_providers.dart' show labelRepositoryProvider;

final labelUseCasesProvider = Provider<LabelUseCases>((ref) => LabelUseCases.from(ref.watch(labelRepositoryProvider), ref.watch(projectRepositoryProvider)));

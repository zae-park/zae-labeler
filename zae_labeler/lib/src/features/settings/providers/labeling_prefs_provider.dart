// lib/src/features/settings/providers/labeling_prefs_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';

/// 라벨을 고르면 다음 항목으로 넘어갈지(분류·교차 분류). 바꾸면 바로 반영하고 저장합니다.
class AutoAdvanceNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(userPreferenceServiceProvider).autoAdvance;

  Future<void> set(bool enabled) async {
    if (state == enabled) return;
    state = enabled;
    await ref.read(userPreferenceServiceProvider).setAutoAdvance(enabled);
  }
}

final autoAdvanceProvider = NotifierProvider<AutoAdvanceNotifier, bool>(AutoAdvanceNotifier.new);

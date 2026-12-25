// lib/src/features/settings/application/labeling_prefs_provider.dart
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

/// 라벨링 종류별로 사용법 안내 띠를 닫았는지(종류 이름 집합). 처음 쓰는 종류에서만 띠가 보입니다.
class LabelingGuideSeenNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => ref.watch(userPreferenceServiceProvider).labelingGuideSeen;

  Future<void> markSeen(String kind) async {
    if (state.contains(kind)) return;
    state = {...state, kind};
    await ref.read(userPreferenceServiceProvider).setLabelingGuideSeen(state);
  }
}

final labelingGuideSeenProvider = NotifierProvider<LabelingGuideSeenNotifier, Set<String>>(LabelingGuideSeenNotifier.new);

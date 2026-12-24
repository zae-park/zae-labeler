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

/// 라벨링 화면 첫 사용 팁을 닫았는지. 닫으면 다시 보이지 않습니다.
class LabelingTipSeenNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(userPreferenceServiceProvider).labelingTipSeen;

  Future<void> dismiss() async {
    state = true;
    await ref.read(userPreferenceServiceProvider).setLabelingTipSeen();
  }
}

final labelingTipSeenProvider = NotifierProvider<LabelingTipSeenNotifier, bool>(LabelingTipSeenNotifier.new);

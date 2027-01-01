// lib/src/core/di/first_steps_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// 처음 쓰는 사람 안내에서 "해 봤음"·"닫았음"을 기억하는 이름들.
abstract final class FirstStep {
  /// 검수 화면을 열어 봄
  static const review = 'review';

  /// 내보내기를 한 번 마침
  static const export = 'export';

  /// 프로젝트 목록의 첫 걸음 카드를 닫음
  static const dismissed = 'dismissed';

  /// 화면별 처음 한 번 안내 띠를 닫음
  static const tipReview = 'tip:review';
  static const tipProject = 'tip:project';
}

/// 첫 걸음 기록(이 기기에만 저장). 바꾸면 바로 반영하고 저장합니다.
class FirstStepsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => ref.watch(userPreferenceServiceProvider).firstSteps;

  Future<void> mark(String step) async {
    if (state.contains(step)) return;
    state = {...state, step};
    await ref.read(userPreferenceServiceProvider).setFirstSteps(state);
  }

  /// 도움말에서 다시 보기: 카드 닫음만 되돌립니다(해 본 기록은 그대로).
  Future<void> reopen() async {
    if (!state.contains(FirstStep.dismissed)) return;
    state = {...state}..remove(FirstStep.dismissed);
    await ref.read(userPreferenceServiceProvider).setFirstSteps(state);
  }
}

final firstStepsProvider = NotifierProvider<FirstStepsNotifier, Set<String>>(FirstStepsNotifier.new);

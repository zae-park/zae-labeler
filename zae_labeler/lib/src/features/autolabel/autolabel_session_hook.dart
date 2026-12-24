// lib/src/features/autolabel/autolabel_session_hook.dart
//
// 로그아웃할 때: 공용 기기에서 남이 쓰지 않도록 자동 라벨링 API 키를 지웁니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session/session_hooks.dart';
import 'providers/auto_label_provider.dart';

class AutoLabelSessionHook extends SessionHook {
  const AutoLabelSessionHook();

  @override
  Future<void> afterSignOut(Ref ref) => ref.read(autoLabelSettingsProvider.notifier).forgetKey();
}

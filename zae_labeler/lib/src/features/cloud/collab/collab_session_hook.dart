// lib/src/features/cloud/collab/collab_session_hook.dart
//
// 이 기기 데이터를 지울 때: 공유 프로젝트 목록·불일치·설정 진행 기록도 지웁니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/session/session_hooks.dart';
import 'collab_data.dart';
import 'collab_providers.dart';
import 'label_disputes.dart';

class CollabSessionHook extends SessionHook {
  const CollabSessionHook();

  @override
  Future<void> clearLocal(Ref ref) async {
    await ref.read(sharedRegistryProvider.notifier).clear();
    await ref.read(labelDisputesProvider.notifier).clear();
    await ref.read(seenDisputesProvider.notifier).clear();
    await ref.read(collabSetupProvider.notifier).clear();
  }
}

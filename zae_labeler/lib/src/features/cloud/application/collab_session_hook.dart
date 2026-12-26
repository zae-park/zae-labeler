// lib/src/features/cloud/application/collab_session_hook.dart
//
// 이 기기 데이터를 지울 때: 공유 프로젝트 목록·불일치·설정 진행 기록·Drive 자동 보관 기록도 지웁니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth.dart';
import 'collab_data.dart';
import 'collab_providers.dart';
import 'drive_auto_backup.dart';
import 'label_disputes.dart';

class CollabSessionHook extends SessionHook {
  const CollabSessionHook();

  @override
  Future<void> clearLocal(Ref ref) async {
    await ref.read(sharedRegistryProvider.notifier).clear();
    await ref.read(labelDisputesProvider.notifier).clear();
    await ref.read(seenDisputesProvider.notifier).clear();
    await ref.read(collabSetupProvider.notifier).clear();
    await ref.read(driveAutoBackupProvider.notifier).forgetAll();
  }
}

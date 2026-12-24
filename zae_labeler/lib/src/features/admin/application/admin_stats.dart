// lib/src/features/admin/application/admin_stats.dart
//
// 운영자 화면에 보여 줄 개수. Firestore 개수 집계(count)만 쓰므로 문서 내용을 내려받지 않습니다.
// 규칙: 운영자(app_config/features.admins)만 shared_projects·invites를 목록 조회할 수 있습니다.
// 가입자 수는 클라이언트에서 알 수 없어 콘솔·일일 알림(GitHub 이슈)으로 확인합니다.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../cloud/cloud.dart';

@immutable
class AdminStats {
  final int sharedProjects;
  final int sharedActive7d;
  final int activeInvites;
  const AdminStats({required this.sharedProjects, required this.sharedActive7d, required this.activeInvites});
}

/// 규칙이 아직 배포되지 않아 운영자 조회가 거부됨
class AdminStatsDenied implements Exception {
  const AdminStatsDenied();
}

abstract class AdminStatsService {
  Future<AdminStats> load({required DateTime now});
}

class FirestoreAdminStatsService implements AdminStatsService {
  final FirebaseFirestore db;
  FirestoreAdminStatsService(this.db);

  Future<int> _count(Query<Map<String, dynamic>> q) async => (await q.count().get()).count ?? 0;

  @override
  Future<AdminStats> load({required DateTime now}) async {
    try {
      final shared = db.collection('shared_projects');
      final r = await Future.wait([
        _count(shared),
        _count(shared.where('updated_at', isGreaterThanOrEqualTo: Timestamp.fromDate(now.subtract(const Duration(days: 7))))),
        _count(db.collection('invites').where('expires_at', isGreaterThan: Timestamp.fromDate(now))),
      ]);
      return AdminStats(sharedProjects: r[0], sharedActive7d: r[1], activeInvites: r[2]);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw const AdminStatsDenied();
      rethrow;
    }
  }
}

final adminStatsServiceProvider = Provider<AdminStatsService>((ref) => FirestoreAdminStatsService(FirebaseFirestore.instance));

/// 운영자가 아니면 null
/// 규칙 미배포(거부)는 다시 시도해도 같으므로 자동 재시도하지 않습니다(새로 고침 버튼으로).
final adminStatsProvider = FutureProvider<AdminStats?>((ref) async {
  if (!ref.watch(isAdminProvider)) return null;
  return ref.watch(adminStatsServiceProvider).load(now: DateTime.now());
}, retry: (_, _) => null);

/// 운영자 화면의 바로 가기 주소
class AdminLinks {
  static const project = 'zae-labeler';
  static const repo = 'zae-park/zae-labeler';
  static const users = 'https://console.firebase.google.com/project/$project/authentication/users';
  static const firestore = 'https://console.firebase.google.com/project/$project/firestore/databases/-default-/data';
  static const features = '$firestore/~2Fapp_config~2Ffeatures';
  static const apis = 'https://console.cloud.google.com/apis/dashboard?project=$project';
  static const credentials = 'https://console.cloud.google.com/apis/credentials?project=$project';
  static const usage = 'https://console.firebase.google.com/project/$project/usage';
  static const digest = 'https://github.com/$repo/issues?q=label%3Adaily-digest';
  static const actions = 'https://github.com/$repo/actions';
}

// lib/src/features/cloud/application/app_features.dart
//
// 운영 중 켜고 끄는 기능 스위치와 기능 요청.
// - 스위치: Firestore `app_config/features` { collab_data: bool, admins: [uid] } (콘솔에서 수정, 앱은 읽기만)
//   읽지 못하면(문서 없음·규칙 미배포·오프라인) 꺼진 것으로 봅니다.
//   개발 중에는 `--dart-define=COLLAB_DATA=true`로 켤 수 있습니다(에뮬레이터 등).
// - 요청: 꺼진 기능을 사용자가 요청하면 `feature_requests/{feature}_{uid}`에 남기고,
//   운영자(admins)는 계정 메뉴의 "기능 요청"에서 봅니다.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/data_drive.dart';

import '../../auth/auth.dart';

@immutable
class AppFeatures {
  /// 공동 작업 데이터 파일 주고받기(소유자 Google Drive 폴더 공유, 비용 없음). 운영자가 켭니다.
  final bool collabData;

  /// 기능 요청을 볼 수 있는 운영자 uid
  final Set<String> admins;

  /// 로그인하지 않은 사용자도 의견을 보낼 수 있게(익명 계정). 남용되면 운영자가 끕니다.
  final bool anonymousFeedback;

  const AppFeatures({this.collabData = false, this.admins = const {}, this.anonymousFeedback = false});

  static const off = AppFeatures();

  factory AppFeatures.fromDoc(Map<String, dynamic>? d) {
    if (d == null) return off;
    final admins = d['admins'];
    return AppFeatures(
      collabData: d['collab_data'] == true,
      admins: admins is List ? {for (final a in admins) '$a'} : const {},
      anonymousFeedback: d['anonymous_feedback'] == true,
    );
  }
}

/// 개발용 강제 켜기
const _forceCollabData = bool.fromEnvironment('COLLAB_DATA');

final appFeaturesProvider = FutureProvider<AppFeatures>((ref) async {
  ref.watch(authProvider.select((a) => a.user?.uid)); // 로그인하면 다시 읽음(운영자 확인)
  AppFeatures f;
  try {
    final snap = await FirebaseFirestore.instance.doc('app_config/features').get().timeout(const Duration(seconds: 8));
    f = AppFeatures.fromDoc(snap.data());
  } catch (e) {
    debugPrint('ℹ️ [AppFeatures] 기능 스위치를 읽지 못해 기본값(꺼짐)을 씁니다: $e');
    f = AppFeatures.off;
  }
  return _forceCollabData ? AppFeatures(collabData: true, admins: f.admins) : f;
});

/// 공동 작업 데이터 공유를 쓸 수 있는지(읽는 중이면 false)
/// 데이터 파일 주고받기(Google Drive)를 이 기기에서 쓸 수 있는지(웹 + Drive 설정, 멤버가 피커로 파일을 골라야 함)
final collabDataEnabledProvider = Provider<bool>((ref) => ref.watch(dataDriveProvider).canPick);

/// 지금 사용자가 운영자인지
final isAdminProvider = Provider<bool>((ref) {
  final uid = ref.watch(authProvider.select((a) => a.user?.uid));
  return uid != null && (ref.watch(appFeaturesProvider).value?.admins.contains(uid) ?? false);
});

@immutable
class FeatureRequest {
  final String feature;
  final String uid;
  final String name;
  final String email;
  final String projectName;
  final String note;
  final DateTime? requestedAt;

  const FeatureRequest({required this.feature, required this.uid, this.name = '', this.email = '', this.projectName = '', this.note = '', this.requestedAt});

  static FeatureRequest fromDoc(Map<String, dynamic> d) {
    final at = d['requested_at'];
    return FeatureRequest(
      feature: '${d['feature'] ?? ''}',
      uid: '${d['uid'] ?? ''}',
      name: '${d['name'] ?? ''}',
      email: '${d['email'] ?? ''}',
      projectName: '${d['project_name'] ?? ''}',
      note: '${d['note'] ?? ''}',
      requestedAt: at is Timestamp ? at.toDate() : (at is DateTime ? at : null),
    );
  }
}

/// 기능 요청 저장소. 테스트에서는 메모리 구현으로 바꿉니다.
abstract class FeatureRequestService {
  Future<void> request(FeatureRequest r);
  Future<bool> hasRequested(String feature, String uid);

  /// 운영자만
  Future<List<FeatureRequest>> list();
  Future<void> dismiss(FeatureRequest r);
}

class FirestoreFeatureRequestService implements FeatureRequestService {
  CollectionReference<Map<String, dynamic>> get _col => FirebaseFirestore.instance.collection('feature_requests');

  @override
  Future<void> request(FeatureRequest r) => _col.doc('${r.feature}_${r.uid}').set({
    'feature': r.feature,
    'uid': r.uid,
    'name': r.name,
    'email': r.email,
    if (r.projectName.isNotEmpty) 'project_name': r.projectName,
    if (r.note.isNotEmpty) 'note': r.note,
    'requested_at': FieldValue.serverTimestamp(),
  });

  @override
  Future<bool> hasRequested(String feature, String uid) async {
    try {
      return (await _col.doc('${feature}_$uid').get()).exists;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<FeatureRequest>> list() async {
    final snap = await _col.orderBy('requested_at', descending: true).limit(200).get();
    return [for (final d in snap.docs) FeatureRequest.fromDoc(d.data())];
  }

  @override
  Future<void> dismiss(FeatureRequest r) => _col.doc('${r.feature}_${r.uid}').delete();
}

final featureRequestServiceProvider = Provider<FeatureRequestService>((ref) => FirestoreFeatureRequestService());

/// 운영자용 요청 목록(운영자가 아니면 빈 목록)
final featureRequestsProvider = FutureProvider<List<FeatureRequest>>((ref) async {
  if (!ref.watch(isAdminProvider)) return const [];
  try {
    return await ref.watch(featureRequestServiceProvider).list();
  } catch (e) {
    debugPrint('⚠️ [FeatureRequests] $e');
    return const [];
  }
});

/// 지금 사용자가 이 기능을 이미 요청했는지
final hasRequestedProvider = FutureProvider.family<bool, String>((ref, feature) async {
  final uid = ref.watch(authProvider.select((a) => a.user?.uid));
  if (uid == null) return false;
  return ref.watch(featureRequestServiceProvider).hasRequested(feature, uid);
});

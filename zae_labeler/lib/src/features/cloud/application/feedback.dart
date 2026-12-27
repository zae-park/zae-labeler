// lib/src/features/cloud/application/feedback.dart
//
// 사용자 의견·기능 요청(feedback 컬렉션). 로그인한 사용자가 보내고 운영자만 읽습니다.
// 운영자 알림: 일일 알림(ops/daily_digest)이 새 의견 개수를 GitHub 이슈로 알립니다(내용은 이슈에 쓰지 않음).
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_features.dart';

enum FeedbackKind { feature, problem, other }

/// 화면에서 미리 고른 주제(예: 데스크톱 Drive). 규칙이 아는 값만 씁니다.
abstract final class FeedbackTopic {
  static const desktopDrive = 'desktop_drive';
  static const ai = 'ai';
}

@immutable
class FeedbackEntry {
  final String id;
  final String uid;
  final String email;
  final FeedbackKind kind;
  final String text;
  final String topic;
  final String platform;
  final String lang;
  final DateTime? createdAt;

  const FeedbackEntry({
    this.id = '',
    required this.uid,
    this.email = '',
    required this.kind,
    required this.text,
    this.topic = '',
    this.platform = '',
    this.lang = '',
    this.createdAt,
  });

  static const maxText = 1000;

  static FeedbackEntry fromDoc(String id, Map<String, dynamic> d) {
    final at = d['created_at'];
    return FeedbackEntry(
      id: id,
      uid: '${d['uid'] ?? ''}',
      email: '${d['email'] ?? ''}',
      kind: FeedbackKind.values.where((k) => k.name == d['kind']).firstOrNull ?? FeedbackKind.other,
      text: '${d['text'] ?? ''}',
      topic: '${d['topic'] ?? ''}',
      platform: '${d['platform'] ?? ''}',
      lang: '${d['lang'] ?? ''}',
      createdAt: at is Timestamp ? at.toDate() : null,
    );
  }
}

abstract class FeedbackService {
  Future<void> send(FeedbackEntry e);

  /// 운영자만
  Future<List<FeedbackEntry>> list();
  Future<void> dismiss(FeedbackEntry e);
}

class FirestoreFeedbackService implements FeedbackService {
  CollectionReference<Map<String, dynamic>> get _col => FirebaseFirestore.instance.collection('feedback');

  @override
  Future<void> send(FeedbackEntry e) => _col.add({
    'uid': e.uid,
    if (e.email.isNotEmpty) 'email': e.email,
    'kind': e.kind.name,
    'text': e.text,
    if (e.topic.isNotEmpty) 'topic': e.topic,
    if (e.platform.isNotEmpty) 'platform': e.platform,
    if (e.lang.isNotEmpty) 'lang': e.lang,
    'created_at': FieldValue.serverTimestamp(),
  });

  @override
  Future<List<FeedbackEntry>> list() async {
    final snap = await _col.orderBy('created_at', descending: true).limit(100).get();
    return [for (final d in snap.docs) FeedbackEntry.fromDoc(d.id, d.data())];
  }

  @override
  Future<void> dismiss(FeedbackEntry e) => _col.doc(e.id).delete();
}

final feedbackServiceProvider = Provider<FeedbackService>((ref) => FirestoreFeedbackService());

/// 운영자용 의견 목록(운영자가 아니면 빈 목록)
final feedbackListProvider = FutureProvider<List<FeedbackEntry>>((ref) async {
  if (!ref.watch(isAdminProvider)) return const [];
  try {
    return await ref.watch(feedbackServiceProvider).list();
  } catch (e) {
    debugPrint('⚠️ [Feedback] $e');
    return const [];
  }
});

/// 지금 기기 종류(의견에 함께 보냄)
String feedbackPlatform() => kIsWeb ? 'web' : defaultTargetPlatform.name;

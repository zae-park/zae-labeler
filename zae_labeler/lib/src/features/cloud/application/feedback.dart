// lib/src/features/cloud/application/feedback.dart
//
// 사용자 의견·기능 요청(feedback 컬렉션). 로그인한 사용자가 보내고, 운영자와 보낸 사람만 읽습니다.
// 운영자는 처리 상태와 한 줄 답을 남기고, 보낸 사람은 마이페이지 "내 의견"에서 봅니다.
// 운영자 알림: 일일 알림(ops/daily_digest)이 새 의견 개수를 GitHub 이슈로 알립니다(내용은 이슈에 쓰지 않음).
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth.dart';
import 'app_features.dart';

enum FeedbackKind { feature, problem, other }

/// 처리 상태. 문서에 없으면 받음(received).
enum FeedbackStatus { received, reviewing, planned, done, declined }

/// 화면에서 미리 고른 주제. 규칙(firestore.rules)이 아는 값만 씁니다.
abstract final class FeedbackTopic {
  static const desktopDrive = 'desktop_drive';
  static const ai = 'ai';
  static const dataFormat = 'data_format';
  static const exportFormat = 'export_format';
  static const importFormat = 'import_format';
  static const labelingMode = 'labeling_mode';
  static const error = 'error';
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
  final FeedbackStatus status;

  /// 운영자의 한 줄 답
  final String reply;
  final DateTime? updatedAt;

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
    this.status = FeedbackStatus.received,
    this.reply = '',
    this.updatedAt,
  });

  static const maxText = 1000;
  static const maxReply = 500;

  /// 운영자가 아직 손대지 않은 의견
  bool get isNew => status == FeedbackStatus.received && reply.isEmpty;

  static FeedbackEntry fromDoc(String id, Map<String, dynamic> d) {
    final at = d['created_at'];
    final up = d['updated_at'];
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
      status: FeedbackStatus.values.where((k) => k.name == d['status']).firstOrNull ?? FeedbackStatus.received,
      reply: '${d['reply'] ?? ''}',
      updatedAt: up is Timestamp ? up.toDate() : null,
    );
  }
}

enum FeedbackSendResult {
  sent,

  /// 같은 사람이 같은 글을 이미 보냄(다시 저장하지 않아 알림도 한 번만)
  duplicate,
}

/// 같은 사람·같은 글이면 같은 문서 id: 두 번 보내도 한 건만 남습니다(규칙이 덮어쓰기를 막음).
String feedbackDocId(String uid, FeedbackKind kind, String topic, String text) {
  final norm = '${kind.name}|$topic|${text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ')}';
  var h = 0x811c9dc5; // FNV-1a 32비트
  for (final c in norm.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return '${uid}_${h.toRadixString(16).padLeft(8, '0')}';
}

abstract class FeedbackService {
  /// [anonymous]: 로그인하지 않은 사용자. 이 기기 전용 익명 계정(앱 로그인과 따로)으로 보내고, [FeedbackEntry.uid]는 무시합니다.
  Future<FeedbackSendResult> send(FeedbackEntry e, {bool anonymous = false});

  /// 보낸 사람 본인의 최근 의견(최대 20건, 최신순)
  Future<List<FeedbackEntry>> mine(String uid, {bool anonymous = false});

  /// 이 기기에서 익명으로 보낸 적이 있으면 그 uid(새로 만들지 않음)
  Future<String?> anonymousUid();

  /// 운영자만
  Future<List<FeedbackEntry>> list();
  Future<void> dismiss(FeedbackEntry e);

  /// 운영자만: 상태와 답을 바꿉니다.
  Future<void> respond(FeedbackEntry e, {required FeedbackStatus status, required String reply});
}

class FirestoreFeedbackService implements FeedbackService {
  CollectionReference<Map<String, dynamic>> get _col => FirebaseFirestore.instance.collection('feedback');

  /// 익명 의견용 Firebase 앱(이름이 다른 두 번째 앱): 앱의 로그인 상태를 건드리지 않습니다.
  static const _anonAppName = 'feedback-guest';
  Future<FirebaseApp> _anonApp() async {
    for (final a in Firebase.apps) {
      if (a.name == _anonAppName) return a;
    }
    return Firebase.initializeApp(name: _anonAppName, options: Firebase.app().options);
  }

  Future<(FirebaseFirestore, String)> _anon({required bool create}) async {
    final app = await _anonApp();
    final auth = FirebaseAuth.instanceFor(app: app);
    var user = auth.currentUser;
    if (user == null && create) user = (await auth.signInAnonymously()).user;
    return (FirebaseFirestore.instanceFor(app: app), user?.uid ?? '');
  }

  @override
  Future<String?> anonymousUid() async {
    final (_, uid) = await _anon(create: false);
    return uid.isEmpty ? null : uid;
  }

  @override
  Future<FeedbackSendResult> send(FeedbackEntry e, {bool anonymous = false}) async {
    final (db, uid) = anonymous ? await _anon(create: true) : (FirebaseFirestore.instance, e.uid);
    final col = db.collection('feedback');
    final ref = col.doc(feedbackDocId(uid, e.kind, e.topic, e.text));
    // 본인 문서는 읽을 수 있으므로, 이미 있으면 다시 쓰지 않습니다(덮어쓰기는 규칙이 막음).
    try {
      if ((await ref.get()).exists) return FeedbackSendResult.duplicate;
    } on FirebaseException catch (err) {
      if (err.code != 'permission-denied') rethrow; // 없는 문서는 읽기 규칙상 거부될 수 있음
    }
    final data = {
      'uid': uid,
      if (!anonymous && e.email.isNotEmpty) 'email': e.email,
      'kind': e.kind.name,
      'text': e.text,
      if (e.topic.isNotEmpty) 'topic': e.topic,
      if (e.platform.isNotEmpty) 'platform': e.platform,
      if (e.lang.isNotEmpty) 'lang': e.lang,
      'created_at': FieldValue.serverTimestamp(),
    };
    if (!anonymous) {
      await ref.set(data);
    } else {
      // 익명은 1분에 한 건: 보낸 시각을 같은 묶음으로 남기고 규칙이 간격을 확인합니다.
      final batch = db.batch()
        ..set(db.doc('feedback_limits/$uid'), {'last_at': FieldValue.serverTimestamp()})
        ..set(ref, data);
      await batch.commit();
    }
    return FeedbackSendResult.sent;
  }

  @override
  Future<List<FeedbackEntry>> list() async {
    final snap = await _col.orderBy('created_at', descending: true).limit(100).get();
    return [for (final d in snap.docs) FeedbackEntry.fromDoc(d.id, d.data())];
  }

  @override
  Future<List<FeedbackEntry>> mine(String uid, {bool anonymous = false}) async {
    final col = anonymous ? (await _anon(create: false)).$1.collection('feedback') : _col;
    // uid 하나로만 걸러 복합 색인이 필요 없게 하고, 정렬은 여기서 합니다.
    final snap = await col.where('uid', isEqualTo: uid).limit(50).get();
    return sortFeedback([for (final d in snap.docs) FeedbackEntry.fromDoc(d.id, d.data())]).take(20).toList();
  }

  @override
  Future<void> dismiss(FeedbackEntry e) => _col.doc(e.id).delete();

  @override
  Future<void> respond(FeedbackEntry e, {required FeedbackStatus status, required String reply}) => _col.doc(e.id).update({
    'status': status.name,
    'reply': reply.length > FeedbackEntry.maxReply ? reply.substring(0, FeedbackEntry.maxReply) : reply,
    'updated_at': FieldValue.serverTimestamp(),
  });
}

/// 최신순(만든 시각이 없으면 맨 앞: 방금 보낸 것)
List<FeedbackEntry> sortFeedback(List<FeedbackEntry> list) {
  final out = [...list];
  out.sort((a, b) {
    final x = a.createdAt, y = b.createdAt;
    if (x == null || y == null) return x == null ? (y == null ? 0 : -1) : 1;
    return y.compareTo(x);
  });
  return out;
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

/// 내가 보낸 의견(로그인하지 않았으면 빈 목록). 마이페이지를 열 때만 읽습니다.
final myFeedbackProvider = FutureProvider.autoDispose<List<FeedbackEntry>>((ref) async {
  final uid = ref.watch(authProvider.select((a) => a.user?.uid));
  final service = ref.watch(feedbackServiceProvider);
  try {
    if (uid == null) {
      // 로그인하지 않았으면 이 기기에서 익명으로 보낸 의견
      final anon = await service.anonymousUid();
      return anon == null ? const [] : await service.mine(anon, anonymous: true);
    }
    return await service.mine(uid);
  } catch (e) {
    debugPrint('⚠️ [Feedback] mine: $e');
    return const [];
  }
});

/// 지금 기기 종류(의견에 함께 보냄)
String feedbackPlatform() => kIsWeb ? 'web' : defaultTargetPlatform.name;

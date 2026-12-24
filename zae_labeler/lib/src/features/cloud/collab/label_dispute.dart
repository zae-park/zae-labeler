// lib/src/features/cloud/collab/label_dispute.dart
//
// 공동 작업 "의견 불일치". 같은 항목을 멤버끼리 다르게 라벨링하면 공유 프로젝트에 기록합니다.
// - 서버에 먼저 올라간 값이 그대로 남고(나중 값이 자동으로 이기지 않음), 나중 값은 여기 후보로 들어갑니다.
// - 소유자·검수자가 후보를 나란히 보고 하나를 고르거나 직접 고쳐 확정합니다(메모를 남길 수 있음).
// - 확정하기 전까지 이 항목은 "검수 대기"이고, 내보내기에서 뺄 수 있습니다.
//
// Firestore: shared_projects/{pid}/disputes/{docId}
//   { item_id, kind: 'conflict'|'check', status: 'open'|'resolved', entries: {uid: 동기화 엔트리},
//     created_at, updated_at, resolved_by?, chosen?, note? }
import 'dart:convert';

import 'package:flutter/foundation.dart';

enum DisputeKind {
  /// 동기화 중에 찾은 충돌
  conflict,

  /// 이중 라벨링(검수용 표본) 비교
  check;

  static DisputeKind parse(Object? v) => DisputeKind.values.where((k) => k.name == v).firstOrNull ?? DisputeKind.conflict;
}

@immutable
class LabelDispute {
  /// 사용자가 값을 직접 고쳐 확정했을 때의 [chosen]
  static const custom = 'custom';

  /// 이중 라벨링에서 두 라벨이 같아 저절로 끝났을 때의 [chosen]
  static const agree = 'agree';

  final String itemId;
  final DisputeKind kind;

  /// 확정했는지
  final bool resolved;

  /// uid → 그 사람의 라벨(동기화 엔트리 형식: data_id, mode, labeled_at, label_data …)
  final Map<String, Map<String, dynamic>> entries;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? resolvedBy;

  /// 고른 후보의 uid, 또는 [custom]
  final String? chosen;
  final String note;

  const LabelDispute({
    required this.itemId,
    this.kind = DisputeKind.conflict,
    this.resolved = false,
    required this.entries,
    required this.createdAt,
    required this.updatedAt,
    this.resolvedBy,
    this.chosen,
    this.note = '',
  });

  bool get open => !resolved;

  /// 이중 라벨링에서 두 라벨이 같았음
  bool get agreedCheck => kind == DisputeKind.check && chosen == agree;

  /// Firestore 문서 id(항목 id를 base64url로, 패딩 없이)
  static String docIdOf(String itemId) => base64Url.encode(utf8.encode(itemId)).replaceAll('=', '');

  String get docId => docIdOf(itemId);

  static DateTime _at(Map<String, dynamic> e) => DateTime.tryParse('${e['labeled_at']}') ?? DateTime.fromMillisecondsSinceEpoch(0);

  /// 후보를 라벨링한 순서대로(먼저 한 사람이 앞)
  List<MapEntry<String, Map<String, dynamic>>> get ordered => entries.entries.toList()..sort((a, b) => _at(a.value).compareTo(_at(b.value)));

  /// 후보끼리 라벨 내용이 모두 같은지(이중 라벨링에서 일치)
  bool get agreed {
    final vals = {for (final e in entries.values) jsonEncode(_sorted(e['label_data']))};
    return entries.length >= 2 && vals.length == 1;
  }

  static Object? _sorted(Object? v) => switch (v) {
    final Map m => {for (final k in (m.keys.map((k) => '$k').toList()..sort())) k: _sorted(m[k])},
    final List l => [for (final x in l) _sorted(x)],
    _ => v,
  };

  LabelDispute copyWith({
    Map<String, Map<String, dynamic>>? entries,
    bool? resolved,
    DateTime? updatedAt,
    String? resolvedBy,
    String? chosen,
    String? note,
    bool clearResolution = false,
  }) => LabelDispute(
    itemId: itemId,
    kind: kind,
    resolved: resolved ?? this.resolved,
    entries: entries ?? this.entries,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    resolvedBy: clearResolution ? null : (resolvedBy ?? this.resolvedBy),
    chosen: clearResolution ? null : (chosen ?? this.chosen),
    note: clearResolution ? '' : (note ?? this.note),
  );

  /// 저장용 JSON(시각은 ISO 문자열). Firestore 구현은 시각만 바꿔 씁니다.
  Map<String, dynamic> toJson() => {
    'item_id': itemId,
    'kind': kind.name,
    'status': resolved ? 'resolved' : 'open',
    'entries': entries,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    if (resolvedBy != null) 'resolved_by': resolvedBy,
    if (chosen != null) 'chosen': chosen,
    if (note.isNotEmpty) 'note': note,
  };

  static DateTime? _time(Object? v) {
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v);
    if (v is num) return DateTime.fromMillisecondsSinceEpoch(v.toInt());
    try {
      // Firestore Timestamp(의존성을 두지 않으려고 동적으로)
      return (v as dynamic).toDate() as DateTime;
    } catch (_) {
      return null;
    }
  }

  static LabelDispute? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['item_id'];
    final raw = j['entries'];
    if (id is! String || raw is! Map) return null;
    final now = DateTime.now();
    final created = _time(j['created_at']);
    final note = j['note'];
    return LabelDispute(
      itemId: id,
      kind: DisputeKind.parse(j['kind']),
      resolved: j['status'] == 'resolved',
      entries: {
        for (final e in raw.entries)
          if (e.value is Map) '${e.key}': Map<String, dynamic>.from(e.value as Map),
      },
      createdAt: created ?? now,
      updatedAt: _time(j['updated_at']) ?? created ?? now,
      resolvedBy: j['resolved_by'] is String ? j['resolved_by'] as String : null,
      chosen: j['chosen'] is String ? j['chosen'] as String : null,
      note: note is String ? note : '',
    );
  }

  /// 짧은 미리보기(분류처럼 값이 단순한 라벨만). 복잡한 라벨이면 null.
  static String? preview(Map<String, dynamic> entry) {
    final data = entry['label_data'];
    if (data is! Map) return null;
    final v = data['label'] ?? data['labels'] ?? data['class'];
    if (v is String && v.isNotEmpty) return v;
    if (v is bool || v is num) return '$v';
    if (v is List && v.every((e) => e is String || e is num || e is bool)) return v.isEmpty ? null : v.join(', ');
    return null;
  }
}

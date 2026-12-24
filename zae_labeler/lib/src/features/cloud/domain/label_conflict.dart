// lib/src/features/cloud/domain/label_conflict.dart
//
// 같은 항목을 두 사람이 마지막 동기화 이후 서로 다르게 라벨링한 경우(충돌), 또는 이중 라벨링 표본의 두 라벨.
// 공동 작업에서는 서버 값을 두고 이 기록을 "의견 불일치"로 공유합니다(collab/dispute_service.dart).
import 'package:flutter/foundation.dart';

@immutable
class LabelConflict {
  final String dataId;

  /// 이 기기의 라벨(동기화 엔트리 형식: data_id, mode, labeled_at, label_data …)
  final Map<String, dynamic> mine;

  /// 다른 멤버의 라벨
  final Map<String, dynamic> theirs;

  /// 다른 멤버 uid
  final String by;

  final DateTime detectedAt;

  /// 이중 라벨링 표본에서 두 번째 라벨이 들어온 것(같아도 기록)
  final bool check;

  const LabelConflict({required this.dataId, required this.mine, required this.theirs, required this.by, required this.detectedAt, this.check = false});

  static DateTime _at(Map<String, dynamic> e) => DateTime.tryParse('${e['labeled_at']}') ?? DateTime.fromMillisecondsSinceEpoch(0);

  /// 동기화가 고른 쪽(나중에 라벨링한 값). 같은 시각이면 원격.
  bool get mineWon => _at(mine).isAfter(_at(theirs));

  Map<String, dynamic> toJson() => {'data_id': dataId, 'mine': mine, 'theirs': theirs, 'by': by, 'detected_at': detectedAt.toIso8601String()};

  static LabelConflict? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['data_id'];
    final mine = j['mine'];
    final theirs = j['theirs'];
    if (id is! String || mine is! Map || theirs is! Map) return null;
    return LabelConflict(
      dataId: id,
      mine: Map<String, dynamic>.from(mine),
      theirs: Map<String, dynamic>.from(theirs),
      by: '${j['by'] ?? ''}',
      detectedAt: DateTime.tryParse('${j['detected_at']}') ?? DateTime.now(),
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

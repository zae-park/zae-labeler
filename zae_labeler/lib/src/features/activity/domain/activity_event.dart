// lib/src/features/activity/domain/activity_event.dart
import 'package:uuid/uuid.dart';

/// 작업 이력 종류
enum ActivityType {
  /// 라벨을 붙이거나 고침
  labeled,

  /// 라벨을 지움
  cleared,

  /// 검수: 확인
  reviewApproved,

  /// 검수: 수정 필요
  reviewNeedsFix,

  /// 검수: AI 제안(예측 가져오기·자동 라벨링이 붙인 표시)
  reviewAiSuggested,

  /// 검수 표시를 지움
  reviewCleared,

  /// 예측 결과 파일을 가져옴
  predictionsImported,

  /// PC 에이전트가 라벨을 바꿈
  agentLabeled,
}

/// 작업한 사람. 로그인하지 않았으면 [local](이 기기).
///
/// 공동 작업 시 같은 사람의 기록을 묶는 기준은 [id](로그인 계정 uid)입니다.
class ActivityActor {
  final String id;
  final String name;

  const ActivityActor({required this.id, required this.name});

  static const local = ActivityActor(id: 'local', name: '');

  /// PC 에이전트(MCP 브릿지)가 한 작업
  static const agent = ActivityActor(id: 'agent', name: '');

  bool get isLocal => id == local.id;
  bool get isAgent => id == agent.id;

  Map<String, dynamic> toJson() => {'id': id, if (name.isNotEmpty) 'n': name};

  factory ActivityActor.fromJson(Map<String, dynamic> j) => ActivityActor(id: '${j['id'] ?? 'local'}', name: '${j['n'] ?? ''}');

  @override
  bool operator ==(Object other) => other is ActivityActor && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// 작업 이력 한 건(추가만 하는 기록).
///
/// [id]는 기기마다 겹치지 않으므로, 나중에 여러 사람의 이력을 합칠 때 중복 없이 합칠 수 있습니다.
class ActivityEvent {
  final String id;
  final DateTime at;
  final ActivityActor actor;
  final ActivityType type;

  /// 대상 항목(dataId, 교차 분류는 pairId). 여러 항목을 한 번에 바꾼 기록이면 null.
  final String? itemId;

  /// 보여줄 이름(파일명 등)
  final String? itemName;

  /// 한 번에 바꾼 항목 수(1건이면 1)
  final int count;

  /// 덧붙임(수정 필요 메모, 가져온 파일 이름 등)
  final String? detail;

  const ActivityEvent({required this.id, required this.at, required this.actor, required this.type, this.itemId, this.itemName, this.count = 1, this.detail});

  factory ActivityEvent.create({
    required ActivityActor actor,
    required ActivityType type,
    String? itemId,
    String? itemName,
    int count = 1,
    String? detail,
    DateTime? at,
  }) => ActivityEvent(
    id: const Uuid().v4(),
    at: at ?? DateTime.now(),
    actor: actor,
    type: type,
    itemId: itemId,
    itemName: itemName,
    count: count,
    detail: detail,
  );

  ActivityEvent copyWith({DateTime? at, ActivityType? type, int? count, String? detail}) => ActivityEvent(
    id: id,
    at: at ?? this.at,
    actor: actor,
    type: type ?? this.type,
    itemId: itemId,
    itemName: itemName,
    count: count ?? this.count,
    detail: detail ?? this.detail,
  );

  bool get isReview => type.name.startsWith('review');

  Map<String, dynamic> toJson() => {
    'id': id,
    'at': at.toUtc().toIso8601String(),
    'a': actor.toJson(),
    't': type.name,
    if (itemId != null) 'i': itemId,
    if (itemName != null) 'n': itemName,
    if (count != 1) 'c': count,
    if (detail != null && detail!.isNotEmpty) 'd': detail,
  };

  static ActivityEvent? fromJson(Map<String, dynamic> j) {
    final type = ActivityType.values.where((t) => t.name == j['t']).firstOrNull;
    final at = DateTime.tryParse('${j['at']}');
    if (type == null || at == null) return null;
    return ActivityEvent(
      id: '${j['id']}',
      at: at.toLocal(),
      actor: j['a'] is Map ? ActivityActor.fromJson(Map<String, dynamic>.from(j['a'] as Map)) : ActivityActor.local,
      type: type,
      itemId: j['i'] as String?,
      itemName: j['n'] as String?,
      count: (j['c'] as num?)?.toInt() ?? 1,
      detail: j['d'] as String?,
    );
  }
}

/// 하루가 끝날 때의 진행 상황(그날 마지막으로 본 값).
class ProgressPoint {
  final DateTime day;
  final int complete;
  final int warning;
  final int total;

  const ProgressPoint({required this.day, required this.complete, required this.warning, required this.total});

  Map<String, dynamic> toJson() => {'c': complete, 'w': warning, 't': total};

  factory ProgressPoint.fromJson(DateTime day, Map<String, dynamic> j) =>
      ProgressPoint(day: day, complete: (j['c'] as num?)?.toInt() ?? 0, warning: (j['w'] as num?)?.toInt() ?? 0, total: (j['t'] as num?)?.toInt() ?? 0);
}

String dayKey(DateTime t) => '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

String monthKey(DateTime t) => dayKey(t).substring(0, 7);

// lib/src/features/activity/data/activity_log.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../domain/activity_event.dart';

/// 프로젝트 하나의 이력 묶음(화면용).
class ActivityHistory {
  /// 최신순
  final List<ActivityEvent> events;

  /// 날짜순(오래된 것부터)
  final List<ProgressPoint> progress;

  /// 더 오래된 달의 기록이 남아 있는지
  final bool hasMore;

  const ActivityHistory({required this.events, required this.progress, required this.hasMore});

  static const empty = ActivityHistory(events: [], progress: [], hasMore: false);

  DateTime? get lastAt => events.isEmpty ? null : events.first.at;
}

class _Index {
  final Set<String> months;
  final Map<String, ProgressPoint> daily;
  DateTime? lastAt;
  ActivityActor? lastActor;

  /// 이 프로젝트에서 작업한 사람(id → 이름). 검색에 씁니다. null이면 예전 형식이라 아직 모읍니다.
  Map<String, String>? actors;

  _Index({Set<String>? months, Map<String, ProgressPoint>? daily, this.lastAt, this.lastActor, this.actors}) : months = months ?? {}, daily = daily ?? {};

  void addActor(ActivityActor a) => (actors ??= {})[a.id] = a.name.isNotEmpty ? a.name : (actors?[a.id] ?? '');

  Map<String, dynamic> toJson() => {
    'v': 1,
    'months': (months.toList()..sort()),
    'daily': {for (final e in daily.entries) e.key: e.value.toJson()},
    if (lastAt != null) 'lastAt': lastAt!.toUtc().toIso8601String(),
    if (lastActor != null) 'lastActor': lastActor!.toJson(),
    if (actors != null) 'actors': actors,
  };

  factory _Index.fromJson(Map<String, dynamic> j) => _Index(
    months: {for (final m in (j['months'] as List? ?? const [])) '$m'},
    daily: {
      for (final e in (j['daily'] as Map? ?? const {}).entries)
        if (DateTime.tryParse('${e.key}') case final day?) '${e.key}': ProgressPoint.fromJson(day, Map<String, dynamic>.from(e.value as Map)),
    },
    lastAt: DateTime.tryParse('${j['lastAt']}')?.toLocal(),
    lastActor: j['lastActor'] is Map ? ActivityActor.fromJson(Map<String, dynamic>.from(j['lastActor'] as Map)) : null,
    actors: j['actors'] is Map ? {for (final e in (j['actors'] as Map).entries) '${e.key}': '${e.value}'} : null,
  );
}

class _ProjectLog {
  _Index? index;
  final Map<String, List<ActivityEvent>> months = {};
  final Set<String> dirtyMonths = {};
  bool dirtyIndex = false;
  Future<void> chain = Future.value();
}

/// 📜 프로젝트별 작업 이력(추가만 하는 기록) + 하루 단위 진행 스냅샷.
///
/// - 기기 내 저장소([LocalFileStore])에 **달 단위**로 나눠 보관합니다(웹: IndexedDB). 기록이 쌓여도 한 번에 쓰는 양은 이번 달 분량뿐입니다.
/// - 짧은 시간 안에 같은 사람이 같은 항목을 여러 번 고치면(브러시로 여러 번 칠하기 등) 한 건으로 합칩니다([coalesceWindow]).
/// - 쓰기는 모아서 [flushDelay] 뒤에 한 번 합니다. 화면을 닫기 전에는 [flush]를 부르세요.
/// - 모든 기록에 작업자([ActivityActor])와 겹치지 않는 id가 있어, 공동 작업 시 여러 사람의 이력을 그대로 합칠 수 있습니다.
class ActivityLog extends ChangeNotifier {
  final LocalFileStore store;
  final Duration flushDelay;
  final Duration coalesceWindow;

  ActivityLog(this.store, {this.flushDelay = const Duration(milliseconds: 1500), this.coalesceWindow = const Duration(minutes: 2)});

  final Map<String, _ProjectLog> _logs = {};
  Timer? _timer;
  bool _disposed = false;

  static String indexKey(String projectId) => 'activity:$projectId:index';
  static String monthStoreKey(String projectId, String month) => 'activity:$projectId:$month';

  _ProjectLog _log(String projectId) => _logs.putIfAbsent(projectId, _ProjectLog.new);

  /// 같은 프로젝트의 작업은 순서대로 처리합니다(동시에 읽고 쓰다 기록이 사라지지 않도록).
  Future<T> _serial<T>(String projectId, Future<T> Function(_ProjectLog log) body) {
    final log = _log(projectId);
    final result = log.chain.then((_) => body(log));
    log.chain = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<_Index> _ensureIndex(String projectId, _ProjectLog log) async {
    if (log.index != null) return log.index!;
    _Index index;
    try {
      final bytes = await store.get(indexKey(projectId));
      index = bytes == null ? _Index(actors: {}) : _Index.fromJson(jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('[ActivityLog] index read failed ($projectId): $e');
      index = _Index();
    }
    return log.index = index;
  }

  Future<List<ActivityEvent>> _ensureMonth(String projectId, _ProjectLog log, String month) async {
    final cached = log.months[month];
    if (cached != null) return cached;
    final list = <ActivityEvent>[];
    try {
      final bytes = await store.get(monthStoreKey(projectId, month));
      if (bytes != null) {
        for (final j in jsonDecode(utf8.decode(bytes)) as List) {
          final e = ActivityEvent.fromJson(Map<String, dynamic>.from(j as Map));
          if (e != null) list.add(e);
        }
      }
    } catch (e) {
      debugPrint('[ActivityLog] month read failed ($projectId/$month): $e');
    }
    return log.months[month] = list;
  }

  static bool _isLabelEdit(ActivityType t) => t == ActivityType.labeled || t == ActivityType.cleared;

  /// 이력 한 건을 남깁니다.
  Future<void> record(String projectId, ActivityEvent event) => _serial(projectId, (log) async {
    final index = await _ensureIndex(projectId, log);
    final month = monthKey(event.at);
    final list = await _ensureMonth(projectId, log, month);

    final last = list.isEmpty ? null : list.last;
    final merge =
        last != null &&
        event.itemId != null &&
        last.itemId == event.itemId &&
        last.actor == event.actor &&
        _isLabelEdit(last.type) &&
        _isLabelEdit(event.type) &&
        event.at.difference(last.at) <= coalesceWindow;
    // 에이전트가 연달아 저장한 기록은 개수만 늘립니다.
    final mergeAgent =
        last != null &&
        last.type == ActivityType.agentLabeled &&
        event.type == ActivityType.agentLabeled &&
        last.actor == event.actor &&
        event.at.difference(last.at) <= coalesceWindow;
    if (merge) {
      list[list.length - 1] = last.copyWith(at: event.at, type: event.type);
    } else if (mergeAgent) {
      list[list.length - 1] = last.copyWith(at: event.at, count: last.count + event.count);
    } else {
      list.add(event);
    }
    index.months.add(month);
    index.lastAt = event.at;
    index.lastActor = event.actor;
    if (index.actors != null) index.addActor(event.actor);
    log.dirtyMonths.add(month);
    log.dirtyIndex = true;
    _scheduleFlush();
    if (!_disposed) notifyListeners();
  });

  /// 오늘의 진행 상황을 기록합니다(하루에 여러 번 불러도 마지막 값만 남음).
  Future<void> recordProgress(String projectId, {required int complete, required int warning, required int total, DateTime? at}) =>
      _serial(projectId, (log) async {
        final index = await _ensureIndex(projectId, log);
        final now = at ?? DateTime.now();
        final key = dayKey(now);
        final prev = index.daily[key];
        if (prev != null && prev.complete == complete && prev.warning == warning && prev.total == total) return;
        index.daily[key] = ProgressPoint(day: DateTime(now.year, now.month, now.day), complete: complete, warning: warning, total: total);
        log.dirtyIndex = true;
        _scheduleFlush();
        if (!_disposed) notifyListeners();
      });

  /// 최근 [months]달의 이력과 전체 진행 추이를 읽습니다.
  Future<ActivityHistory> load(String projectId, {int months = 3}) => _serial(projectId, (log) async {
    final index = await _ensureIndex(projectId, log);
    final sorted = index.months.toList()..sort((a, b) => b.compareTo(a));
    final take = sorted.take(months).toList();
    final events = <ActivityEvent>[];
    for (final m in take) {
      events.addAll((await _ensureMonth(projectId, log, m)).reversed);
    }
    events.sort((a, b) => b.at.compareTo(a.at));
    final progress = index.daily.values.toList()..sort((a, b) => a.day.compareTo(b.day));
    return ActivityHistory(events: events, progress: progress, hasMore: sorted.length > take.length);
  });

  /// 마지막 작업 시각·작업자(프로젝트 카드용, 이번 달 기록은 읽지 않음).
  Future<(DateTime, ActivityActor?)?> lastActivity(String projectId) => _serial(projectId, (log) async {
    final index = await _ensureIndex(projectId, log);
    final at = index.lastAt;
    return at == null ? null : (at, index.lastActor);
  });

  /// 이 프로젝트에서 작업한 사람들. 예전 형식 이력이면 한 번 전체를 읽어 모아 둡니다.
  Future<List<ActivityActor>> actors(String projectId) => _serial(projectId, (log) async {
    final index = await _ensureIndex(projectId, log);
    if (index.actors == null) {
      index.actors = {};
      for (final m in index.months) {
        for (final e in await _ensureMonth(projectId, log, m)) {
          index.addActor(e.actor);
        }
      }
      if (index.months.isNotEmpty) {
        log.dirtyIndex = true;
        _scheduleFlush();
      }
    }
    return [for (final e in index.actors!.entries) ActivityActor(id: e.key, name: e.value)];
  });

  void _scheduleFlush() {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(flushDelay, () => unawaited(flush()));
  }

  /// 모아 둔 기록을 저장소에 씁니다.
  Future<void> flush() async {
    _timer?.cancel();
    _timer = null;
    await Future.wait([
      for (final e in _logs.entries)
        if (e.value.dirtyIndex || e.value.dirtyMonths.isNotEmpty) _serial(e.key, (log) => _write(e.key, log)),
    ]);
  }

  Future<void> _write(String projectId, _ProjectLog log) async {
    try {
      for (final m in log.dirtyMonths.toList()) {
        final list = log.months[m] ?? const [];
        await store.put(monthStoreKey(projectId, m), _encode([for (final e in list) e.toJson()]), mimeType: 'application/json');
        log.dirtyMonths.remove(m);
      }
      if (log.dirtyIndex && log.index != null) {
        await store.put(indexKey(projectId), _encode(log.index!.toJson()), mimeType: 'application/json');
        log.dirtyIndex = false;
      }
    } catch (e) {
      debugPrint('[ActivityLog] write failed ($projectId): $e');
    }
  }

  static Uint8List _encode(Object json) => Uint8List.fromList(utf8.encode(jsonEncode(json)));

  /// 프로젝트를 지울 때 이력도 함께 지웁니다.
  Future<void> deleteProject(String projectId) => _serial(projectId, (log) async {
    final index = await _ensureIndex(projectId, log);
    await store.deleteAll([for (final m in index.months) monthStoreKey(projectId, m), indexKey(projectId)]);
    log
      ..index = _Index(actors: {})
      ..months.clear()
      ..dirtyMonths.clear()
      ..dirtyIndex = false;
    if (!_disposed) notifyListeners();
  });

  @override
  void dispose() {
    _disposed = true;
    unawaited(flush());
    super.dispose();
  }
}

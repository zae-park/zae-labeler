// lib/src/features/collab/label_conflicts.dart
//
// 공동 작업 라벨 충돌 목록(이 기기에만 보관). 동기화가 찾아 넣고, 라벨링 화면에서 고르면 지웁니다.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../sync/label_conflict.dart';

class LabelConflicts extends Notifier<Map<String, Map<String, LabelConflict>>> {
  static const _key = 'label_conflicts_v1';

  /// 프로젝트 하나에 남길 최대 개수(오래된 것부터 버림)
  static const maxPerProject = 500;

  @override
  Map<String, Map<String, LabelConflict>> build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_key);
    if (raw == null) return const {};
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final p in j.entries)
          if (p.value is Map)
            p.key: {
              for (final c in (p.value as Map).values)
                if (LabelConflict.fromJson(c) case final lc?) lc.dataId: lc,
            },
      };
    } catch (_) {
      return const {};
    }
  }

  Future<void> _save(Map<String, Map<String, LabelConflict>> next) async {
    next.removeWhere((_, v) => v.isEmpty);
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, jsonEncode({for (final p in next.entries) p.key: p.value.map((k, v) => MapEntry(k, v.toJson()))}));
  }

  Map<String, LabelConflict> of(String projectId) => state[projectId] ?? const {};

  LabelConflict? find(String projectId, String dataId) => state[projectId]?[dataId];

  Future<void> addAll(String projectId, Iterable<LabelConflict> conflicts) async {
    final cur = {...of(projectId)};
    for (final c in conflicts) {
      cur[c.dataId] = c;
    }
    if (cur.length > maxPerProject) {
      final sorted = cur.values.toList()..sort((a, b) => a.detectedAt.compareTo(b.detectedAt));
      for (final c in sorted.take(cur.length - maxPerProject)) {
        cur.remove(c.dataId);
      }
    }
    await _save({...state, projectId: cur});
  }

  Future<void> resolve(String projectId, String dataId) async {
    if (find(projectId, dataId) == null) return;
    await _save({
      ...state,
      projectId: {...of(projectId)}..remove(dataId),
    });
  }

  Future<void> clearProject(String projectId) async {
    if (!state.containsKey(projectId)) return;
    await _save({...state}..remove(projectId));
  }

  Future<void> clear() => _save({});
}

final labelConflictsProvider = NotifierProvider<LabelConflicts, Map<String, Map<String, LabelConflict>>>(LabelConflicts.new);

/// 프로젝트 하나의 충돌(dataId → 충돌)
final projectConflictsProvider = Provider.family<Map<String, LabelConflict>, String>(
  (ref, projectId) => ref.watch(labelConflictsProvider.select((m) => m[projectId] ?? const <String, LabelConflict>{})),
);

// lib/src/features/cloud/application/label_disputes.dart
//
// 공동 작업 의견 불일치의 이 기기 사본(오프라인에서도 보이도록 저장). 동기화할 때 원격 값으로 바꿉니다.
// 확정된 불일치는 알림을 닫으면(이 기기에서만) 다시 띄우지 않습니다.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../domain/label_dispute.dart';

class LabelDisputes extends Notifier<Map<String, Map<String, LabelDispute>>> {
  static const _key = 'label_disputes_v1';

  @override
  Map<String, Map<String, LabelDispute>> build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_key);
    if (raw == null) return const {};
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final p in j.entries)
          if (p.value is Map)
            p.key: {
              for (final d in (p.value as Map).values)
                if (LabelDispute.fromJson(d) case final x?) x.itemId: x,
            },
      };
    } catch (_) {
      return const {};
    }
  }

  Future<void> _save(Map<String, Map<String, LabelDispute>> next) async {
    next.removeWhere((_, v) => v.isEmpty);
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, jsonEncode({for (final p in next.entries) p.key: p.value.map((k, v) => MapEntry(k, v.toJson()))}));
  }

  Map<String, LabelDispute> of(String projectId) => state[projectId] ?? const {};

  LabelDispute? find(String projectId, String itemId) => state[projectId]?[itemId];

  /// 원격에서 읽은 목록으로 프로젝트 하나를 통째로 바꿉니다.
  Future<void> setProject(String projectId, Map<String, LabelDispute> disputes) => _save({...state, projectId: Map.of(disputes)});

  Future<void> putAll(String projectId, Iterable<LabelDispute> disputes) => _save({
    ...state,
    projectId: {...of(projectId), for (final d in disputes) d.itemId: d},
  });

  Future<void> remove(String projectId, String itemId) async {
    if (find(projectId, itemId) == null) return;
    await _save({
      ...state,
      projectId: {...of(projectId)}..remove(itemId),
    });
  }

  Future<void> clearProject(String projectId) async {
    if (!state.containsKey(projectId)) return;
    await _save({...state}..remove(projectId));
  }

  Future<void> clear() => _save({});
}

final labelDisputesProvider = NotifierProvider<LabelDisputes, Map<String, Map<String, LabelDispute>>>(LabelDisputes.new);

/// 프로젝트 하나의 불일치 전체(항목 id → 불일치, 확정된 것 포함)
final projectDisputesProvider = Provider.family<Map<String, LabelDispute>, String>(
  (ref, projectId) => ref.watch(labelDisputesProvider.select((m) => m[projectId] ?? const <String, LabelDispute>{})),
);

/// 프로젝트 하나의 검수 대기 불일치(항목 id → 불일치)
final openDisputesProvider = Provider.family<Map<String, LabelDispute>, String>((ref, projectId) {
  final all = ref.watch(projectDisputesProvider(projectId));
  return {
    for (final d in all.values)
      if (d.open) d.itemId: d,
  };
});

/// 확정 알림을 닫은 불일치(이 기기에서만). 키: 프로젝트|항목|확정 시각
class SeenDisputes extends Notifier<Set<String>> {
  static const _key = 'label_disputes_seen_v1';
  static const _max = 1000;

  static String keyOf(String projectId, LabelDispute d) => '$projectId|${d.itemId}|${d.updatedAt.toIso8601String()}';

  @override
  Set<String> build() => (ref.watch(sharedPreferencesProvider).getStringList(_key) ?? const []).toSet();

  bool seen(String projectId, LabelDispute d) => state.contains(keyOf(projectId, d));

  Future<void> dismiss(String projectId, LabelDispute d) async {
    final list = [...state, keyOf(projectId, d)];
    final next = list.skip(list.length > _max ? list.length - _max : 0).toList();
    state = next.toSet();
    await ref.read(sharedPreferencesProvider).setStringList(_key, next);
  }

  Future<void> clear() async {
    state = const {};
    await ref.read(sharedPreferencesProvider).remove(_key);
  }
}

final seenDisputesProvider = NotifierProvider<SeenDisputes, Set<String>>(SeenDisputes.new);

// lib/src/features/cloud/application/label_submissions.dart
//
// 공동 작업 제출: 작업자가 다 된 라벨을 골라 검수에 냅니다. 검수자는 낸 그대로의 라벨만 검수 대기열에서 봅니다.
// 이 기기 사본은 오프라인에서도 보이도록 저장하고, 동기화할 때(라벨 묶음을 읽을 때) 원격 값으로 바꿉니다.
// 혼자 쓰는 프로젝트에는 제출이 없습니다(라벨 있음 → 확인).
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/label/label_fingerprint.dart';
import '../../../core/models/label/label_model.dart';
import '../data/shared_remote.dart';
import '../domain/label_submissions.dart';
import 'cloud_sync_provider.dart';
import 'collab_providers.dart';

class LabelSubmissionsCache extends Notifier<Map<String, ProjectSubmissions>> {
  static const _key = 'label_submissions_v1';

  @override
  Map<String, ProjectSubmissions> build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_key);
    if (raw == null) return const {};
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return {for (final e in j.entries) e.key: ProjectSubmissions.fromJson(e.value)};
    } catch (_) {
      return const {};
    }
  }

  Future<void> _save(Map<String, ProjectSubmissions> next) async {
    next.removeWhere((_, v) => v.isEmpty);
    state = next;
    await ref.read(sharedPreferencesProvider).setString(_key, jsonEncode({for (final e in next.entries) e.key: e.value.toJson()}));
  }

  ProjectSubmissions of(String projectId) => state[projectId] ?? ProjectSubmissions.empty;

  Future<void> setProject(String projectId, ProjectSubmissions s) => _save({...state, projectId: s});

  Future<void> clearProject(String projectId) async {
    if (!state.containsKey(projectId)) return;
    await _save({...state}..remove(projectId));
  }
}

final labelSubmissionsCacheProvider = NotifierProvider<LabelSubmissionsCache, Map<String, ProjectSubmissions>>(LabelSubmissionsCache.new);

/// 프로젝트 하나의 제출 기록(공동 작업이 아니면 빈 값)
final projectSubmissionsProvider = Provider.family<ProjectSubmissions, String>(
  (ref, projectId) => ref.watch(labelSubmissionsCacheProvider.select((m) => m[projectId] ?? ProjectSubmissions.empty)),
);

/// 이 프로젝트에서 내가 검수에 제출해야 하는지: 공동 작업이고 라벨을 쓸 수 있는 멤버.
final needsSubmitProvider = Provider.family<bool, String>((ref, projectId) {
  final meta = ref.watch(sharedMetaProvider(projectId));
  if (meta == null) return false;
  return meta.roleOf(ref.watch(currentUidProvider))?.canEdit ?? false;
});

/// 제출할 수 있는 항목(라벨이 있고, 지금 내용으로 아직 내지 않은 내 라벨)
class SubmitCandidate {
  final String id;
  final LabelModel label;
  final bool warning;

  /// 전에 냈다가 고친 항목
  final bool resubmit;
  const SubmitCandidate({required this.id, required this.label, this.warning = false, this.resubmit = false});
}

class SubmissionService {
  SubmissionService(this.ref);
  final Ref ref;

  LabelSubmissionsCache get _cache => ref.read(labelSubmissionsCacheProvider.notifier);

  /// 원격 목록으로 이 기기 사본을 바꿉니다. 읽을 수 없으면(오프라인·규칙 미배포) 사본 그대로.
  Future<ProjectSubmissions> refresh(SharedProjectsRemote remote, String projectId) async {
    try {
      final s = ProjectSubmissions(await remote.getSubmissions(projectId));
      await _cache.setProject(projectId, s);
      return s;
    } catch (e) {
      debugPrint('⚠️ [Submit] 제출 기록을 읽지 못함: $e');
      return _cache.of(projectId);
    }
  }

  /// 제출할 수 있는 항목. 다른 사람이 마지막으로 고친 라벨은 뺍니다(내가 고치면 내 것이 됨).
  List<SubmitCandidate> candidates(String projectId, Map<String, LabelModel> labels, {required bool Function(LabelModel) hasWarning}) {
    final remote = ref.read(sharedRemoteProvider);
    final me = remote?.uid ?? ref.read(currentUidProvider);
    if (me == null) return const [];
    final authors = remote?.labelAuthorsOf(projectId) ?? const <String, String>{};
    final subs = _cache.of(projectId);
    return [
      for (final e in labels.entries)
        if (e.value.isLabeled && (authors[e.key] == null || authors[e.key] == me) && !subs.submittedBy(me, e.key, e.value))
          SubmitCandidate(id: e.key, label: e.value, warning: hasWarning(e.value), resubmit: subs.changedSinceSubmit(me, e.key, e.value)),
    ];
  }

  /// 고른 라벨을 냅니다. 먼저 라벨을 올려서(동기화) 검수자가 낸 그대로를 받게 합니다. 낸 수를 돌려줍니다.
  Future<int> submit(String projectId, Map<String, LabelModel> picked) async {
    final remote = ref.read(sharedRemoteProvider) ?? (throw StateError('sign-in required'));
    if (picked.isEmpty) return 0;
    await ref.read(cloudSyncProvider.notifier).syncProject(projectId);
    final changes = {for (final e in picked.entries) e.key: labelFingerprint(e.value)};
    await remote.putMySubmissions(projectId, changes);
    await _cache.setProject(projectId, _cache.of(projectId).withUser(remote.uid, changes));
    return changes.length;
  }

  /// 낸 것을 거둡니다(아직 검수 전이면 다시 고치려고).
  Future<void> withdraw(String projectId, Iterable<String> ids) async {
    final remote = ref.read(sharedRemoteProvider) ?? (throw StateError('sign-in required'));
    final changes = <String, String?>{for (final id in ids) id: null};
    if (changes.isEmpty) return;
    await remote.putMySubmissions(projectId, changes);
    await _cache.setProject(projectId, _cache.of(projectId).withUser(remote.uid, changes));
  }
}

final submissionServiceProvider = Provider<SubmissionService>(SubmissionService.new);

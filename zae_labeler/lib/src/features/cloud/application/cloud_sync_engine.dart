// lib/src/features/cloud/application/cloud_sync_engine.dart
//
// 로컬(항상 먼저 저장) ↔ 클라우드 동기화.
//
// - 라벨 충돌: 같은 항목이면 **나중에 라벨링한 값**(labeled_at)이 이깁니다. 같으면 원격을 둡니다(쓰기 절약).
//   공동 작업([heldOf]가 있음)에서는 멤버끼리 다르게 고친 항목을 **서버에 먼저 올라간 값**으로 두고,
//   나중 값은 [onConflicts]로 넘겨 "의견 불일치"로 기록합니다. 검수 대기 중인 항목도 서버 값을 유지합니다.
// - 라벨을 모두 지운 프로젝트(모드 변경 등): 지운 시각보다 오래된 원격 라벨은 지워진 것으로 봅니다.
// - 프로젝트 정보: 이 기기에서 바꿨으면 올리고, 아니면 원격 내용을 받습니다.
// - 쓰기: 원격 묶음과 내용이 달라진 묶음만 씁니다(묶음 하나에 라벨 수백 개).
import '../domain/json_canon.dart';

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint;

import '../../../core/models/data/data_info.dart';
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../../infra/storage/interface_storage_helper.dart';
import '../data/cloud_sync_remote.dart';
import '../domain/label_conflict.dart';
import '../../../infra/storage/sync_tracker.dart';

/// 동기화 결과(화면 표시·테스트용).
class SyncReport {
  int projectsUp = 0;
  int projectsDown = 0;
  int projectsDeleted = 0;
  int labelsUp = 0;
  int labelsDown = 0;

  /// 원격 쓰기(문서) 수 — Firestore 일일 쓰기 한도와 비교하는 값
  int writes = 0;

  void add(SyncReport o) {
    projectsUp += o.projectsUp;
    projectsDown += o.projectsDown;
    projectsDeleted += o.projectsDeleted;
    labelsUp += o.labelsUp;
    labelsDown += o.labelsDown;
    writes += o.writes;
  }

  @override
  String toString() => 'SyncReport(projects ↑$projectsUp ↓$projectsDown ✕$projectsDeleted, labels ↑$labelsUp ↓$labelsDown, writes $writes)';
}

class CloudSyncEngine {
  CloudSyncEngine({
    required this.local,
    required this.remote,
    required this.tracker,
    DateTime Function()? clock,
    this.handles,
    this.readOnly,
    this.canReview,
    this.authorOf,
    this.me,
    this.onConflicts,
    this.heldOf,
  }) : _clock = clock ?? DateTime.now;

  /// 동기화가 직접 쓰는 로컬 저장소(변경 기록 없이). 앱 코드는 [SyncTrackingStorageHelper]를 씁니다.
  final StorageHelperInterface local;
  final CloudSyncRemote remote;
  final SyncTracker tracker;
  final DateTime Function() _clock;

  /// 이 엔진이 맡는 프로젝트인지. 개인 저장소와 공동 작업 저장소가 프로젝트를 나눠 맡습니다. null이면 전부.
  final bool Function(String projectId)? handles;

  /// 받기만 하고 올리지 않는 프로젝트(보기 권한).
  final bool Function(String projectId)? readOnly;

  /// 승인, 수정 필요를 바꿀 수 있는지(공동 작업의 소유자와 검수자). false면 그 표시는 원격 것을 그대로 둡니다. null이면 언제나.
  final bool Function(String projectId)? canReview;

  /// 원격 라벨을 마지막으로 고친 사람(공동 작업). 알면 충돌을 찾습니다.
  final String? Function(String projectId, String dataId)? authorOf;

  /// 지금 사용자 uid(내 다른 기기에서 고친 것은 충돌이 아님)
  final String? me;

  /// 이번 동기화에서 찾은 충돌(프로젝트마다 한 번, 없으면 부르지 않음).
  final Future<void> Function(String projectId, List<LabelConflict> conflicts)? onConflicts;

  /// 의견 불일치 기록(공동 작업): [open]은 검수 대기 중인 항목, [recorded]는 기록이 있는 모든 항목.
  /// 있으면 충돌·검수 대기 항목은 서버 값을 유지하고, 이중 라벨링 표본은 서로의 라벨을 숨깁니다.
  /// 원격에 프로젝트가 있을 때 프로젝트마다 한 번 부릅니다.
  final Future<({Set<String> open, Set<String> recorded})> Function(String projectId)? heldOf;

  bool _mine(String id) => handles?.call(id) ?? true;

  /// 묶음 하나에 들어갈 라벨 수(목표). 세그멘테이션 라벨도 문서 한도(1MB) 안에 들어가도록 넉넉히 잡습니다.
  static const labelsPerBucket = 200;
  static const maxBuckets = 100;

  static int bucketCountFor(int labels) => math.max(1, math.min(maxBuckets, (labels / labelsPerBucket).ceil()));

  /// dataId → 묶음 번호(FNV-1a, 기기와 상관없이 같은 값).
  static int bucketOf(String dataId, int buckets) {
    var h = 0x811c9dc5;
    for (final c in utf8.encode(dataId)) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h % buckets;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 직렬화
  // ───────────────────────────────────────────────────────────────────────────

  static Map<String, dynamic> entryOf(LabelModel m) => {
    'data_id': m.dataId,
    'data_path': m.dataPath,
    'mode': m.mode.name,
    'labeled_at': m.labeledAt.toIso8601String(),
    'label_data': LabelModelConverter.toJson(m),
  };

  static LabelModel modelOf(Map<String, dynamic> e, LabelingMode fallback) {
    final name = e['mode'];
    final mode = name is String ? LabelingMode.values.firstWhere((m) => m.name == name, orElse: () => fallback) : fallback;
    return LabelModelConverter.fromJson(mode, e);
  }

  static DateTime _at(Map<String, dynamic>? e) => DateTime.tryParse('${e?['labeled_at']}') ?? DateTime.fromMillisecondsSinceEpoch(0);

  /// 키 순서와 상관없는 비교용 문자열.
  static String canon(Object? v) => _canon(v);

  static String _canon(Object? v) => canonicalJson(v);

  static Map<String, dynamic> projectJson(Project p) {
    final j = p.toJson(includeLabels: false);
    j['dataInfos'] = [for (final d in p.dataInfos) d.slimmedForPersist().toSlimJson()];
    j.remove('labels');
    j.remove('label');
    return j;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // 동기화
  // ───────────────────────────────────────────────────────────────────────────

  /// 모든 프로젝트: 지운 것 반영 → 원격에만 있는 것 받기 → 각 프로젝트 맞추기.
  Future<SyncReport> syncAll() async {
    final report = SyncReport();
    final remoteList = await remote.listProjects();
    final remoteById = {
      for (final p in remoteList)
        if (_mine(p.id)) p.id: p,
    };

    for (final id in tracker.deleted.where(_mine).toList()) {
      if (remoteById.remove(id) != null) {
        await remote.deleteProject(id);
        report.projectsDeleted++;
        report.writes++;
      }
      await tracker.clearDeleted(id);
    }

    var localList = await local.loadProjectList();
    final localIds = {for (final p in localList) p.id};
    final incoming = [
      for (final rp in remoteById.values)
        if (!localIds.contains(rp.id)) Project.fromJson(rp.json),
    ];
    if (incoming.isNotEmpty) {
      localList = [...localList, ...incoming];
      await local.saveProjectList(localList);
      report.projectsDown += incoming.length;
    }

    for (final p in localList.where((p) => _mine(p.id))) {
      report.add(await _syncProject(p, remoteById[p.id], newlyPulled: incoming.any((i) => i.id == p.id)));
    }
    await tracker.setLastSynced(_clock());
    debugPrint('☁️ [CloudSync] all: $report');
    return report;
  }

  /// 바뀐 프로젝트만(라벨링 화면을 나갈 때·탭이 가려질 때).
  Future<SyncReport> syncPending() async {
    final report = SyncReport();
    for (final id in tracker.deleted.where(_mine).toList()) {
      report.add(await syncProject(id));
    }
    for (final id in tracker.dirty.where(_mine).toList()) {
      report.add(await syncProject(id));
    }
    if (report.writes > 0 || report.labelsDown > 0) await tracker.setLastSynced(_clock());
    return report;
  }

  /// 프로젝트 하나.
  Future<SyncReport> syncProject(String projectId) async {
    if (tracker.deleted.contains(projectId)) {
      final report = SyncReport();
      if (await remote.getProject(projectId) != null) {
        await remote.deleteProject(projectId);
        report
          ..projectsDeleted = 1
          ..writes = 1;
      }
      await tracker.clearDeleted(projectId);
      return report;
    }
    final project = (await local.loadProjectList()).where((p) => p.id == projectId).firstOrNull;
    if (project == null) return SyncReport();
    return _syncProject(project, await remote.getProject(projectId));
  }

  Future<SyncReport> _syncProject(Project localProject, RemoteProject? rp, {bool newlyPulled = false}) async {
    final report = SyncReport();
    final pid = localProject.id;
    final infoDirty = tracker.infoDirty.contains(pid);
    final resetAt = tracker.resetAt[pid];
    final canWrite = !(readOnly?.call(pid) ?? false);

    // 1) 프로젝트 정보
    // 검수 표시는 항목 단위로 합칩니다: 원격(다른 검수자) 표시 위에 이 기기에서 바꾼 항목만 얹어, 서로 덮어쓰지 않게.
    final reviewIds = canWrite ? (tracker.reviewDirty[pid] ?? const <String>{}) : const <String>{};
    var project = localProject;
    var pushProject = canWrite && (rp == null || infoDirty || reviewIds.isNotEmpty);
    if (rp != null && !newlyPulled && _canon(rp.json) != _canon(projectJson(localProject))) {
      final pulled = Project.fromJson(rp.json);
      if (!infoDirty || !canWrite) {
        // 원격이 바뀜 → 받기. 이 기기에만 있는 데이터 정보(데스크톱 파일 경로 등)는 유지
        final mine = {for (final d in localProject.dataInfos) d.id: d};
        project = pulled.copyWith(
          dataInfos: [for (final d in pulled.dataInfos) mine[d.id] ?? d],
          review: pulled.review.overlay(localProject.review, reviewIds),
        );
      } else {
        // 이 기기에서 프로젝트 정보도 바꿈: 정보는 이 기기 것을 쓰되, 검수 표시는 원격 위에 바꾼 항목만
        project = localProject.copyWith(review: pulled.review.overlay(localProject.review, reviewIds));
      }
      if (_canon(projectJson(project)) != _canon(projectJson(localProject))) {
        await local.saveProject(project);
        report.projectsDown++;
      }
    }
    // 검수 권한이 없으면 승인, 수정 필요는 원격 그대로(보안 규칙도 막음). AI 초벌 표시만 이 기기 것을 올립니다.
    if (rp != null && canWrite && !(canReview?.call(pid) ?? true)) {
      final kept = project.copyWith(review: project.review.keepReviewerMarks(Project.fromJson(rp.json).review));
      if (_canon(projectJson(kept)) != _canon(projectJson(project))) {
        project = kept;
        await local.saveProject(project);
        report.projectsDown++;
      }
    }
    // 합친 결과가 원격과 같으면 다시 쓰지 않습니다
    if (rp != null && _canon(projectJson(project)) == _canon(rp.json)) pushProject = false;

    // 2) 라벨 합치기
    final remoteEntries = <String, Map<String, dynamic>>{};
    Map<int, Map<String, Map<String, dynamic>>> remoteBuckets = const {};
    if (rp != null) {
      if (rp.isLegacyLayout) {
        for (final e in await remote.getLegacyLabels(pid)) {
          final id = e['data_id'];
          if (id is String) remoteEntries[id] = e;
        }
      } else {
        remoteBuckets = await remote.getBuckets(pid);
        for (final b in remoteBuckets.values) {
          remoteEntries.addAll(b);
        }
      }
    }
    if (resetAt != null) remoteEntries.removeWhere((_, e) => _at(e).isBefore(resetAt));

    final localEntries = {for (final m in await local.loadAllLabelModels(pid)) m.dataId: entryOf(m)};
    final merged = <String, Map<String, dynamic>>{};
    final base = tracker.syncedAt[pid];
    final conflicts = <LabelConflict>[];
    final firstWins = heldOf != null;
    final rec = (rp != null && firstWins) ? await heldOf!(pid) : (open: const <String>{}, recorded: const <String>{});
    final held = rec.open;
    // 이중 라벨링 표본 중 아직 다른 사람 라벨만 있는 항목: 내가 라벨링할 때까지 이 기기에 받지 않음(블라인드)
    final blind = <String>{};
    // 이 기기에서 라벨을 고치지 않았으면 충돌도 없습니다(받은 라벨의 시각이 이 기기 시계보다 앞서도).
    final editedHere = tracker.dirty.contains(pid);
    for (final id in {...localEntries.keys, ...remoteEntries.keys}) {
      final l = localEntries[id];
      final r = remoteEntries[id];
      merged[id] = (l == null || (r != null && !_at(l).isAfter(_at(r)))) ? r! : l;
      if (firstWins && canWrite && r != null && project.isCheckItem(id) && !rec.recorded.contains(id)) {
        final who = authorOf?.call(pid, id);
        if (who != null && who != me) {
          if (l == null) {
            blind.add(id);
            continue;
          }
          // 두 번째 라벨: 같든 다르든 기록하고, 다르면 서버 값을 둠
          if (editedHere && onConflicts != null && base != null && _at(l).isAfter(base)) {
            conflicts.add(LabelConflict(dataId: id, mine: l, theirs: r, by: who, detectedAt: _clock(), check: true));
            merged[id] = r;
            continue;
          }
        }
      }
      if (base == null || !editedHere || !canWrite || onConflicts == null || l == null || r == null || !_at(l).isAfter(base)) continue;
      if (_canon(l['label_data']) == _canon(r['label_data'])) continue;
      final who = authorOf?.call(pid, id);
      // 충돌: 지난 동기화 뒤에 나도, 다른 멤버도 이 항목을 다르게 고침 / 검수 대기 중인 항목을 고침
      final conflict = held.contains(id) || (_at(r).isAfter(base) && who != null && who != me);
      if (!conflict) continue;
      conflicts.add(LabelConflict(dataId: id, mine: l, theirs: r, by: who ?? '', detectedAt: _clock()));
      if (firstWins) merged[id] = r;
    }
    if (conflicts.isNotEmpty) await onConflicts!(pid, conflicts);

    // 보기 권한: 원격이 정답(이 기기에서 바꾼 라벨은 원격 값으로 되돌림)
    if (!canWrite) {
      merged
        ..clear()
        ..addAll(remoteEntries);
    }

    // 원격이 더 새로운 라벨 → 로컬에 저장
    for (final e in merged.entries) {
      if (blind.contains(e.key)) continue;
      final l = localEntries[e.key];
      if (l != null && _canon(l) == _canon(e.value)) continue;
      final m = modelOf(e.value, project.mode);
      await local.saveLabelData(pid, e.key, m.dataPath ?? '', m);
      report.labelsDown++;
    }

    if (!canWrite) {
      await tracker.clearProject(pid, syncedAt: _clock());
      return report;
    }

    // 3) 묶음 쓰기
    final oldCount = (rp == null || rp.isLegacyLayout) ? null : rp.buckets;
    final desired = bucketCountFor(merged.length);
    final rebucket = oldCount == null || resetAt != null || desired > oldCount * 2;
    final count = rebucket ? desired : oldCount;

    final grouped = <int, Map<String, Map<String, dynamic>>>{for (var i = 0; i < count; i++) i: {}};
    for (final e in merged.entries) {
      grouped[bucketOf(e.key, count)]![e.key] = e.value;
    }
    final writes = <int, Map<String, Map<String, dynamic>>>{};
    for (final g in grouped.entries) {
      final before = remoteBuckets[g.key];
      // 빈 묶음은 원격에 문서가 있을 때만(지우기) 씁니다.
      if (g.value.isEmpty && before == null) continue;
      if (before != null && _canon(before) == _canon(g.value)) continue;
      writes[g.key] = g.value;
    }
    final stale = [
      for (final i in remoteBuckets.keys)
        if (i >= count) i,
    ];
    if (writes.isNotEmpty || stale.isNotEmpty) {
      await remote.putBuckets(pid, writes, delete: stale);
      report.writes += writes.length + stale.length;
      for (final g in writes.values) {
        for (final e in g.entries) {
          final r = remoteEntries[e.key];
          if (r == null || _canon(r) != _canon(e.value)) report.labelsUp++;
        }
      }
    }

    // 4) 프로젝트 문서(새 묶음 수·예전 방식에서 옮김 포함)
    if (pushProject || rebucket || count != oldCount) {
      await remote.putProject(pid, projectJson(project), buckets: count);
      report.writes++;
      if (pushProject) report.projectsUp++;
    }

    await tracker.clearProject(pid, syncedAt: _clock());
    return report;
  }
}

/// 테스트·디버그용: 데이터 정보 슬림화가 로컬과 원격에서 같은지 확인할 때 씁니다.
List<Map<String, dynamic>> slimDataInfos(List<DataInfo> infos) => [for (final d in infos) d.slimmedForPersist().toSlimJson()];

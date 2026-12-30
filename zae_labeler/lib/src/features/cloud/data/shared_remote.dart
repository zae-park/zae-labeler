// lib/src/features/cloud/data/shared_remote.dart
//
// 공동 작업 저장소 계약. 라벨 동기화는 개인 저장소와 같은 [CloudSyncRemote]를 따르고(엔진 재사용),
// 멤버·초대 관리가 더해집니다. Firestore 구현과 테스트용 메모리 구현이 이를 따릅니다.
//
// 라벨마다 마지막으로 고친 사람(uid)을 `by`로 함께 저장합니다. 엔진은 `by`를 모르게 하고(읽을 때 떼고,
// 쓸 때 붙임), 내용이 바뀐 라벨만 지금 사용자로 바꿉니다. 멤버별 라벨 수는 이 값으로 셉니다.

import '../../../core/models/project/project_model.dart';
import '../domain/json_canon.dart';
import 'cloud_sync_remote.dart';
import '../domain/label_dispute.dart';
import '../domain/shared_project.dart';

/// 공동 작업 프로젝트에 더는 접근할 수 없음(내보내졌거나 프로젝트가 끝남).
class SharedAccessLost implements Exception {
  final String projectId;
  const SharedAccessLost(this.projectId);

  @override
  String toString() => 'SharedAccessLost($projectId)';
}

abstract class SharedProjectsRemote implements CloudSyncRemote {
  /// 지금 사용자
  String get uid;
  String get userName;

  // ── 구현이 채우는 원시 연산 ──
  Future<Map<int, Map<String, Map<String, dynamic>>>> readBucketsRaw(String projectId);
  Future<void> writeBucketsRaw(String projectId, Map<int, Map<String, Map<String, dynamic>>> buckets, Iterable<int> delete);

  /// 마지막으로 목록·문서를 읽었을 때의 멤버 정보
  final Map<String, SharedProjectMeta> metas = {};

  /// 마지막 [listProjects]에 나온 프로젝트 id
  final Set<String> listed = {};

  final Map<String, Map<String, String>> _by = {};
  final Map<String, Map<String, String>> _seen = {};
  final Map<String, Map<String, int>> _where = {};

  /// uid → 마지막으로 고친 라벨 수(이 프로젝트의 라벨 묶음을 읽거나 쓴 뒤에만)
  Map<String, int>? labelCountsOf(String projectId) {
    final by = _by[projectId];
    if (by == null) return null;
    final out = <String, int>{};
    for (final u in by.values) {
      out.update(u, (n) => n + 1, ifAbsent: () => 1);
    }
    return out;
  }

  /// 항목 → 마지막으로 고친 사람(uid). 라벨 묶음을 읽거나 쓴 뒤에만 압니다.
  Map<String, String>? labelAuthorsOf(String projectId) => _by[projectId] == null ? null : Map.unmodifiable(_by[projectId]!);

  /// 이 라벨을 마지막으로 고친 사람(uid). 라벨 묶음을 읽은 뒤에만 압니다.
  String? byOf(String projectId, String dataId) => _by[projectId]?[dataId];

  @override
  Future<Map<int, Map<String, Map<String, dynamic>>>> getBuckets(String projectId) async {
    final raw = await readBucketsRaw(projectId);
    final by = _by[projectId] = {};
    final seen = _seen[projectId] = {};
    final where = _where[projectId] = {};
    final out = <int, Map<String, Map<String, dynamic>>>{};
    raw.forEach((i, labels) {
      out[i] = {
        for (final e in labels.entries)
          e.key: () {
            final entry = Map<String, dynamic>.from(e.value);
            final who = entry.remove('by');
            if (who is String && who.isNotEmpty) by[e.key] = who;
            seen[e.key] = canonicalJson(entry);
            where[e.key] = i;
            return entry;
          }(),
      };
    });
    return out;
  }

  @override
  Future<void> putBuckets(String projectId, Map<int, Map<String, Map<String, dynamic>>> buckets, {Iterable<int> delete = const []}) async {
    final by = _by.putIfAbsent(projectId, () => {});
    final seen = _seen.putIfAbsent(projectId, () => {});
    final out = <int, Map<String, Map<String, dynamic>>>{};
    buckets.forEach((i, labels) {
      out[i] = {
        for (final e in labels.entries)
          e.key: () {
            final c = canonicalJson(e.value);
            if (seen[e.key] != c || by[e.key] == null) {
              by[e.key] = uid;
              seen[e.key] = c;
            }
            return {...e.value, 'by': by[e.key]};
          }(),
      };
    });
    await writeBucketsRaw(projectId, out, delete);
    // 쓴(또는 지운) 묶음에 있다가 빠진 라벨은 셈에서 뺍니다.
    final where = _where.putIfAbsent(projectId, () => {});
    final touched = {...out.keys, ...delete};
    where.removeWhere((id, i) {
      if (!touched.contains(i)) return false;
      by.remove(id);
      seen.remove(id);
      return true;
    });
    out.forEach((i, labels) {
      for (final id in labels.keys) {
        where[id] = i;
      }
    });
  }

  @override
  Future<List<Map<String, dynamic>>> getLegacyLabels(String projectId) async => const [];

  // ── 의견 불일치(멤버가 읽고, 소유자·검수자·편집자가 기록, 소유자·검수자가 확정) ──

  /// 프로젝트의 의견 불일치(항목 id → 불일치)
  Future<Map<String, LabelDispute>> getDisputes(String projectId);

  /// 불일치를 씁니다. [merge]면 기존 문서에 후보(entries의 uid별)를 더하고 다시 "검수 대기"로 둡니다
  /// (두 사람이 동시에 써도 서로의 후보를 지우지 않음). 아니면 문서를 통째로 바꿉니다.
  Future<void> putDispute(String projectId, LabelDispute dispute, {bool merge = false});

  /// 소유자·검수자: 불일치 기록을 지웁니다.
  Future<void> deleteDispute(String projectId, String itemId);

  // ── 제출(작업자마다 자기 문서. 서로 덮어쓰지 않음) ──

  /// uid → 항목 id → 낼 때의 라벨 지문
  Future<Map<String, Map<String, String>>> getSubmissions(String projectId);

  /// 내 제출 기록을 바꿉니다(값이 null이면 그 항목의 제출을 거둠).
  Future<void> putMySubmissions(String projectId, Map<String, String?> changes);

  // ── 데이터 파일(소유자 Google Drive 폴더, data_drive.dart) ──

  /// 소유자: Drive 폴더·링크 공유·공유한 이메일·올린 파일(dataId → 크기)을 기록합니다. 준 값만 바꿉니다.
  Future<void> setDriveData(String projectId, {String? folder, bool? public, Set<String>? shared, Map<String, int>? files});

  /// 멤버: 내 Google 계정 이메일을 남깁니다(소유자가 Drive 폴더를 공유할 때 씀).
  Future<void> setMyEmail(String projectId, String email);

  // ── 멤버·초대 ──

  /// 내 프로젝트를 공동 작업으로 바꿉니다(나는 소유자). 라벨은 이어서 동기화로 올립니다.
  Future<SharedProjectMeta> share(Project project, Map<String, dynamic> projectJson);

  /// 소유자: 공동 작업을 끝내고 공유 사본을 지웁니다(초대도 함께).
  Future<void> endSharing(String projectId);

  /// 편집자·보기: 스스로 나갑니다.
  Future<void> leave(String projectId);

  /// 소유자: 권한 바꾸기 / 내보내기
  Future<void> setRole(String projectId, String memberUid, SharedRole role);
  Future<void> removeMember(String projectId, String memberUid);

  /// 소유자: 초대 코드를 만듭니다(기본 7일).
  Future<String> createInvite(String projectId, String projectName, SharedRole role, {Duration valid = const Duration(days: 7)});

  /// 소유자: 이 프로젝트로 내가 만든 초대를 모두 지웁니다.
  Future<void> revokeInvites(String projectId);

  Future<InviteInfo?> lookupInvite(String code);

  /// 초대로 참여합니다. 참여한 프로젝트의 멤버 정보.
  Future<SharedProjectMeta?> join(InviteInfo invite);

  /// 소유자면 공동 작업을 끝내고, 아니면 나갑니다(이 기기에서 프로젝트를 지울 때).
  @override
  Future<void> deleteProject(String projectId) async {
    final role = metas[projectId]?.roleOf(uid);
    if (role == SharedRole.owner) {
      await endSharing(projectId);
    } else {
      await leave(projectId);
    }
  }
}

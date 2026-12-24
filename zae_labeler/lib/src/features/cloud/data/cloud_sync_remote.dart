// lib/src/features/cloud/data/cloud_sync_remote.dart
//
// 클라우드 쪽 저장 계약. 엔진은 이 인터페이스만 보고, Firestore 구현과 테스트용 메모리 구현이 이를 따릅니다.
//
// ### Firestore 배치(쓰기 수를 줄이는 구조)
// - `users/{uid}/projects/{projectId}`            프로젝트 문서(슬림 DataInfo, 라벨 제외)
//     + `label_layout: "buckets_v1"`, `label_buckets: B`
// - `users/{uid}/projects/{projectId}/label_buckets/{0..B-1}`
//     `{ labels: { dataId: 라벨 래퍼 JSON, ... } }` — 라벨 수백 개를 문서 하나에 묶음
//
// Firestore는 문서 1개 쓰기를 1회로 셉니다. 라벨마다 문서를 쓰던 예전 방식(`labels/{dataId}`)은
// 라벨 N개 = 쓰기 N회였지만, 묶음 방식은 바뀐 묶음 수(최대 B)만큼만 씁니다.
// 예전 방식의 문서는 처음 동기화할 때 읽어서 옮깁니다.

/// 원격 프로젝트(문서 데이터 + 묶음 정보).
class RemoteProject {
  final String id;

  /// 프로젝트 JSON(라벨 제외). 레이아웃 필드는 들어 있지 않습니다.
  final Map<String, dynamic> json;

  /// 묶음 수. 예전 방식(라벨당 문서)이면 null.
  final int? buckets;

  const RemoteProject({required this.id, required this.json, this.buckets});

  bool get isLegacyLayout => buckets == null;
}

abstract class CloudSyncRemote {
  Future<List<RemoteProject>> listProjects();
  Future<RemoteProject?> getProject(String projectId);

  /// 프로젝트 문서 저장(덮어쓰기). [buckets]는 라벨 묶음 수.
  Future<void> putProject(String projectId, Map<String, dynamic> json, {required int buckets});

  /// 묶음 문서 전부: 묶음 번호 → (dataId → 라벨 래퍼).
  Future<Map<int, Map<String, Map<String, dynamic>>>> getBuckets(String projectId);

  /// 묶음 문서 쓰기(빈 묶음은 삭제). 한 번에 원자적으로 반영합니다.
  Future<void> putBuckets(String projectId, Map<int, Map<String, Map<String, dynamic>>> buckets, {Iterable<int> delete = const []});

  /// 예전 방식(`labels/{dataId}`)의 라벨들.
  Future<List<Map<String, dynamic>>> getLegacyLabels(String projectId);

  /// 프로젝트 문서와 묶음 문서를 지웁니다.
  Future<void> deleteProject(String projectId);
}

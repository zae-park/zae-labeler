// lib/src/features/cloud/collab/collab_data.dart
//
// 공동 작업 데이터 파일: 받은 프로젝트의 데이터 연결 상태 확인·공동 작업 저장소로 올리기·받기,
// 그리고 개인 프로젝트에서 하던 라벨 가져오기(이식).
//
// 데이터 파일은 Firebase Storage `shared_projects/{pid}/data/{dataId}`에 둡니다(멤버만 접근, storage.rules).
// 받은 파일은 이 기기의 [LocalFileStore]에 같은 dataId로 보관하므로, 라벨링 화면은 원래 방식대로 읽습니다.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';

import '../../../infra/infra_providers.dart';

import '../../../core/models/data/data_info.dart';
import '../../../core/models/project/project_model.dart';
import '../../../infra/files/local_file_store.dart';
import '../../../infra/files/path_exists.dart';
import '../../../infra/folder/folder_access.dart';
import '../../data/services/unified_data_decoder.dart';
import '../sync/cloud_sync_engine.dart';
import '../sync/cloud_sync_provider.dart';
import 'collab_providers.dart';
import 'shared_remote.dart';

/// 데이터 항목 하나를 이 기기에서 읽을 수 있는 방법.
enum DataSource {
  /// 이 기기에 있음(원본 경로·브라우저 보관·데이터 자체에 포함)
  local,

  /// 인터넷 주소(누구나 바로 읽음)
  url,

  /// 연결한 폴더에 있지만 이 기기에서 아직 폴더를 연결하지 않음
  folder,

  /// 이 기기에는 없지만 공동 작업 저장소에 올라가 있어 받을 수 있음
  cloud,

  /// 어디에도 없음(올린 사람이 아직 공유하지 않음)
  missing,
}

@immutable
class DataAvailability {
  /// dataId → 상태
  final Map<String, DataSource> sources;

  /// 공동 작업 저장소에 올라간 dataId
  final Set<String> uploaded;

  const DataAvailability({required this.sources, required this.uploaded});

  int get total => sources.length;
  int count(DataSource s) => sources.values.where((v) => v == s).length;

  /// 지금 바로 라벨링할 수 있는 항목 수
  int get ready => count(DataSource.local) + count(DataSource.url);

  bool get complete => total > 0 && ready == total;

  List<String> idsOf(DataSource s) => [
    for (final e in sources.entries)
      if (e.value == s) e.key,
  ];

  /// 이 기기에 있지만 아직 올리지 않은 항목(URL 데이터는 올릴 필요 없음)
  List<String> get uploadable => [
    for (final e in sources.entries)
      if (e.value == DataSource.local && !uploaded.contains(e.key)) e.key,
  ];
}

@immutable
class UploadResult {
  final int uploaded;
  final int tooLarge;
  final int overQuota;
  final int failed;

  const UploadResult({this.uploaded = 0, this.tooLarge = 0, this.overQuota = 0, this.failed = 0});
}

typedef ProgressCallback = void Function(int done, int total);

bool _isUrl(String path) => path.startsWith('http://') || path.startsWith('https://');

/// 이름으로 항목을 맞출 때 쓰는 키(경로를 떼고 소문자).
String fileKey(String name) => name.split(RegExp(r'[\\/]')).last.toLowerCase();

class CollabDataController {
  CollabDataController(this.ref);
  final Ref ref;

  SharedProjectsRemote get _remote => ref.read(sharedRemoteProvider) ?? (throw StateError('sign-in required'));

  Map<String, int> _uploadedOf(String projectId) =>
      ref.read(sharedRemoteProvider)?.metas[projectId]?.dataFiles ?? ref.read(sharedMetaProvider(projectId))?.dataFiles ?? const {};

  /// 항목마다 이 기기에서 읽을 수 있는지 확인합니다(파일 내용은 읽지 않음).
  Future<DataAvailability> scan(Project project, {ProgressCallback? onProgress}) async {
    final files = ref.read(localFileStoreProvider);
    final folders = ref.read(folderAccessProvider);
    final uploaded = _uploadedOf(project.id).keys.toSet();
    final folderOk = <String, bool>{};
    final out = <String, DataSource>{};
    var i = 0;
    for (final d in project.dataInfos) {
      out[d.id] = await _sourceOf(d, files: files, folders: folders, folderOk: folderOk, uploaded: uploaded);
      onProgress?.call(++i, project.dataInfos.length);
    }
    return DataAvailability(sources: out, uploaded: uploaded);
  }

  Future<DataSource> _sourceOf(
    DataInfo d, {
    required LocalFileStore files,
    required FolderAccess folders,
    required Map<String, bool> folderOk,
    required Set<String> uploaded,
  }) async {
    final path = d.filePath?.trim() ?? '';
    if (_isUrl(path)) return DataSource.url;
    if (inlineBytesOf(d) != null) return DataSource.local;
    if (parseFolderPath(path) case (final folderId, _)) {
      final ok = folderOk[folderId] ??= folders.supported && await folders.permission(folderId) == FolderPermission.granted;
      if (ok) return DataSource.local;
    } else if (path.isNotEmpty && await localPathExists(path)) {
      return DataSource.local;
    }
    try {
      if (await files.has(d.id)) return DataSource.local;
    } catch (e) {
      debugPrint('⚠️ [CollabData] local check failed for ${d.fileName}: $e');
    }
    if (uploaded.contains(d.id)) return DataSource.cloud;
    return parseFolderPath(path) != null ? DataSource.folder : DataSource.missing;
  }

  /// 이 기기에서 항목 내용을 읽습니다(올릴 때). 없으면 null.
  Future<Uint8List?> _bytesOf(DataInfo d) async {
    final inline = inlineBytesOf(d);
    if (inline != null) return inline;
    final path = d.filePath?.trim() ?? '';
    if (parseFolderPath(path) case (final folderId, final rel)) {
      final b = await ref.read(folderAccessProvider).readFile(folderId, rel);
      if (b != null) return b;
    } else if (path.isNotEmpty && !_isUrl(path) && await localPathExists(path)) {
      try {
        return await ref.read(switchableStorageProvider).readDataBytes(d);
      } catch (e) {
        debugPrint('⚠️ [CollabData] read failed for ${d.fileName}: $e');
      }
    }
    return ref.read(localFileStoreProvider).get(d.id);
  }

  Future<void> _refreshMeta(String projectId) async {
    final m = ref.read(sharedRemoteProvider)?.metas[projectId];
    if (m == null) return;
    final prev = ref.read(sharedRegistryProvider)[projectId];
    await ref.read(sharedRegistryProvider.notifier).put(m.copyWith(labelCounts: prev?.labelCounts));
  }

  /// 이 기기에 있는 데이터를 공동 작업 저장소에 올립니다(소유자·편집자). URL 데이터는 올리지 않습니다.
  /// 파일 하나 50MB, 프로젝트 전체 1GB까지(무료 사용량 안에서 쓰도록 앱에서 제한).
  Future<UploadResult> uploadAll(Project project, DataAvailability availability, {ProgressCallback? onProgress}) async {
    final remote = _remote;
    final byId = {for (final d in project.dataInfos) d.id: d};
    final targets = availability.uploadable;
    var used = _uploadedOf(project.id).values.fold<int>(0, (a, b) => a + b);
    var uploaded = 0, tooLarge = 0, overQuota = 0, failed = 0, done = 0;
    try {
      for (final id in targets) {
        final d = byId[id];
        final bytes = d == null ? null : await _bytesOf(d);
        if (d == null || bytes == null) {
          failed++;
        } else if (bytes.length > SharedProjectsRemote.maxFileBytes) {
          tooLarge++;
        } else if (used + bytes.length > SharedProjectsRemote.maxProjectBytes) {
          overQuota++;
        } else {
          try {
            await remote.uploadData(project.id, id, bytes, mimeType: d.mimeType);
            used += bytes.length;
            uploaded++;
          } on SharedAccessLost {
            rethrow;
          } catch (e) {
            debugPrint('⚠️ [CollabData] upload failed for ${d.fileName}: $e');
            failed++;
          }
        }
        onProgress?.call(++done, targets.length);
      }
    } finally {
      await _refreshMeta(project.id);
    }
    return UploadResult(uploaded: uploaded, tooLarge: tooLarge, overQuota: overQuota, failed: failed);
  }

  /// 공동 작업 저장소에 있는 데이터를 이 기기로 받습니다. 받은 개수.
  Future<int> downloadAll(Project project, List<String> ids, {ProgressCallback? onProgress}) async {
    final remote = _remote;
    final files = ref.read(localFileStoreProvider);
    final byId = {for (final d in project.dataInfos) d.id: d};
    var got = 0, done = 0;
    for (final id in ids) {
      try {
        final bytes = await remote.downloadData(project.id, id);
        if (bytes != null) {
          await files.put(id, bytes, mimeType: byId[id]?.mimeType);
          got++;
        }
      } catch (e) {
        debugPrint('⚠️ [CollabData] download failed for $id: $e');
      }
      onProgress?.call(++done, ids.length);
    }
    return got;
  }

  /// 이 기기의 파일을 골라 같은 이름 항목에 연결합니다(이 기기에 보관). 연결한 개수.
  Future<int> linkPickedFiles(Project project, List<String> ids) async {
    final picked = await ref.read(dataInfoPickerProvider).pick();
    if (picked.isEmpty) return 0;
    final wanted = ids.toSet();
    final byName = <String, DataInfo>{};
    for (final d in project.dataInfos) {
      if (wanted.contains(d.id)) byName.putIfAbsent(fileKey(d.fileName), () => d);
    }
    final files = ref.read(localFileStoreProvider);
    var linked = 0;
    for (final p in picked) {
      final target = byName.remove(fileKey(p.fileName));
      if (target == null) continue;
      Uint8List? bytes = inlineBytesOf(p);
      if (bytes == null && (p.filePath?.isNotEmpty ?? false)) {
        try {
          bytes = await ref.read(switchableStorageProvider).readDataBytes(p);
        } catch (e) {
          debugPrint('⚠️ [CollabData] picked file read failed: $e');
        }
      }
      if (bytes == null) continue;
      await files.put(target.id, bytes, mimeType: p.mimeType ?? target.mimeType);
      linked++;
    }
    return linked;
  }

  /// 이 기기에서 아직 연결하지 않은 폴더를 다시 연결합니다. 연결한 폴더 수.
  Future<int> relinkFolders(Project project, List<String> ids) async {
    final folders = ref.read(folderAccessProvider);
    if (!folders.supported) return 0;
    final wanted = ids.toSet();
    final folderIds = {
      for (final d in project.dataInfos)
        if (wanted.contains(d.id))
          if (parseFolderPath(d.filePath) case (final id, _)) id,
    };
    var n = 0;
    for (final id in folderIds) {
      if (await folders.permission(id) == FolderPermission.prompt) {
        if (await folders.requestPermission(id)) n++;
      } else if (await folders.relinkFolder(id) != null) {
        n++;
      }
    }
    return n;
  }

  /// 같은 종류의 내 개인 프로젝트(공동 작업이 아닌 것) — 이전 작업 가져오기 후보.
  List<Project> importCandidates(Project target, List<Project> all) {
    final shared = ref.read(sharedRegistryProvider);
    return [
      for (final p in all)
        if (p.id != target.id && p.mode == target.mode && !shared.containsKey(p.id)) p,
    ];
  }

  /// 개인 프로젝트에서 하던 라벨을 파일 이름으로 맞춰 공동 작업 프로젝트로 가져옵니다.
  /// 공동 작업 쪽에 라벨이 없거나 내 라벨이 더 새로우면 가져옵니다. 가져온 개수.
  Future<int> importLabels({required Project target, required Project source}) async {
    if (target.mode != source.mode) return 0;
    final storage = ref.read(storageHelperProvider);
    final sourceNames = {for (final d in source.dataInfos) d.id: fileKey(d.fileName)};
    final targetByName = <String, DataInfo>{};
    final dup = <String>{};
    for (final d in target.dataInfos) {
      final k = fileKey(d.fileName);
      if (targetByName.containsKey(k)) dup.add(k);
      targetByName[k] = d;
    }
    final existing = {for (final m in await storage.loadAllLabelModels(target.id)) m.dataId: m};
    var n = 0;
    for (final m in await storage.loadAllLabelModels(source.id)) {
      final name = sourceNames[m.dataId];
      if (name == null || dup.contains(name)) continue;
      final t = targetByName[name];
      if (t == null) continue;
      final cur = existing[t.id];
      if (cur != null && !m.labeledAt.isAfter(cur.labeledAt)) continue;
      final entry = jsonDecode(jsonEncode(CloudSyncEngine.entryOf(m))) as Map<String, dynamic>;
      entry['data_id'] = t.id;
      entry['data_path'] = t.filePath ?? '';
      final moved = CloudSyncEngine.modelOf(entry, target.mode);
      await storage.saveLabelData(target.id, t.id, t.filePath ?? '', moved);
      n++;
    }
    if (n > 0) {
      ref.read(storageRevisionProvider.notifier).bump();
      await ref.read(cloudSyncProvider.notifier).syncProject(target.id);
    }
    return n;
  }
}

final collabDataProvider = Provider<CollabDataController>(CollabDataController.new);

/// 받은 공동 작업 프로젝트 중 아직 시작 설정(데이터 연결·이전 작업 가져오기)을 마치지 않은 것.
class CollabSetup extends Notifier<Set<String>> {
  static const _key = 'collab_setup_pending_v1';

  @override
  Set<String> build() => (ref.watch(sharedPreferencesProvider).getStringList(_key) ?? const []).toSet();

  Future<void> _save(Set<String> next) async {
    state = next;
    await ref.read(sharedPreferencesProvider).setStringList(_key, next.toList());
  }

  Future<void> markPending(String projectId) => _save({...state, projectId});

  Future<void> done(String projectId) async {
    if (state.contains(projectId)) await _save({...state}..remove(projectId));
  }

  Future<void> clear() => _save({});
}

final collabSetupProvider = NotifierProvider<CollabSetup, Set<String>>(CollabSetup.new);

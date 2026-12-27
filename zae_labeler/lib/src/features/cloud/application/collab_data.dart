// lib/src/features/cloud/application/collab_data.dart
//
// 공동 작업 데이터 파일: 받은 프로젝트의 데이터 연결 상태 확인·공동 작업 저장소로 올리기·받기,
// 그리고 개인 프로젝트에서 하던 라벨 가져오기(이식).
//
// 데이터 파일은 소유자 Google Drive "ZAE Labeler/<프로젝트>" 폴더에 둡니다(data_drive.dart).
// - 멤버 이메일로만 공유(기본): 멤버가 Drive를 연결하면 이메일을 남기고, 소유자가 폴더를 공유하면 피커로 골라 받습니다.
// - 링크 공유(소유자가 켬): 멤버가 로그인 없이 바로 받습니다.
// 개인 프로젝트도 같은 폴더로 내 다른 기기와 주고받습니다(backupToDrive·restoreFromDrive).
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
import '../../datasource/datasource.dart';
import 'cloud_sync_engine.dart';
import 'cloud_sync_provider.dart';
import 'collab_providers.dart';
import '../data/data_drive.dart';
import '../data/shared_remote.dart';
import '../domain/shared_project.dart';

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

  /// Drive 저장 공간이 가득 차 올리지 못한 수
  final int overQuota;
  final int failed;

  const UploadResult({this.uploaded = 0, this.tooLarge = 0, this.overQuota = 0, this.failed = 0});
}

/// 멤버가 받으려 했지만 소유자가 아직 Drive 폴더를 공유하지 않음(내 이메일은 남겨 둠)
class DriveShareNeeded implements Exception {
  final String email;
  const DriveShareNeeded(this.email);
  @override
  String toString() => 'DriveShareNeeded($email)';
}

/// 개인 프로젝트의 Drive 보관 상태
@immutable
class DriveBackupStatus {
  final String folderId;
  final Map<String, DriveEntry> entries;
  final DataAvailability availability;
  const DriveBackupStatus({required this.folderId, required this.entries, required this.availability});

  /// 이 기기에 없고 Drive에 있어 받을 수 있는 항목
  List<String> get downloadable => availability.idsOf(DataSource.cloud);
}

typedef ProgressCallback = void Function(int done, int total);

bool _isUrl(String path) => path.startsWith('http://') || path.startsWith('https://');

/// 이름으로 항목을 맞출 때 쓰는 키(경로를 떼고 소문자).
String fileKey(String name) => name.split(RegExp(r'[\\/]')).last.toLowerCase();

class CollabDataController {
  CollabDataController(this.ref);
  final Ref ref;

  SharedProjectsRemote get _remote => ref.read(sharedRemoteProvider) ?? (throw StateError('sign-in required'));

  DataDrive get _drive => ref.read(dataDriveProvider);

  SharedProjectMeta? _meta(String projectId) => ref.read(sharedRemoteProvider)?.metas[projectId] ?? ref.read(sharedMetaProvider(projectId));

  Map<String, int> _uploadedOf(String projectId) => _meta(projectId)?.dataFiles ?? const {};

  /// 항목마다 이 기기에서 읽을 수 있는지 확인합니다(파일 내용은 읽지 않음).
  /// [uploaded]를 주면 그 항목을 "받을 수 있음"으로 봅니다(개인 프로젝트 Drive 보관).
  Future<DataAvailability> scan(Project project, {ProgressCallback? onProgress, Set<String>? uploaded}) async {
    final files = ref.read(localFileStoreProvider);
    final folders = ref.read(folderAccessProvider);
    uploaded ??= _uploadedOf(project.id).keys.toSet();
    final folderOk = <String, bool>{};
    final out = <String, DataSource>{};
    var i = 0;
    final up = uploaded;
    for (final d in project.dataInfos) {
      out[d.id] = await _sourceOf(d, files: files, folders: folders, folderOk: folderOk, uploaded: up);
      onProgress?.call(++i, project.dataInfos.length);
    }
    return DataAvailability(sources: out, uploaded: up);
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

  /// [targets]를 Drive 폴더에 올립니다. 올린 항목의 크기(dataId → 바이트)를 [sizes]에 더합니다.
  Future<UploadResult> _push(
    Project project,
    String folder,
    List<String> targets,
    Map<String, DriveEntry> existing,
    Map<String, int> sizes, {
    ProgressCallback? onProgress,
  }) async {
    final drive = _drive;
    final byId = {for (final d in project.dataInfos) d.id: d};
    var uploaded = 0, tooLarge = 0, overQuota = 0, failed = 0, done = 0;
    for (final id in targets) {
      final d = byId[id];
      final bytes = d == null || overQuota > 0 ? null : await _bytesOf(d);
      if (overQuota > 0) {
        overQuota++;
      } else if (d == null || bytes == null) {
        failed++;
      } else if (bytes.length > driveDataMaxFileBytes) {
        tooLarge++;
      } else {
        try {
          await drive.upload(folder, dataId: id, fileName: d.fileName, bytes: bytes, mimeType: d.mimeType, replaceFileId: existing[id]?.fileId);
          sizes[id] = bytes.length;
          uploaded++;
        } on DriveException catch (e) {
          debugPrint('⚠️ [CollabData] upload failed for ${d.fileName}: $e');
          if (e.problem == DriveProblem.quotaExceeded) {
            overQuota++;
          } else if (e.problem == DriveProblem.noPermission || e.problem == DriveProblem.apiDisabled) {
            rethrow;
          } else {
            failed++;
          }
        }
      }
      onProgress?.call(++done, targets.length);
    }
    return UploadResult(uploaded: uploaded, tooLarge: tooLarge, overQuota: overQuota, failed: failed);
  }

  /// 소유자: 이 기기에 있는 데이터를 내 Google Drive 폴더에 올리고 멤버에게 공유합니다. URL 데이터는 올리지 않습니다.
  /// 버튼 처리 안에서 바로 불러야 Google 로그인 팝업이 막히지 않습니다.
  Future<UploadResult> uploadAll(Project project, DataAvailability availability, {ProgressCallback? onProgress}) async {
    final remote = _remote;
    final drive = _drive;
    await drive.connect();
    final meta = _meta(project.id);
    final folder = meta?.driveFolder ?? await drive.projectFolder(project.id, project.name);
    final sizes = {...?meta?.dataFiles};
    final existing = await drive.list(folder);
    UploadResult result;
    try {
      result = await _push(project, folder, availability.uploadable, existing, sizes, onProgress: onProgress);
    } finally {
      await remote.setDriveData(project.id, folder: folder, files: sizes);
      await _refreshMeta(project.id);
    }
    await shareWithMembers(project.id);
    return result;
  }

  /// 소유자: 아직 공유하지 않은 멤버 이메일에 Drive 폴더를 보기 권한으로 공유합니다. 공유한 수.
  Future<int> shareWithMembers(String projectId) async {
    final meta = _meta(projectId);
    final folder = meta?.driveFolder;
    if (meta == null || folder == null || meta.unsharedEmails.isEmpty) return 0;
    final drive = _drive;
    await drive.connect();
    final shared = {...meta.driveShared};
    var n = 0;
    try {
      for (final email in meta.unsharedEmails) {
        await drive.shareWith(folder, email);
        shared.add(email.toLowerCase());
        n++;
      }
    } finally {
      if (n > 0) {
        await _remote.setDriveData(projectId, shared: shared);
        await _refreshMeta(projectId);
      }
    }
    return n;
  }

  /// 소유자: "링크가 있는 사람 보기"를 켜거나 끕니다(멤버가 Google 로그인 없이 받음).
  Future<void> setLinkSharing(String projectId, bool on) async {
    final meta = _meta(projectId);
    final folder = meta?.driveFolder;
    if (folder == null) return;
    final drive = _drive;
    await drive.connect();
    await drive.setPublic(folder, on);
    await _remote.setDriveData(projectId, public: on);
    await _refreshMeta(projectId);
  }

  /// 소유자 Drive에 있는 데이터를 이 기기로 받습니다. 받은 개수.
  /// 링크 공유면 로그인 없이 받고, 아니면 내 Google 계정으로 받습니다. 아직 공유받지 못했으면
  /// 내 이메일을 남기고 [DriveShareNeeded]를 던집니다(소유자가 앱을 열면 공유됨).
  Future<int> downloadAll(Project project, List<String> ids, {ProgressCallback? onProgress, String? locale}) async {
    final meta = _meta(project.id);
    final folder = meta?.driveFolder;
    if (meta == null || folder == null || ids.isEmpty) return 0;
    final drive = _drive;
    final Map<String, DriveEntry> found;
    final public = meta.drivePublic;
    if (public) {
      found = await drive.list(folder, public: true);
    } else {
      final email = await drive.connect();
      final uid = ref.read(currentUidProvider);
      if (meta.owner != uid && !meta.driveShared.contains(email.toLowerCase())) {
        if (uid != null && meta.emails[uid] != email) {
          await _remote.setMyEmail(project.id, email);
          await _refreshMeta(project.id);
        }
        throw DriveShareNeeded(email);
      }
      found = {...await drive.list(folder)};
      // `drive.file` 권한: 처음에는 멤버가 피커로 파일을 골라야 앱이 읽을 수 있습니다.
      if (ids.any((id) => !found.containsKey(id))) {
        for (final e in await drive.pickFrom(folder, locale: locale) ?? const <DriveEntry>[]) {
          found[e.dataId] = e;
        }
      }
    }
    return _pull(project, ids, found, public: public, onProgress: onProgress);
  }

  Future<int> _pull(Project project, List<String> ids, Map<String, DriveEntry> found, {bool public = false, ProgressCallback? onProgress}) async {
    final drive = _drive;
    final files = ref.read(localFileStoreProvider);
    final byId = {for (final d in project.dataInfos) d.id: d};
    var got = 0, done = 0;
    for (final id in ids) {
      final e = found[id];
      if (e != null) {
        try {
          final bytes = await drive.download(e.fileId, public: public);
          await files.put(id, bytes, mimeType: byId[id]?.mimeType);
          got++;
        } on DriveException catch (err) {
          debugPrint('⚠️ [CollabData] download failed for $id: $err');
          if (err.problem == DriveProblem.apiDisabled) rethrow;
        }
      }
      onProgress?.call(++done, ids.length);
    }
    return got;
  }

  // ── 개인 프로젝트: 내 Google Drive로 다른 기기와 주고받기 ──

  /// 내 Drive 폴더의 상태를 확인합니다(필요하면 로그인 팝업). 버튼 처리 안에서 바로 불러야 합니다.
  Future<DriveBackupStatus> driveStatus(Project project, {ProgressCallback? onProgress}) async {
    final drive = _drive;
    await drive.connect();
    final folder = await drive.projectFolder(project.id, project.name);
    final entries = await drive.list(folder);
    final a = await scan(project, onProgress: onProgress, uploaded: entries.keys.toSet());
    return DriveBackupStatus(folderId: folder, entries: entries, availability: a);
  }

  /// 이 기기에만 있는 데이터를 내 Drive에 올립니다.
  Future<UploadResult> backupToDrive(Project project, DriveBackupStatus status, {ProgressCallback? onProgress}) async {
    await _drive.connect();
    return _push(project, status.folderId, status.availability.uploadable, status.entries, {}, onProgress: onProgress);
  }

  /// 이 기기에 없는 데이터를 내 Drive에서 받습니다([ids]를 주면 그 순서로 그것만). 받은 개수.
  Future<int> restoreFromDrive(Project project, DriveBackupStatus status, {ProgressCallback? onProgress, List<String>? ids}) async {
    await _drive.connect();
    return _pull(project, ids ?? status.downloadable, status.entries, onProgress: onProgress);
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

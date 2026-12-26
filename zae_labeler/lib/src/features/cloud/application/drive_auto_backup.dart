// lib/src/features/cloud/application/drive_auto_backup.dart
//
// 개인 프로젝트 "Drive에 자동 보관"(웹).
// - 켜 둔 프로젝트에 파일이 늘면, Drive가 연결돼 있을 때(로그인 토큰 약 1시간) 뒤에서 올립니다.
//   연결이 끊겼으면 올릴 개수만 세어 두고, 라벨링 화면에서 "연결하고 올리기" 버튼을 보여 줍니다
//   (Google 팝업은 버튼을 눌렀을 때만 열 수 있음).
// - 다른 기기에서 프로젝트를 열면 이 기기에 없는 파일 수를 세어 "Drive에서 받기"를 안내합니다.
// - Drive에 있다고 확인한 항목은 이 기기 설정에 적어 두어, 연결 전에도 올릴 개수를 셀 수 있게 합니다.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/project/project_model.dart';
import '../../project/project.dart';
import '../data/data_drive.dart';
import 'collab_data.dart';
import 'collab_providers.dart';

/// 프로젝트 하나의 자동 보관 상태
@immutable
class DriveSync {
  /// Drive가 지금 연결돼 있는지(아니면 버튼으로 연결해야 함)
  final bool connected;

  /// 이 기기에만 있어 Drive에 올릴 항목 수
  final int toUpload;

  /// 이 기기에 없는 항목 수. 연결돼 있으면 Drive에 있는 것만 셉니다.
  final int toDownload;

  /// 올리는 중이면 true, 받는 중이면 false, 쉬는 중이면 null
  final bool? uploading;
  final (int, int)? progress;

  /// 마지막으로 끝낸 작업: 올린 개수·받은 개수
  final int lastUploaded;
  final int lastDownloaded;
  final Object? error;

  const DriveSync({
    this.connected = false,
    this.toUpload = 0,
    this.toDownload = 0,
    this.uploading,
    this.progress,
    this.lastUploaded = 0,
    this.lastDownloaded = 0,
    this.error,
  });

  bool get busy => uploading != null;

  DriveSync copyWith({
    bool? connected,
    int? toUpload,
    int? toDownload,
    bool? Function()? uploading,
    (int, int)? Function()? progress,
    int? lastUploaded,
    int? lastDownloaded,
    Object? Function()? error,
  }) => DriveSync(
    connected: connected ?? this.connected,
    toUpload: toUpload ?? this.toUpload,
    toDownload: toDownload ?? this.toDownload,
    uploading: uploading != null ? uploading() : this.uploading,
    progress: progress != null ? progress() : this.progress,
    lastUploaded: lastUploaded ?? this.lastUploaded,
    lastDownloaded: lastDownloaded ?? this.lastDownloaded,
    error: error != null ? error() : this.error,
  );
}

/// projectId → 자동 보관 상태. 앱 루트에서 watch해 두면 파일이 늘 때 바로 올립니다.
class DriveAutoBackup extends Notifier<Map<String, DriveSync>> {
  static const _knownPrefix = 'drive_known_v1:';

  /// 마지막으로 본 프로젝트별 항목 id(늘었는지 비교용)
  final Map<String, Set<String>> _seen = {};
  final Set<String> _running = {};

  @override
  Map<String, DriveSync> build() {
    ref.listen<AsyncValue<List<Project>>>(projectListProvider, (_, next) {
      final list = next.value;
      if (list != null) _onProjects(list);
    }, fireImmediately: true);
    return const {};
  }

  DataDrive get _drive => ref.read(dataDriveProvider);
  CollabDataController get _ctl => ref.read(collabDataProvider);

  /// 이 프로젝트에서 자동 보관을 쓸 수 있는지(웹 + 개인 프로젝트)
  bool supports(Project p) => _drive.available && ref.read(sharedMetaProvider(p.id)) == null;

  bool _on(Project p) => p.driveBackup && supports(p);

  void _onProjects(List<Project> list) {
    for (final p in list) {
      final ids = {for (final d in p.dataInfos) d.id};
      final before = _seen[p.id];
      _seen[p.id] = ids;
      if (!_on(p)) continue;
      // 처음 본 프로젝트는 라벨링 화면을 열 때 셉니다. 항목이 늘었을 때만 바로 확인합니다.
      if (before != null && ids.difference(before).isNotEmpty) unawaited(refresh(p));
    }
  }

  Set<String> _known(String projectId) => (ref.read(sharedPreferencesProvider).getStringList('$_knownPrefix$projectId') ?? const []).toSet();

  Future<void> _saveKnown(String projectId, Iterable<String> ids) => ref.read(sharedPreferencesProvider).setStringList('$_knownPrefix$projectId', ids.toList());

  void _put(String projectId, DriveSync s) => state = {...state, projectId: s};

  DriveSync _of(String projectId) => state[projectId] ?? const DriveSync();

  /// 상태를 다시 셉니다. 연결돼 있으면 Drive를 확인하고, [upload]면 올릴 것을 뒤에서 올립니다.
  Future<void> refresh(Project project, {bool upload = true}) async {
    if (!_on(project) || _running.contains(project.id)) return;
    _running.add(project.id);
    try {
      if (_drive.email == null) {
        final a = await _ctl.scan(project, uploaded: _known(project.id));
        _put(project.id, _of(project.id).copyWith(connected: false, toUpload: a.uploadable.length, toDownload: a.total - a.ready));
        return;
      }
      await _sync(project, upload: upload);
    } catch (e) {
      debugPrint('⚠️ [DriveAutoBackup] ${project.name}: $e');
      _put(project.id, _of(project.id).copyWith(uploading: () => null, progress: () => null, error: () => e));
    } finally {
      _running.remove(project.id);
    }
  }

  Future<DriveBackupStatus> _status(Project project) async {
    final s = await _ctl.driveStatus(project);
    await _saveKnown(project.id, s.entries.keys);
    _put(project.id, _of(project.id).copyWith(connected: true, toUpload: s.availability.uploadable.length, toDownload: s.downloadable.length));
    return s;
  }

  Future<void> _sync(Project project, {required bool upload}) async {
    final s = await _status(project);
    if (!upload || s.availability.uploadable.isEmpty) return;
    _put(project.id, _of(project.id).copyWith(uploading: () => true, progress: () => null, error: () => null));
    final r = await _ctl.backupToDrive(project, s, onProgress: (d, t) => _put(project.id, _of(project.id).copyWith(progress: () => (d, t))));
    _put(project.id, _of(project.id).copyWith(uploading: () => null, progress: () => null, lastUploaded: r.uploaded));
    await _status(project);
  }

  /// 버튼: Drive를 연결하고(필요하면 팝업) 올릴 것은 올립니다. 버튼 처리 안에서 다른 await 없이 바로 부릅니다.
  Future<void> connectAndSync(Project project) async {
    try {
      await _drive.connect();
    } catch (e) {
      _put(project.id, _of(project.id).copyWith(error: () => e));
      return;
    }
    await refresh(project);
  }

  /// 버튼: 이 기기에 없는 파일을 Drive에서 받습니다. [first]를 주면 그 항목부터 받습니다. 받은 개수.
  Future<int> download(Project project, {String? first}) async {
    try {
      await _drive.connect();
      _running.add(project.id);
      final s = await _status(project);
      final ids = [...s.downloadable];
      if (first != null && ids.remove(first)) ids.insert(0, first);
      if (ids.isEmpty) return 0;
      _put(project.id, _of(project.id).copyWith(uploading: () => false, progress: () => null, error: () => null));
      final n = await _ctl.restoreFromDrive(
        project,
        DriveBackupStatus(folderId: s.folderId, entries: s.entries, availability: s.availability),
        onProgress: (d, t) => _put(project.id, _of(project.id).copyWith(progress: () => (d, t))),
        ids: ids,
      );
      _put(project.id, _of(project.id).copyWith(uploading: () => null, progress: () => null, lastDownloaded: n));
      await _status(project);
      return n;
    } catch (e) {
      debugPrint('⚠️ [DriveAutoBackup] download ${project.name}: $e');
      _put(project.id, _of(project.id).copyWith(uploading: () => null, progress: () => null, error: () => e));
      return 0;
    } finally {
      _running.remove(project.id);
    }
  }

  /// 버튼: 자동 보관을 켜거나 끕니다. 켤 때는 연결하고(팝업) 이 기기 파일을 올립니다.
  Future<void> setEnabled(Project project, bool on) async {
    if (on) {
      await _drive.connect();
    }
    final next = project.copyWith(driveBackup: on);
    await ref.read(projectListProvider.notifier).upsert(next);
    if (on) {
      await refresh(next);
    } else {
      state = {...state}..remove(project.id);
    }
  }

  /// 로그아웃할 때: 이 기기에 적어 둔 Drive 상태를 지웁니다.
  Future<void> forgetAll() async {
    final prefs = ref.read(sharedPreferencesProvider);
    for (final k in prefs.getKeys().where((k) => k.startsWith(_knownPrefix)).toList()) {
      await prefs.remove(k);
    }
    _seen.clear();
    state = const {};
  }
}

final driveAutoBackupProvider = NotifierProvider<DriveAutoBackup, Map<String, DriveSync>>(DriveAutoBackup.new);

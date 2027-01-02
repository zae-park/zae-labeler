// test/support/fake_data_drive.dart
//
// Google Drive 메모리 구현. 여러 기기·사용자가 같은 [FakeDriveCloud]를 쓰면 서로의 파일이 보입니다.
// `drive.file` 규칙을 흉내 냅니다: 앱은 내가 만든 파일과 피커로 고른 파일만 읽습니다.
import 'package:flutter/foundation.dart';

import 'package:zae_labeler/src/features/cloud/data/data_drive.dart';
import 'package:zae_labeler/src/features/datasource/datasource.dart';

class FakeFolder {
  final String id;
  final String owner;
  final String projectId;
  bool public = false;
  final Set<String> readers = {};
  FakeFolder(this.id, this.owner, this.projectId);
}

class FakeDriveFile {
  final String id;
  final String folder;
  final String owner;
  String name;
  Uint8List bytes;
  FakeDriveFile(this.id, this.folder, this.owner, this.name, this.bytes);
}

class FakeDriveCloud {
  int _seq = 0;
  String nextId(String p) => '$p${++_seq}';
  final Map<String, FakeFolder> folders = {};
  final Map<String, FakeDriveFile> files = {};

  /// 이메일 → 앱이 읽을 수 있는 파일(피커로 고른 것)
  final Map<String, Set<String>> granted = {};

  /// 피커를 몇 번 열었는지
  int picks = 0;

  /// true면 피커를 닫음
  bool cancelPicker = false;

  /// 저장 공간이 가득 참
  bool quotaFull = false;

  List<FakeDriveFile> filesIn(String folder) => files.values.where((f) => f.folder == folder).toList();
}

class FakeDataDrive implements DataDrive {
  FakeDataDrive(this.cloud, this.account, {this.available = true, bool? canPick}) : canPick = canPick ?? available;

  final FakeDriveCloud cloud;
  final String account;
  @override
  final bool available;

  /// 피커까지 되는지(웹). 데스크톱 앱은 false.
  @override
  final bool canPick;

  bool _connected = false;
  int connects = 0;

  String get _me => _connected ? account : throw const DriveException(DriveProblem.noPermission, 'not connected');

  @override
  String? get email => _connected ? account : null;

  @override
  Future<void> prepare() async {}

  @override
  Future<String> connect() async {
    connects++;
    _connected = true;
    return account;
  }

  bool _canRead(FakeDriveFile f) => f.owner == account || (cloud.granted[account]?.contains(f.id) ?? false);

  DriveEntry _entry(FakeDriveFile f) => DriveEntry(fileId: f.id, dataId: driveDataIdOf(f.name)!, name: f.name, size: f.bytes.length);

  @override
  Future<String> projectFolder(String projectId, String projectName) async {
    final me = _me;
    final found = cloud.folders.values.where((f) => f.owner == me && f.projectId == projectId).firstOrNull;
    if (found != null) return found.id;
    final id = cloud.nextId('folder');
    cloud.folders[id] = FakeFolder(id, me, projectId);
    return id;
  }

  @override
  Future<Map<String, DriveEntry>> list(String folderId, {bool public = false}) async {
    final folder = cloud.folders[folderId] ?? (throw const DriveException(DriveProblem.notFound));
    if (public) {
      if (!folder.public) throw const DriveException(DriveProblem.notFound);
      return {for (final f in cloud.filesIn(folderId)) driveDataIdOf(f.name)!: _entry(f)};
    }
    _me;
    return {
      for (final f in cloud.filesIn(folderId))
        if (_canRead(f)) driveDataIdOf(f.name)!: _entry(f),
    };
  }

  @override
  Future<String> upload(
    String folderId, {
    required String dataId,
    required String fileName,
    required Uint8List bytes,
    String? mimeType,
    String? replaceFileId,
  }) async {
    final me = _me;
    if (cloud.quotaFull) throw const DriveException(DriveProblem.quotaExceeded);
    final folder = cloud.folders[folderId]!;
    if (folder.owner != me) throw const DriveException(DriveProblem.noPermission);
    if (replaceFileId != null) {
      cloud.files[replaceFileId]!.bytes = Uint8List.fromList(bytes);
      return replaceFileId;
    }
    final id = cloud.nextId('file');
    cloud.files[id] = FakeDriveFile(id, folderId, me, '${dataId}__$fileName', Uint8List.fromList(bytes));
    return id;
  }

  @override
  Future<Uint8List> download(String fileId, {bool public = false}) async {
    final f = cloud.files[fileId] ?? (throw const DriveException(DriveProblem.notFound));
    if (public ? !cloud.folders[f.folder]!.public : !_canRead(f)) throw const DriveException(DriveProblem.notFound);
    return f.bytes;
  }

  @override
  Future<List<DriveEntry>?> pickFrom(String folderId, {String? locale}) async {
    final me = _me;
    cloud.picks++;
    if (cloud.cancelPicker) return null;
    final folder = cloud.folders[folderId];
    if (folder == null || (folder.owner != me && !folder.readers.contains(me))) return const [];
    final picked = cloud.filesIn(folderId);
    cloud.granted.putIfAbsent(me, () => {}).addAll(picked.map((f) => f.id));
    return [for (final f in picked) _entry(f)];
  }

  @override
  Future<void> shareWith(String folderId, String email) async {
    final me = _me;
    final folder = cloud.folders[folderId]!;
    if (folder.owner != me) throw const DriveException(DriveProblem.noPermission);
    folder.readers.add(email);
  }

  @override
  Future<void> setPublic(String folderId, bool on) async {
    final me = _me;
    final folder = cloud.folders[folderId]!;
    if (folder.owner != me) throw const DriveException(DriveProblem.noPermission);
    folder.public = on;
  }
}

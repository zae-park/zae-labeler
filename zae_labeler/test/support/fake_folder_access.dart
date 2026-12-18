// test/support/fake_folder_access.dart
import 'dart:typed_data';

import 'package:zae_labeler/src/platform_helpers/folder/folder_access.dart';

/// 메모리 폴더. 권한 상태를 바꿔 가며 테스트합니다.
class FakeFolderAccess implements FolderAccess {
  FakeFolderAccess({this.supported = true});

  @override
  final bool supported;

  /// 폴더 id → (이름, 상대경로 → 내용)
  final Map<String, (String, Map<String, Uint8List>)> folders = {};
  final Map<String, FolderPermission> perms = {};

  /// 다음 pickFolder/relinkFolder가 돌려줄 폴더(이름, 파일)
  (String, Map<String, Uint8List>)? nextPick;
  int requests = 0;

  @override
  Future<LinkedFolder?> pickFolder() async => _link('f${folders.length + 1}');

  @override
  Future<LinkedFolder?> relinkFolder(String folderId) async => _link(folderId);

  /// 테스트: 끌어다 놓은 폴더 핸들 대신 문자열을 넘기면 [nextPick]으로 연결합니다.
  @override
  Future<LinkedFolder?> linkDropped(Object handle) async => handle is String ? _link('f${folders.length + 1}') : null;

  LinkedFolder? _link(String id) {
    final pick = nextPick;
    if (pick == null) return null;
    folders[id] = pick;
    perms[id] = FolderPermission.granted;
    return LinkedFolder(
      id: id,
      name: pick.$1,
      files: [
        for (final k in pick.$2.keys)
          if (isLabelableFile(k)) k,
      ]..sort(),
    );
  }

  @override
  Future<FolderPermission> permission(String folderId) async =>
      folders.containsKey(folderId) ? (perms[folderId] ?? FolderPermission.prompt) : FolderPermission.missing;

  @override
  Future<bool> requestPermission(String folderId) async {
    requests++;
    if (!folders.containsKey(folderId)) return false;
    perms[folderId] = FolderPermission.granted;
    return true;
  }

  @override
  Future<String?> nameOf(String folderId) async => folders[folderId]?.$1;

  @override
  Future<Uint8List?> readFile(String folderId, String relativePath) async =>
      perms[folderId] == FolderPermission.granted ? folders[folderId]?.$2[relativePath] : null;
}

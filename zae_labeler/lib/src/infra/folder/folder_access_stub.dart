import 'dart:typed_data';

import 'folder_access.dart';

/// 웹이 아닌 플랫폼: 폴더 연결 없음(데스크톱은 실제 파일 경로를 씁니다).
class _Unsupported implements FolderAccess {
  @override
  bool get supported => false;
  @override
  Future<LinkedFolder?> pickFolder() async => null;
  @override
  Future<LinkedFolder?> relinkFolder(String folderId) async => null;
  @override
  Future<LinkedFolder?> linkDropped(Object handle) async => null;
  @override
  Future<FolderPermission> permission(String folderId) async => FolderPermission.missing;
  @override
  Future<bool> requestPermission(String folderId) async => false;
  @override
  Future<String?> nameOf(String folderId) async => null;
  @override
  Future<Uint8List?> readFile(String folderId, String relativePath) async => null;
}

FolderAccess createFolderAccess() => _Unsupported();

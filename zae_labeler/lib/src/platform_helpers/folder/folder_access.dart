// lib/src/platform_helpers/folder/folder_access.dart
//
// 연결한 폴더에서 파일을 바로 읽기 (웹: File System Access API, 크롬·엣지 등).
//
// 브라우저는 보안상 일반 파일 경로를 쓸 수 없습니다. 대신 사용자가 폴더를 한 번 고르면 그 폴더의
// "핸들"을 IndexedDB에 보관해 두고, 다음에 다시 열 때도 복사 없이 디스크에서 읽습니다.
// 데이터 항목에는 `folder://<폴더id>/<상대경로>`만 저장합니다.
import 'dart:typed_data';

import '../../core/models/data/file_type.dart';
import '../../core/models/project/project_model.dart';
import 'folder_access_stub.dart' if (dart.library.js_interop) 'folder_access_web.dart' as impl;

/// 폴더 접근 권한 상태.
enum FolderPermission {
  granted,

  /// 사용자가 허용을 눌러야 함(버튼 클릭 같은 사용자 동작 안에서 요청)
  prompt,
  denied,

  /// 이 브라우저에 연결 기록이 없음(다른 기기에서 만든 프로젝트 등) → 폴더를 다시 연결해야 함
  missing,
}

/// 연결한 폴더.
class LinkedFolder {
  final String id;
  final String name;

  /// 폴더 안 지원 파일들의 상대 경로(`sub/a.png`)
  final List<String> files;

  const LinkedFolder({required this.id, required this.name, required this.files});
}

abstract class FolderAccess {
  /// 이 브라우저에서 폴더 연결을 쓸 수 있는지(크롬·엣지 등 데스크톱 크로미움).
  bool get supported;

  /// 폴더 선택창을 열어 연결합니다. 취소하면 null.
  Future<LinkedFolder?> pickFolder();

  /// 같은 폴더를 다시 연결합니다(다른 브라우저·기기에서 만든 프로젝트를 이어서 쓸 때). 폴더 id는 그대로.
  Future<LinkedFolder?> relinkFolder(String folderId);

  /// 끌어다 놓은 폴더(브라우저 폴더 핸들, [DroppedItems.folders])를 연결합니다. 폴더가 아니면 null.
  Future<LinkedFolder?> linkDropped(Object handle);

  Future<FolderPermission> permission(String folderId);

  /// 접근 허용을 요청합니다. 버튼을 누른 직후처럼 사용자 동작 안에서 불러야 합니다.
  Future<bool> requestPermission(String folderId);

  Future<String?> nameOf(String folderId);

  /// 폴더 안 파일 내용. 권한이 없거나 파일이 없으면 null.
  Future<Uint8List?> readFile(String folderId, String relativePath);
}

/// 이 플랫폼의 기본 구현(웹이 아니면 지원 안 함).
FolderAccess createFolderAccess() => impl.createFolderAccess();

/// 앱 전체가 함께 쓰는 인스턴스(폴더 핸들 캐시 공유).
final FolderAccess defaultFolderAccess = createFolderAccess();

// ─────────────────────────────────────────────────────────────────────────────
// 경로 규칙
// ─────────────────────────────────────────────────────────────────────────────

const folderScheme = 'folder://';

String folderPath(String folderId, String relativePath) => '$folderScheme$folderId/$relativePath';

/// `folder://<id>/<상대경로>` → (id, 상대경로). 형식이 아니면 null.
(String, String)? parseFolderPath(String? path) {
  if (path == null || !path.startsWith(folderScheme)) return null;
  final rest = path.substring(folderScheme.length);
  final slash = rest.indexOf('/');
  if (slash <= 0 || slash == rest.length - 1) return null;
  return (rest.substring(0, slash), rest.substring(slash + 1));
}

/// 프로젝트가 쓰는 연결 폴더 id.
Set<String> folderIdsOf(Project project) => {
  for (final d in project.dataInfos)
    if (parseFolderPath(d.filePath) case (final id, _)) id,
};

/// 라벨링할 수 있는 파일인지(이미지·JSON·CSV). 숨김 파일은 제외.
bool isLabelableFile(String relativePath) {
  final name = relativePath.split('/').last;
  if (name.startsWith('.')) return false;
  return FileTypeX.fromFilename(name) != FileType.unsupported;
}

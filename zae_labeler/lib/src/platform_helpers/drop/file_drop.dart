// lib/src/platform_helpers/drop/file_drop.dart
//
// 파일·폴더를 페이지에 끌어다 놓기(웹). 다른 플랫폼은 지원 안 함.
// 폴더는 크롬·엣지에서 폴더 핸들로 받아 "폴더 연결"과 같이 복사 없이 연결합니다.
import 'dart:typed_data';

import 'file_drop_stub.dart' if (dart.library.js_interop) 'file_drop_web.dart' as impl;

class DroppedFile {
  final String name;
  final Uint8List bytes;
  final String? mimeType;
  const DroppedFile({required this.name, required this.bytes, this.mimeType});
}

class DroppedItems {
  final List<DroppedFile> files;

  /// 폴더 핸들(브라우저 객체). `FolderAccess.linkDropped`로 연결합니다.
  final List<Object> folders;

  const DroppedItems({this.files = const [], this.folders = const []});

  bool get isEmpty => files.isEmpty && folders.isEmpty;
}

abstract class FileDropTarget {
  bool get supported;

  /// 페이지 전체에서 끌어다 놓기를 받기 시작합니다. 돌려준 함수를 부르면 그만 받습니다.
  /// [onHover]: 파일을 끌고 페이지 위에 있는 동안 true.
  void Function() listen({required void Function(bool hovering) onHover, required void Function(DroppedItems items) onDrop});
}

FileDropTarget createFileDropTarget() => impl.createFileDropTarget();

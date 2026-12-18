// lib/src/platform_helpers/drop/file_drop_web.dart
import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'file_drop.dart';

FileDropTarget createFileDropTarget() => _WebDrop();

class _WebDrop implements FileDropTarget {
  @override
  bool get supported => true;

  static bool _hasFiles(web.DragEvent e) {
    final types = e.dataTransfer?.types.toDart ?? const <JSString>[];
    return types.any((t) => t.toDart == 'Files');
  }

  @override
  void Function() listen({required void Function(bool hovering) onHover, required void Function(DroppedItems items) onDrop}) {
    Timer? leave;
    void hover(bool on) {
      leave?.cancel();
      if (on) {
        // dragover는 계속 오므로, 잠시 안 오면 페이지를 벗어난 것으로 봅니다.
        leave = Timer(const Duration(milliseconds: 250), () => onHover(false));
      }
      onHover(on);
    }

    final over = ((web.DragEvent e) {
      if (!_hasFiles(e)) return;
      e.preventDefault();
      e.dataTransfer?.dropEffect = 'copy';
      hover(true);
    }).toJS;

    final drop = ((web.DragEvent e) {
      if (!_hasFiles(e)) return;
      e.preventDefault();
      hover(false);
      leave?.cancel();
      final items = e.dataTransfer?.items;
      if (items == null) return;
      // 이벤트가 끝나면 항목을 읽을 수 없으므로, 여기서 바로 핸들·파일을 꺼내 둡니다.
      final pending = <(web.File?, Future<JSObject?>?)>[];
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        if (item.kind != 'file') continue;
        final handle = item.has('getAsFileSystemHandle') ? item.callMethod<JSPromise<JSObject?>>('getAsFileSystemHandle'.toJS).toDart : null;
        pending.add((item.getAsFile(), handle));
      }
      unawaited(
        _collect(pending).then((r) {
          if (!r.isEmpty) onDrop(r);
        }),
      );
    }).toJS;

    web.window.addEventListener('dragover', over);
    web.window.addEventListener('drop', drop);
    return () {
      leave?.cancel();
      web.window.removeEventListener('dragover', over);
      web.window.removeEventListener('drop', drop);
    };
  }

  /// 폴더는 핸들로, 파일은 드롭 순간 꺼낸 File로 읽습니다(핸들이 없으면 그대로 파일).
  static Future<DroppedItems> _collect(List<(web.File?, Future<JSObject?>?)> pending) async {
    final files = <DroppedFile>[];
    final folders = <Object>[];
    for (final (file, handleFuture) in pending) {
      try {
        JSObject? handle;
        try {
          handle = await handleFuture;
        } catch (_) {}
        if (handle != null && (handle['kind'] as JSString?)?.toDart == 'directory') {
          folders.add(handle);
          continue;
        }
        final f = file ?? (handle == null ? null : await (handle as web.FileSystemFileHandle).getFile().toDart);
        if (f == null) continue;
        final buffer = await f.arrayBuffer().toDart;
        files.add(DroppedFile(name: f.name, bytes: buffer.toDart.asUint8List(), mimeType: f.type.isEmpty ? null : f.type));
      } catch (_) {
        // 읽을 수 없는 항목은 건너뜁니다.
      }
    }
    return DroppedItems(files: files, folders: folders);
  }
}

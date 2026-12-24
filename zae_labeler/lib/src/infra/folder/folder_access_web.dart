// lib/src/infra/folder/folder_access_web.dart
//
// File System Access API(크롬·엣지 등). `showDirectoryPicker`, 권한 확인, 폴더 순회는 표준 진행 중이라
// package:web에 없어 직접 연결합니다. 폴더 핸들은 IndexedDB(`zae_labeler_folders`)에 그대로 보관합니다
// (브라우저가 핸들을 구조화 복제로 저장할 수 있음).
import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:web/web.dart' as web;

import 'folder_access.dart';

@JS('showDirectoryPicker')
external JSPromise<web.FileSystemDirectoryHandle> _showDirectoryPicker([JSObject? options]);

extension type _PermissionDescriptor._(JSObject _) implements JSObject {
  external factory _PermissionDescriptor({String mode});
}

extension _HandlePermission on web.FileSystemHandle {
  external JSPromise<JSString> queryPermission(_PermissionDescriptor descriptor);
  external JSPromise<JSString> requestPermission(_PermissionDescriptor descriptor);
}

FolderPermission _permissionOf(String state) => switch (state) {
  'granted' => FolderPermission.granted,
  'denied' => FolderPermission.denied,
  _ => FolderPermission.prompt,
};

class WebFolderAccess implements FolderAccess {
  WebFolderAccess({this.dbName = 'zae_labeler_folders'});

  final String dbName;
  static const _store = 'handles';
  static const _maxFiles = 20000;

  final Map<String, web.FileSystemDirectoryHandle> _cache = {};
  final Map<String, String> _names = {};

  @override
  bool get supported => globalContext.has('showDirectoryPicker');

  // ── IndexedDB ──────────────────────────────────────────────────────────────

  Future<JSAny?> _request(web.IDBRequest r) {
    final c = Completer<JSAny?>();
    r.onsuccess = ((web.Event _) => c.complete(r.result)).toJS;
    r.onerror = ((web.Event _) => c.completeError(StateError('IndexedDB: ${r.error?.message}'))).toJS;
    return c.future;
  }

  Future<web.IDBDatabase>? _db;
  Future<web.IDBDatabase> get _database => _db ??= () {
    final req = web.window.indexedDB.open(dbName, 1);
    req.onupgradeneeded = ((web.Event _) {
      final db = req.result as web.IDBDatabase;
      if (!db.objectStoreNames.contains(_store)) db.createObjectStore(_store);
    }).toJS;
    return _request(req).then((v) => v as web.IDBDatabase);
  }();

  Future<void> _put(String id, web.FileSystemDirectoryHandle handle) async {
    final db = await _database;
    final record = JSObject()
      ..['handle'] = handle
      ..['name'] = handle.name.toJS;
    await _request(db.transaction(_store.toJS, 'readwrite').objectStore(_store).put(record, id.toJS));
  }

  Future<web.FileSystemDirectoryHandle?> _handle(String id) async {
    final cached = _cache[id];
    if (cached != null) return cached;
    final db = await _database;
    final record = await _request(db.transaction(_store.toJS, 'readonly').objectStore(_store).get(id.toJS));
    if (record == null || record.isUndefinedOrNull) return null;
    final obj = record as JSObject;
    final handle = obj['handle'] as web.FileSystemDirectoryHandle?;
    if (handle == null) return null;
    _cache[id] = handle;
    _names[id] = (obj['name'] as JSString?)?.toDart ?? handle.name;
    return handle;
  }

  // ── 연결 ───────────────────────────────────────────────────────────────────

  static String _newId() {
    final r = math.Random.secure();
    return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  @override
  Future<LinkedFolder?> pickFolder() async {
    final handle = await _pick();
    return handle == null ? null : linkHandle(handle);
  }

  @override
  Future<LinkedFolder?> relinkFolder(String folderId) async {
    final handle = await _pick();
    return handle == null ? null : linkHandle(handle, id: folderId);
  }

  @override
  Future<LinkedFolder?> linkDropped(Object handle) async {
    // 끌어다 놓은 항목은 JS 값으로만 들어오므로 JS 객체인지 런타임에 확인합니다.
    // ignore: invalid_runtime_check_with_js_interop_types
    if (handle is! JSObject || (handle['kind'] as JSString?)?.toDart != 'directory') return null;
    return linkHandle(handle as web.FileSystemDirectoryHandle);
  }

  Future<web.FileSystemDirectoryHandle?> _pick() async {
    if (!supported) return null;
    try {
      final options = JSObject()..['mode'] = 'read'.toJS;
      return await _showDirectoryPicker(options).toDart;
    } catch (e) {
      // 사용자가 취소(AbortError)하면 null
      debugPrint('[FolderAccess] picker closed: $e');
      return null;
    }
  }

  /// 핸들을 저장하고 안의 파일 목록을 돌려줍니다. (테스트에서는 브라우저 전용 저장소 핸들로 호출)
  @visibleForTesting
  Future<LinkedFolder> linkHandle(web.FileSystemDirectoryHandle handle, {String? id}) async {
    final folderId = id ?? _newId();
    await _put(folderId, handle);
    _cache[folderId] = handle;
    _names[folderId] = handle.name;
    final files = <String>[];
    await _walk(handle, '', files);
    files.sort();
    return LinkedFolder(id: folderId, name: handle.name, files: files);
  }

  /// 하위 폴더까지 돌며 라벨링할 수 있는 파일의 상대 경로를 모읍니다.
  Future<void> _walk(web.FileSystemDirectoryHandle dir, String prefix, List<String> out) async {
    final iterator = dir.callMethod<JSObject>('values'.toJS);
    while (out.length < _maxFiles) {
      final step = await iterator.callMethod<JSPromise<JSObject>>('next'.toJS).toDart;
      if ((step['done'] as JSBoolean?)?.toDart ?? true) break;
      final entry = step['value'] as web.FileSystemHandle;
      final name = entry.name;
      if (name.startsWith('.')) continue;
      final rel = prefix.isEmpty ? name : '$prefix/$name';
      if (entry.kind == 'directory') {
        await _walk(entry as web.FileSystemDirectoryHandle, rel, out);
      } else if (isLabelableFile(rel)) {
        out.add(rel);
      }
    }
  }

  // ── 권한·읽기 ──────────────────────────────────────────────────────────────

  @override
  Future<FolderPermission> permission(String folderId) async {
    final h = await _handle(folderId);
    if (h == null) return FolderPermission.missing;
    try {
      return _permissionOf((await h.queryPermission(_PermissionDescriptor(mode: 'read')).toDart).toDart);
    } catch (_) {
      // queryPermission이 없는 구현(브라우저 전용 저장소 등)은 접근 가능으로 봅니다.
      return FolderPermission.granted;
    }
  }

  @override
  Future<bool> requestPermission(String folderId) async {
    final h = await _handle(folderId);
    if (h == null) return false;
    try {
      return _permissionOf((await h.requestPermission(_PermissionDescriptor(mode: 'read')).toDart).toDart) == FolderPermission.granted;
    } catch (e) {
      debugPrint('[FolderAccess] requestPermission failed: $e');
      return false;
    }
  }

  @override
  Future<String?> nameOf(String folderId) async {
    await _handle(folderId);
    return _names[folderId];
  }

  @override
  Future<Uint8List?> readFile(String folderId, String relativePath) async {
    try {
      var dir = await _handle(folderId);
      if (dir == null) return null;
      final parts = relativePath.split('/').where((p) => p.isNotEmpty).toList();
      if (parts.isEmpty || parts.any((p) => p == '..')) return null;
      for (final p in parts.take(parts.length - 1)) {
        dir = await dir!.getDirectoryHandle(p).toDart;
      }
      final fileHandle = await dir!.getFileHandle(parts.last).toDart;
      final file = await fileHandle.getFile().toDart;
      final buffer = await file.arrayBuffer().toDart;
      return buffer.toDart.asUint8List();
    } catch (e) {
      debugPrint('[FolderAccess] read failed $folderId/$relativePath: $e');
      return null;
    }
  }
}

FolderAccess createFolderAccess() => WebFolderAccess();

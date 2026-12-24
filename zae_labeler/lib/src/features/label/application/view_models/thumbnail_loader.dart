// lib/src/features/label/application/view_models/thumbnail_loader.dart
import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show SynchronousFuture, debugPrint, visibleForTesting;

import 'package:zae_labeler/src/core/models/data/data_info.dart';

/// 원본 바이트를 작은 PNG로 줄입니다. 실패하면 null.
typedef ThumbnailEncoder = Future<Uint8List?> Function(Uint8List source, int size);

/// 🖼️ 항목 목록용 썸네일을 만들고 보관합니다.
///
/// - 원본을 [size]px 폭으로 줄인 PNG만 보관하므로 항목이 수천 개여도 메모리가 작습니다(LRU [capacity]개).
/// - 동시에 [concurrency]개까지만 읽고, 가장 최근에 요청한 항목(=지금 화면에 보이는 항목)을 먼저 처리합니다.
/// - 화면에서 사라진 항목은 [cancel]로 대기열에서 뺍니다.
/// - 실패한 항목은 다시 시도하지 않습니다(목록을 스크롤할 때마다 같은 오류를 반복하지 않도록).
class ThumbnailLoader {
  final Future<Uint8List?> Function(DataInfo info) readBytes;
  final ThumbnailEncoder encode;
  final int size;
  final int capacity;
  final int concurrency;

  ThumbnailLoader({required this.readBytes, ThumbnailEncoder? encode, this.size = 128, this.capacity = 400, this.concurrency = 3})
    : encode = encode ?? encodeThumbnail;

  final LinkedHashMap<String, Uint8List> _cache = LinkedHashMap();
  final Set<String> _failed = {};
  final Map<String, Completer<Uint8List?>> _waiting = {};
  final LinkedHashMap<String, DataInfo> _queue = LinkedHashMap();
  int _running = 0;
  bool _disposed = false;

  /// 이미 만든 썸네일(없으면 null). 사용 순서를 갱신합니다.
  Uint8List? cached(String id) {
    final hit = _cache.remove(id);
    if (hit != null) _cache[id] = hit;
    return hit;
  }

  bool hasFailed(String id) => _failed.contains(id);

  /// 썸네일을 요청합니다. 만들 수 없으면 null로 끝납니다.
  Future<Uint8List?> request(DataInfo info) {
    final hit = cached(info.id);
    if (hit != null) return SynchronousFuture(hit);
    if (_disposed || _failed.contains(info.id)) return SynchronousFuture(null);

    final waiting = _waiting[info.id];
    // 대기 중이면 맨 뒤로 옮겨 우선순위를 올립니다.
    if (_queue.remove(info.id) != null) _queue[info.id] = info;
    if (waiting != null) return waiting.future;

    final c = Completer<Uint8List?>();
    _waiting[info.id] = c;
    _queue[info.id] = info;
    _pump();
    return c.future;
  }

  /// 아직 시작하지 않은 요청을 취소합니다(이미 읽는 중이면 그대로 끝까지 진행해 캐시에 넣음).
  void cancel(String id) {
    if (_queue.remove(id) == null) return;
    _waiting.remove(id)?.complete(null);
  }

  void _pump() {
    while (!_disposed && _running < concurrency && _queue.isNotEmpty) {
      final id = _queue.keys.last;
      final info = _queue.remove(id)!;
      _running++;
      unawaited(
        _run(info).whenComplete(() {
          _running--;
          _pump();
        }),
      );
    }
  }

  Future<void> _run(DataInfo info) async {
    Uint8List? thumb;
    try {
      final src = await readBytes(info);
      if (src != null && src.isNotEmpty && !_disposed) thumb = await encode(src, size);
    } catch (e) {
      debugPrint('[ThumbnailLoader] ${info.fileName}: $e');
    }
    if (_disposed) return;
    if (thumb == null) {
      _failed.add(info.id);
    } else {
      _cache[info.id] = thumb;
      while (_cache.length > capacity) {
        _cache.remove(_cache.keys.first);
      }
    }
    _waiting.remove(info.id)?.complete(thumb);
  }

  @visibleForTesting
  int get pendingCount => _queue.length;

  void dispose() {
    _disposed = true;
    _queue.clear();
    for (final c in _waiting.values) {
      if (!c.isCompleted) c.complete(null);
    }
    _waiting.clear();
    _cache.clear();
  }
}

/// 원본 이미지를 긴 변 기준 [size]px 이하로 줄여 PNG로 만듭니다(웹·네이티브 공통 API만 사용).
Future<Uint8List?> encodeThumbnail(Uint8List source, int size) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(source);
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (w, h) {
      final scale = (w > h ? size / w : size / h).clamp(0.0, 1.0);
      return ui.TargetImageSize(width: (w * scale).round().clamp(1, size), height: (h * scale).round().clamp(1, size));
    },
  );
  try {
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    frame.image.dispose();
    return data?.buffer.asUint8List();
  } finally {
    codec.dispose();
  }
}

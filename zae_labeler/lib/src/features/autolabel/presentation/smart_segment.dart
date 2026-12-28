// lib/src/features/autolabel/presentation/smart_segment.dart
//
// 라벨링 화면의 "AI 선택" 도구를 이 기기의 SAM 모델과 잇습니다.
// 화면에 그린 이미지를 긴 변 1024px 이하 RGBA로 만들어 모델에 넘기고, 받은 마스크를 칸 집합으로 돌려줍니다.
// 모델을 아직 받지 않았으면 처음 누를 때 받습니다(진행은 모델 탭과 같은 상태).
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../label/label.dart' show PointSegmenter, cellsOfMask;
import '../application/local_models_provider.dart';
import '../domain/open_models.dart';

/// 이 기기에서 AI 선택을 쓸 수 있으면 [image]용 함수를, 아니면 null.
/// [imageKey]는 항목마다 달라야 합니다(같은 이미지는 분석을 다시 하지 않음).
PointSegmenter? smartSegmenterFor(WidgetRef ref, ImageProvider? image, String imageKey) {
  if (image == null || !ref.read(localModelEngineProvider).supported) return null;
  return (points, n) async {
    final models = ref.read(localModelsProvider.notifier);
    await ref.read(localGpuProvider.notifier).ready;
    final model = pickSegmentModel((m) => ref.read(localModelsProvider)[m.id]?.status == LocalModelStatus.ready);
    if (ref.read(localModelsProvider)[model.id]?.status != LocalModelStatus.ready) {
      if (!await models.download(model)) throw StateError(ref.read(localModelsProvider)[model.id]?.error ?? 'download failed');
    }
    final key = '$imageKey#${_fingerprint(image)}';
    final px = await _pixels(image, key);
    if (px == null) throw StateError('Could not read the image.');
    final mask = await ref
        .read(localModelEngineProvider)
        .segmentPoints(
          model,
          rgba: px.rgba,
          width: px.width,
          height: px.height,
          imageKey: key,
          points: [for (final p in points) (p.x, p.y, p.include)],
          gridSize: n,
        );
    return cellsOfMask(mask, n);
  };
}

/// AI 선택에 쓸 모델의 받기 상태(도구 안내에 표시).
LocalModelState smartSegmentModelState(WidgetRef ref) {
  final all = ref.watch(localModelsProvider);
  final m = pickSegmentModel((m) => all[m.id]?.status == LocalModelStatus.ready);
  return all[m.id] ?? const LocalModelState(LocalModelStatus.none);
}

String smartSegmentModelName(WidgetRef ref) {
  final all = ref.watch(localModelsProvider);
  return pickSegmentModel((m) => all[m.id]?.status == LocalModelStatus.ready).name;
}

/// WebGPU(그래픽카드)로 돌리는지
bool smartSegmentOnGpu(WidgetRef ref) => ref.watch(localGpuProvider).active;

typedef _Px = ({Uint8List rgba, int width, int height});

// 화면은 그릴 때마다 이미지 객체를 새로 만들므로, 내용으로 같은 이미지인지 봅니다(바이트 일부를 훑는 가벼운 지문).
String _fingerprint(ImageProvider image) {
  if (image is NetworkImage) return image.url;
  if (image is MemoryImage) {
    final b = image.bytes;
    var h = b.length;
    final step = b.length > 4096 ? b.length ~/ 4096 : 1;
    for (var i = 0; i < b.length; i += step) {
      h = (h * 31 + b[i]) & 0x3fffffff;
    }
    return '${b.length}-$h';
  }
  return '${identityHashCode(image)}';
}

// 마지막 이미지 하나만 기억합니다.
String? _lastKey;
Future<_Px?>? _last;

/// 테스트마다 기억한 이미지를 비웁니다(테스트끼리 렌더링 환경이 달라서).
@visibleForTesting
void resetSmartSegmentCache() {
  _lastKey = null;
  _last = null;
}

Future<_Px?> _pixels(ImageProvider image, String key) {
  if (_lastKey == key && _last != null) return _last!;
  _lastKey = key;
  final f = _last = _render(image, 1024);
  // 읽지 못했으면 다음에 다시 시도합니다.
  f.then((px) {
    if (px == null && identical(_last, f)) resetSmartSegmentCache();
  });
  return f;
}

Future<_Px?> _render(ImageProvider provider, int maxSide) async {
  final stream = provider.resolve(ImageConfiguration.empty);
  final completer = Completer<ui.Image?>();
  final listener = ImageStreamListener(
    (info, _) {
      if (!completer.isCompleted) completer.complete(info.image.clone());
    },
    onError: (_, _) {
      if (!completer.isCompleted) completer.complete(null);
    },
  );
  stream.addListener(listener);
  try {
    final src = await completer.future.timeout(const Duration(seconds: 20), onTimeout: () => null);
    if (src == null) return null;
    final scale = (maxSide / (src.width > src.height ? src.width : src.height)).clamp(0.0, 1.0);
    final w = (src.width * scale).round().clamp(1, maxSide), h = (src.height * scale).round().clamp(1, maxSide);
    final rec = ui.PictureRecorder();
    Canvas(rec).drawImageRect(
      src,
      Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()),
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..filterQuality = FilterQuality.medium,
    );
    src.dispose();
    final img = await rec.endRecording().toImage(w, h);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    img.dispose();
    if (bytes == null) return null;
    return (rgba: bytes.buffer.asUint8List(), width: w, height: h);
  } catch (_) {
    return null;
  } finally {
    stream.removeListener(listener);
  }
}

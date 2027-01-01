// lib/src/features/autolabel/data/local_model_engine_web.dart
//
// web/local_models.js를 처음 쓸 때 불러와서 부릅니다(앱 시작에는 아무것도 받지 않음).
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../domain/open_models.dart';
import 'local_model_engine.dart';

LocalModelEngine createEngine() => _WebEngine();

extension type _Module._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> load(JSString task, JSString repo, JSFunction? onProgress);
  external JSPromise<JSAny?> remove(JSString repo);
  external JSPromise<JSString> classify(JSString task, JSString repo, JSUint8Array image, JSArray<JSString> labels);
  external JSPromise<JSString> embed(JSString task, JSString repo, JSUint8Array image, JSArray<JSString> labels);
  external JSPromise<JSUint8Array> segment(JSString repo, JSUint8Array rgba, JSNumber width, JSNumber height, JSString key, JSString points, JSNumber n);
  external JSPromise<JSBoolean> gpuAvailable();
  external JSPromise<JSAny?> setGpu(JSBoolean on);
  external JSPromise<JSString> deviceInfo();
  external JSPromise<JSString> selfTest(JSString task, JSString repo);
  external JSPromise<JSString> detect(JSString task, JSString repo, JSUint8Array image, JSArray<JSString>? labels, JSNumber threshold);
}

class _WebEngine implements LocalModelEngine {
  Future<_Module>? _module;

  /// 처음 부를 때 한 번만 불러옵니다. 실패하면 다음에 다시 시도합니다.
  Future<_Module> _mod() async {
    final f = _module ??= () async {
      final url = Uri.parse(web.document.baseURI).resolve('local_models.js').toString();
      return await importModule(url.toJS).toDart as _Module;
    }();
    try {
      return await f;
    } catch (_) {
      _module = null;
      rethrow;
    }
  }

  @override
  bool get supported => true;

  @override
  Future<void> load(OpenModel model, {void Function(int loaded, int total)? onProgress}) async {
    final m = await _mod();
    final cb = onProgress == null ? null : ((JSNumber loaded, JSNumber total) => onProgress(loaded.toDartInt, total.toDartInt)).toJS;
    await m.load(model.task.pipeline.toJS, model.repo.toJS, cb).toDart;
  }

  @override
  Future<void> remove(OpenModel model) async {
    final m = await _mod();
    await m.remove(model.repo.toJS).toDart;
  }

  @override
  Future<List<LocalScore>> classify(OpenModel model, Uint8List image, List<String> labels) async {
    final m = await _mod();
    final raw = await m.classify(model.task.pipeline.toJS, model.repo.toJS, image.toJS, [for (final l in labels) l.toJS].toJS).toDart;
    return [for (final o in jsonDecode(raw.toDart) as List) LocalScore(o['label'] as String, (o['score'] as num).toDouble())];
  }

  @override
  Future<LocalEmbedding> embed(OpenModel model, Uint8List image, List<String> labels) async {
    final m = await _mod();
    final raw = await m.embed(model.task.pipeline.toJS, model.repo.toJS, image.toJS, [for (final l in labels) l.toJS].toJS).toDart;
    final o = jsonDecode(raw.toDart) as Map<String, dynamic>;
    List<double> vec(Object? v) => [for (final x in v as List) (x as num).toDouble()];
    return LocalEmbedding(vec(o['image']), [for (final t in o['text'] as List) vec(t)]);
  }

  @override
  Future<List<LocalBox>> detect(OpenModel model, Uint8List image, {List<String>? labels, double? threshold}) async {
    final m = await _mod();
    final raw = await m
        .detect(
          model.task.pipeline.toJS,
          model.repo.toJS,
          image.toJS,
          labels == null ? null : [for (final l in labels) l.toJS].toJS,
          (threshold ?? model.threshold).toJS,
        )
        .toDart;
    return [
      for (final o in jsonDecode(raw.toDart) as List)
        LocalBox(
          o['label'] as String,
          (o['score'] as num).toDouble(),
          (o['box']['xmin'] as num).toDouble(),
          (o['box']['ymin'] as num).toDouble(),
          (o['box']['xmax'] as num).toDouble(),
          (o['box']['ymax'] as num).toDouble(),
        ),
    ];
  }

  @override
  Future<Uint8List> segmentPoints(
    OpenModel model, {
    required Uint8List rgba,
    required int width,
    required int height,
    required String imageKey,
    required List<(double, double, bool)> points,
    required int gridSize,
  }) async {
    final m = await _mod();
    final pts = jsonEncode([
      for (final (x, y, include) in points) [x, y, include ? 1 : 0],
    ]);
    final out = await m.segment(model.repo.toJS, rgba.toJS, width.toJS, height.toJS, imageKey.toJS, pts.toJS, gridSize.toJS).toDart;
    return out.toDart;
  }

  @override
  Future<bool> gpuAvailable() async {
    try {
      return (await (await _mod()).gpuAvailable().toDart).toDart;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> setGpu(bool on) async {
    await (await _mod()).setGpu(on.toJS).toDart;
  }

  @override
  Future<LocalDeviceInfo> deviceInfo() async {
    try {
      final o = jsonDecode((await (await _mod()).deviceInfo().toDart).toDart) as Map<String, dynamic>;
      return LocalDeviceInfo(
        gpu: o['gpu'] == true,
        gpuName: o['gpuName'] as String?,
        memoryGb: (o['memoryGb'] as num?)?.toDouble(),
        freeMb: (o['freeMb'] as num?)?.toInt(),
      );
    } catch (_) {
      return const LocalDeviceInfo();
    }
  }

  @override
  Future<LocalSelfTest> selfTest(OpenModel model) async {
    try {
      final o = jsonDecode((await (await _mod()).selfTest(model.task.pipeline.toJS, model.repo.toJS).toDart).toDart) as Map<String, dynamic>;
      return LocalSelfTest(ok: true, ms: (o['ms'] as num).round(), device: o['device'] as String);
    } catch (e) {
      return LocalSelfTest(ok: false, error: '$e');
    }
  }
}

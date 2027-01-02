// lib/src/features/autolabel/data/local_model_engine_stub.dart
//
// 웹이 아닌 플랫폼: 아직 오픈 모델을 돌리지 않습니다.
import 'dart:typed_data';

import '../domain/open_models.dart';
import 'local_model_engine.dart';

LocalModelEngine createEngine() => _Unsupported();

class _Unsupported implements LocalModelEngine {
  @override
  bool get supported => false;

  Never _no() => throw UnsupportedError('Open models run in the web app for now.');

  @override
  Future<void> load(OpenModel model, {void Function(int loaded, int total)? onProgress}) async => _no();

  @override
  Future<void> remove(OpenModel model) async {}

  @override
  Future<List<LocalScore>> classify(OpenModel model, Uint8List image, List<String> labels) async => _no();

  @override
  Future<LocalEmbedding> embed(OpenModel model, Uint8List image, List<String> labels) async => _no();

  @override
  Future<List<LocalBox>> detect(OpenModel model, Uint8List image, {List<String>? labels, double? threshold}) async => _no();

  @override
  Future<Uint8List> segmentPoints(
    OpenModel model, {
    required Uint8List rgba,
    required int width,
    required int height,
    required String imageKey,
    required List<(double, double, bool)> points,
    required int gridSize,
  }) async => _no();

  @override
  Future<bool> gpuAvailable() async => false;

  @override
  Future<void> setGpu(bool on) async {}

  @override
  Future<LocalDeviceInfo> deviceInfo() async => const LocalDeviceInfo();

  @override
  Future<LocalSelfTest> selfTest(OpenModel model) async => _no();
}

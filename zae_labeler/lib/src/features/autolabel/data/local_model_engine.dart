// lib/src/features/autolabel/data/local_model_engine.dart
//
// 오픈 모델을 이 기기에서 돌리는 엔진. 웹은 web/local_models.js(Transformers.js)를 부르고,
// 그 밖의 플랫폼은 아직 지원하지 않습니다.
import 'dart:typed_data';

import '../domain/open_models.dart';
import 'local_model_engine_stub.dart' if (dart.library.js_interop) 'local_model_engine_web.dart' as impl;

abstract class LocalModelEngine {
  /// 이 플랫폼에서 돌릴 수 있는지
  bool get supported;

  /// 받아서(이미 받았으면 보관본으로) 불러옵니다. [onProgress]는 (받은 바이트, 전체 바이트).
  Future<void> load(OpenModel model, {void Function(int loaded, int total)? onProgress});

  /// 메모리에서 내리고 받아 둔 파일을 지웁니다.
  Future<void> remove(OpenModel model);

  Future<List<LocalScore>> classify(OpenModel model, Uint8List image, List<String> labels);

  /// 분류 모델로 이미지와 [labels](클래스 이름)의 특징 벡터를 구합니다(예시 기준점에 씀).
  Future<LocalEmbedding> embed(OpenModel model, Uint8List image, List<String> labels);

  /// [labels]가 있으면 그 이름으로 찾고(zero-shot), 없으면 모델이 아는 물체를 찾습니다.
  /// [threshold]를 주면 모델 기본값 대신 그 점수 이상을 모두 돌려줍니다(기준 점수 맞추기에 씀).
  Future<List<LocalBox>> detect(OpenModel model, Uint8List image, {List<String>? labels, double? threshold});

  /// 이미지([rgba], [width]×[height])에서 [points]((x, y, 포함 여부), 0~1)가 가리키는 물체 영역을
  /// [gridSize]×[gridSize] 마스크(0/1)로. 같은 [imageKey]면 이미지 분석(무거운 부분)을 다시 하지 않습니다.
  Future<Uint8List> segmentPoints(
    OpenModel model, {
    required Uint8List rgba,
    required int width,
    required int height,
    required String imageKey,
    required List<(double, double, bool)> points,
    required int gridSize,
  });

  /// 이 브라우저에서 WebGPU(그래픽카드)로 돌릴 수 있는지
  Future<bool> gpuAvailable();

  /// WebGPU를 쓸지(쓸 수 있을 때). 바꾸면 불러 둔 모델을 내립니다.
  Future<void> setGpu(bool on);

  /// 이 기기 정보(그래픽카드·메모리·저장 공간). 휴대폰 여부는 앱이 채웁니다.
  Future<LocalDeviceInfo> deviceInfo();

  /// 받아 둔 모델을 작은 시험 이미지로 한 번 돌려 봅니다(걸린 시간·쓴 장치).
  Future<LocalSelfTest> selfTest(OpenModel model);
}

LocalModelEngine createLocalModelEngine() => impl.createEngine();

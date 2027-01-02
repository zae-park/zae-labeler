// lib/src/features/autolabel/application/local_models_provider.dart
//
// 오픈 모델 받기·지우기 상태와, 자동 라벨링 실행기(AutoLabelRunner)에 넘길 "묻기" 함수.
// 받은 모델은 브라우저 저장소에 있고, 여기서는 받았다는 표시와 크기만 이 기기 설정에 남깁니다.
import 'dart:math';

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/project/project_model.dart';
import '../data/claude_labeler.dart' show AutoLabelFile;
import '../data/local_model_engine.dart';
import '../domain/label_examples.dart';
import '../domain/open_models.dart';
import 'auto_label_runner.dart';

enum LocalModelStatus { none, downloading, ready, error }

class LocalModelState {
  final LocalModelStatus status;
  final int loaded;
  final int total;
  final String? error;
  const LocalModelState(this.status, {this.loaded = 0, this.total = 0, this.error});

  /// 받는 중 진행률(0~1). 전체 크기를 아직 모르면 null.
  double? get progress => total > 0 ? (loaded / total).clamp(0.0, 1.0) : null;
}

final localModelEngineProvider = Provider<LocalModelEngine>((ref) => createLocalModelEngine());

/// 휴대폰·태블릿(웹에서는 브라우저가 알려 주는 기기 종류)
final localIsMobileProvider = Provider<bool>((ref) => defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android);

/// 이 기기 정보(그래픽카드·메모리·저장 공간·휴대폰 여부). 모델 탭에서 "쓸 수 있는지" 판단에 씁니다.
final localDeviceProvider = FutureProvider<LocalDeviceInfo>((ref) async {
  final engine = ref.read(localModelEngineProvider);
  final mobile = ref.watch(localIsMobileProvider);
  if (!engine.supported) return LocalDeviceInfo(mobile: mobile);
  return (await engine.deviceInfo()).withMobile(mobile);
});

/// WebGPU(그래픽카드) 실행: 이 브라우저가 지원하는지([available])와 사용자가 켰는지([on]).
class LocalGpuState {
  final bool available;
  final bool on;
  const LocalGpuState({this.available = false, this.on = true});

  /// 실제로 WebGPU로 돌리는지
  bool get active => available && on;
}

class LocalGpuNotifier extends Notifier<LocalGpuState> {
  static const prefKey = 'localmodel_gpu';

  /// 지원 여부를 확인하고 엔진에 설정을 알린 뒤 끝나는 Future. 모델을 쓰기 전에 기다립니다.
  late Future<void> ready;

  /// 사용자가 고른 적이 없으면: 컴퓨터는 켜고, 휴대폰은 끕니다(받는 파일이 커지고 메모리가 모자랄 수 있어서).
  @override
  LocalGpuState build() {
    final on = ref.read(sharedPreferencesProvider).getBool(prefKey) ?? !ref.read(localIsMobileProvider);
    final engine = ref.read(localModelEngineProvider);
    ready = engine.supported
        ? () async {
            final available = await engine.gpuAvailable();
            await engine.setGpu(on);
            if (ref.mounted) state = LocalGpuState(available: available, on: on);
          }()
        : Future.value();
    return LocalGpuState(on: on);
  }

  Future<void> setOn(bool on) async {
    await ready;
    await ref.read(sharedPreferencesProvider).setBool(prefKey, on);
    await ref.read(localModelEngineProvider).setGpu(on);
    if (ref.mounted) state = LocalGpuState(available: state.available, on: on);
  }
}

final localGpuProvider = NotifierProvider<LocalGpuNotifier, LocalGpuState>(LocalGpuNotifier.new);

class LocalModelsNotifier extends Notifier<Map<String, LocalModelState>> {
  /// 받았다는 표시. CPU용(8비트)과 GPU용(원본) 파일이 달라 따로 둡니다.
  static String prefKey(String id, {bool gpu = false}) => gpu ? 'localmodel_ready_${id}_gpu' : 'localmodel_ready_$id';

  bool get _gpu => ref.read(localGpuProvider).active;

  @override
  Map<String, LocalModelState> build() {
    final prefs = ref.read(sharedPreferencesProvider);
    final gpu = ref.watch(localGpuProvider.select((s) => s.active));
    return {
      for (final m in openModels)
        m.id: switch (prefs.getInt(prefKey(m.id, gpu: gpu))) {
          final size? => LocalModelState(LocalModelStatus.ready, loaded: size, total: size),
          null => const LocalModelState(LocalModelStatus.none),
        },
    };
  }

  void _set(String id, LocalModelState s) => state = {...state, id: s};

  /// 받아서 불러옵니다. 이미 받았으면 보관본으로 바로 불러옵니다.
  Future<bool> download(OpenModel m) async {
    final engine = ref.read(localModelEngineProvider);
    await ref.read(localGpuProvider.notifier).ready;
    final gpu = _gpu;
    final before = state[m.id];
    if (before?.status == LocalModelStatus.downloading) return false;
    _set(m.id, LocalModelState(LocalModelStatus.downloading, loaded: before?.loaded ?? 0, total: before?.total ?? 0));
    var lastPct = -1;
    try {
      await engine.load(
        m,
        onProgress: (loaded, total) {
          final pct = total > 0 ? loaded * 100 ~/ total : 0;
          if (pct == lastPct) return;
          lastPct = pct;
          _set(m.id, LocalModelState(LocalModelStatus.downloading, loaded: loaded, total: total));
        },
      );
      final size = state[m.id]?.total ?? 0;
      final keep = size > 0 ? size : (before?.total ?? 0);
      await ref.read(sharedPreferencesProvider).setInt(prefKey(m.id, gpu: gpu), keep);
      _set(m.id, LocalModelState(LocalModelStatus.ready, loaded: keep, total: keep));
      return true;
    } catch (e) {
      _set(m.id, LocalModelState(LocalModelStatus.error, error: '$e'));
      return false;
    }
  }

  Future<void> remove(OpenModel m) async {
    try {
      await ref.read(localModelEngineProvider).remove(m);
    } finally {
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.remove(prefKey(m.id));
      await prefs.remove(prefKey(m.id, gpu: true));
      _set(m.id, const LocalModelState(LocalModelStatus.none));
    }
  }
}

final localModelsProvider = NotifierProvider<LocalModelsNotifier, Map<String, LocalModelState>>(LocalModelsNotifier.new);

/// 시험 실행 상태: 돌리는 중이거나 마지막 결과.
class LocalTestState {
  final bool running;
  final LocalSelfTest? result;
  const LocalTestState({this.running = false, this.result});
}

class LocalSelfTestNotifier extends Notifier<Map<String, LocalTestState>> {
  @override
  Map<String, LocalTestState> build() {
    // 실행 장치를 바꾸면 이전 결과는 맞지 않으니 비웁니다.
    ref.watch(localGpuProvider.select((s) => s.active));
    return const {};
  }

  /// 받아 둔 모델을 작은 시험 이미지로 한 번 돌립니다.
  Future<LocalSelfTest> run(OpenModel m) async {
    state = {...state, m.id: const LocalTestState(running: true)};
    await ref.read(localGpuProvider.notifier).ready;
    final r = await ref.read(localModelEngineProvider).selfTest(m);
    if (ref.mounted) state = {...state, m.id: LocalTestState(result: r)};
    return r;
  }
}

final localSelfTestProvider = NotifierProvider<LocalSelfTestNotifier, Map<String, LocalTestState>>(LocalSelfTestNotifier.new);

/// 오픈 모델로 항목 하나를 라벨링하는 함수(결과는 label_codec 형식).
/// [prototypes]: 사람이 붙인 예시로 만든 클래스 기준점([buildClassPrototypes]). 있으면 분류 점수에 섞습니다.
/// [thresholds]: 사람이 그린 상자로 맞춘 클래스별 기준 점수([calibrateBoxThresholds]). 있으면 모델 기본값 대신 씁니다.
AskLabel localModelAsk(
  LocalModelEngine engine,
  OpenModel model,
  Project project, {
  Map<String, List<double>> prototypes = const {},
  Map<String, double> thresholds = const {},
}) => (files) async {
  final img = files.where((f) => f.isImage).firstOrNull ?? (throw const LocalModelNoResult('Not an image.'));
  if (model.task == OpenModelTask.zeroShotClassify) {
    if (prototypes.isNotEmpty) {
      final e = await engine.embed(model, img.bytes!, project.classes);
      return classificationToLabel(project, blendedScores(project.classes, e, prototypes));
    }
    return classificationToLabel(project, await engine.classify(model, img.bytes!, project.classes));
  }
  final labels = model.task == OpenModelTask.zeroShotDetect ? project.classes : null;
  if (thresholds.isEmpty) return boxesToLabel(project, await engine.detect(model, img.bytes!, labels: labels));
  final minScore = {for (final c in project.classes) c: thresholds[c] ?? model.threshold};
  final boxes = await engine.detect(model, img.bytes!, labels: labels, threshold: minScore.values.reduce(min));
  return boxesToLabel(project, boxes, minScore: minScore);
};

/// 사람이 붙인 예시 이미지들로 클래스 기준점을 만듭니다. 읽지 못한 예시는 건너뜁니다.
Future<Map<String, List<double>>> buildClassPrototypes(
  LocalModelEngine engine,
  OpenModel model,
  Project project,
  List<LabelExample> examples,
  Future<List<AutoLabelFile>> Function(String itemId) load,
) async {
  final vectors = <(Set<String>, List<double>)>[];
  for (final ex in examples) {
    try {
      final img = (await load(ex.itemId)).where((f) => f.isImage).firstOrNull;
      if (img == null) continue;
      final e = await engine.embed(model, img.bytes!, project.classes);
      vectors.add((answerClasses(ex.answer), e.image));
    } catch (_) {
      // 파일을 읽지 못한 예시는 빼고 갑니다.
    }
  }
  return classPrototypes(vectors);
}

/// 기준 점수 맞추기에서 후보로 받을 가장 낮은 점수(모델 기본값의 1/4).
double calibrationFloor(OpenModel model) => max(0.01, model.threshold / 4);

/// 사람이 상자를 그린 예시 이미지에 모델을 낮은 기준으로 돌려서, 클래스별 기준 점수를 맞춥니다.
Future<Map<String, double>> calibrateBoxThresholds(
  LocalModelEngine engine,
  OpenModel model,
  Project project,
  List<LabelExample> examples,
  Future<List<AutoLabelFile>> Function(String itemId) load,
) async {
  final labels = model.task == OpenModelTask.zeroShotDetect ? project.classes : null;
  final samples = <(List<LocalBox>, Map<String, dynamic>)>[];
  for (final ex in examples) {
    try {
      final img = (await load(ex.itemId)).where((f) => f.isImage).firstOrNull;
      if (img == null) continue;
      samples.add((await engine.detect(model, img.bytes!, labels: labels, threshold: calibrationFloor(model)), ex.answer));
    } catch (_) {
      // 파일을 읽지 못한 예시는 빼고 갑니다.
    }
  }
  return calibrateThresholds(project, samples, model.threshold);
}

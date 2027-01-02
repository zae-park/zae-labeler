import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/core/models/label/label_types.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/autolabel/application/ai_usage_provider.dart';
import 'package:zae_labeler/src/features/autolabel/application/local_models_provider.dart';
import 'package:zae_labeler/src/features/autolabel/data/claude_labeler.dart';
import 'package:zae_labeler/src/features/autolabel/data/local_model_engine.dart';
import 'package:zae_labeler/src/features/autolabel/domain/open_models.dart';

/// 브라우저 없이 쓰는 가짜 엔진: 받기 진행을 흉내 내고, 정해 둔 결과를 돌려줍니다.
class FakeLocalModelEngine implements LocalModelEngine {
  List<LocalScore> scores;
  List<LocalBox> boxes;
  Object? loadError;
  final loaded = <String>[];
  final removed = <String>[];
  List<String>? lastLabels;

  /// segmentPoint가 돌려줄 n×n 마스크를 만드는 함수와 부른 기록
  Uint8List Function(int n, List<(double, double, bool)> points)? mask;
  final segmentCalls = <(String key, List<(double, double, bool)> points, int n)>[];

  /// WebGPU 지원 여부(테스트용)와 엔진에 알린 설정
  bool gpu = false;
  bool? gpuSet;

  /// 이 기기 정보와 시험 실행 결과(테스트용)
  LocalDeviceInfo device = const LocalDeviceInfo(freeMb: 50000);
  LocalSelfTest Function(OpenModel m)? test;
  final tested = <String>[];

  /// embed가 돌려줄 특징 벡터(이미지 바이트마다)
  LocalEmbedding Function(Uint8List image, List<String> labels)? embedding;

  FakeLocalModelEngine({this.scores = const [], this.boxes = const [], this.loadError});

  @override
  Future<LocalEmbedding> embed(OpenModel model, Uint8List image, List<String> labels) async {
    lastLabels = labels;
    return embedding!(image, labels);
  }

  /// false면 이 환경에서 오픈 모델을 쓸 수 없는 것처럼 동작(웹이 아닌 앱 등)
  bool isSupported = true;

  @override
  bool get supported => isSupported;

  @override
  Future<void> load(OpenModel model, {void Function(int loaded, int total)? onProgress}) async {
    if (loadError case final e?) throw e;
    onProgress?.call(0, 2 * 1024 * 1024);
    onProgress?.call(1024 * 1024, 2 * 1024 * 1024);
    onProgress?.call(2 * 1024 * 1024, 2 * 1024 * 1024);
    loaded.add(model.id);
  }

  @override
  Future<void> remove(OpenModel model) async => removed.add(model.id);

  @override
  Future<List<LocalScore>> classify(OpenModel model, Uint8List image, List<String> labels) async {
    lastLabels = labels;
    return scores;
  }

  @override
  Future<List<LocalBox>> detect(OpenModel model, Uint8List image, {List<String>? labels, double? threshold}) async {
    lastLabels = labels;
    lastThreshold = threshold;
    final all = boxesFor?.call(image) ?? boxes;
    // 기준을 따로 주지 않으면 엔진이 모델 기본값으로 거른 결과라고 보고 그대로 돌려줍니다.
    return threshold == null
        ? all
        : [
            for (final b in all)
              if (b.score >= threshold) b,
          ];
  }

  /// detect에 준 기준 점수(없으면 null)와, 이미지마다 다른 상자를 돌려줄 함수
  double? lastThreshold;
  List<LocalBox> Function(Uint8List image)? boxesFor;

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
    segmentCalls.add((imageKey, points, gridSize));
    return mask?.call(gridSize, points) ?? Uint8List(gridSize * gridSize);
  }

  @override
  Future<bool> gpuAvailable() async => gpu;

  @override
  Future<void> setGpu(bool on) async => gpuSet = on;

  @override
  Future<LocalDeviceInfo> deviceInfo() async => LocalDeviceInfo(gpu: gpu, gpuName: device.gpuName, memoryGb: device.memoryGb, freeMb: device.freeMb);

  @override
  Future<LocalSelfTest> selfTest(OpenModel model) async {
    tested.add(model.id);
    return test?.call(model) ?? LocalSelfTest(ok: true, ms: 1200, device: gpuSet == true && gpu ? 'webgpu' : 'wasm');
  }
}

Project _proj(LabelingMode mode, List<String> classes) => Project(id: 'p', name: 'P', mode: mode, classes: classes);

final _img = AutoLabelFile.image(name: 'a.png', bytes: Uint8List(4), mimeType: 'image/png', width: 10, height: 10);

void main() {
  test('모델 묶음: 내 프로젝트에 쓸 수 있는 묶음 먼저, 묶음마다 추천 하나', () {
    expect(orderedOpenModelGroups(const []).map((g) => g.$1), OpenModelGroup.values, reason: '프로젝트가 없으면 원래 순서');
    final g = orderedOpenModelGroups(const [LabelingMode.multiClassSegmentation, LabelingMode.boundingBox, LabelingMode.boundingBox]);
    expect(g, [(OpenModelGroup.box, 2), (OpenModelGroup.region, 1), (OpenModelGroup.classify, 0)]);
    for (final group in OpenModelGroup.values) {
      expect(openModels.where((m) => m.task.group == group && m.recommended).length, 1, reason: group.name);
    }
  });

  test('최근 적용 기록은 출처별로 덮어쓰고 기기에 남음', () async {
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    ProviderContainer make() => ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(sp)]);
    final c = make();
    addTearDown(c.dispose);
    final n = c.read(aiUsageProvider.notifier);
    await n.record('clip-b32', projectName: 'A', saved: 3, at: DateTime(2026, 1, 1));
    await n.record('clip-b32', projectName: 'B', saved: 5, at: DateTime(2026, 1, 2));
    await n.record(AiUsageNotifier.claude, projectName: 'C', saved: 1, at: DateTime(2026, 1, 3));
    final c2 = make();
    addTearDown(c2.dispose);
    final u = c2.read(aiUsageProvider);
    expect((u['clip-b32']!.projectName, u['clip-b32']!.saved, u['clip-b32']!.at), ('B', 5, DateTime(2026, 1, 2)));
    expect(u[AiUsageNotifier.claude]!.projectName, 'C');
  });

  test('목록: Apache·MIT 모델만, 모드별 지원', () {
    for (final m in openModels) {
      expect(['Apache-2.0', 'MIT'], contains(m.license), reason: m.id);
    }
    final clip = openModelById('clip-b32')!;
    expect(clip.supports(LabelingMode.singleClassification), isTrue);
    expect(clip.supports(LabelingMode.multiClassification), isTrue);
    expect(clip.supports(LabelingMode.boundingBox), isFalse);
    expect(openModelById('owlvit-b32')!.supports(LabelingMode.boundingBox), isTrue);
    expect(openModelById('detr-r50')!.supports(LabelingMode.polygon), isFalse);
  });

  test('이 기기에서 쓸 수 있는지: 저장 공간·메모리·휴대폰·CPU', () {
    final sam = openModelById('sam-b')!; // 약 100MB(GPU면 400MB)
    final slim = openModelById('slimsam')!; // 약 15MB
    expect(checkOpenModel(slim, const LocalDeviceInfo(gpu: true, memoryGb: 8, freeMb: 50000), gpu: true).fit, LocalFit.ok);

    var c = checkOpenModel(sam, const LocalDeviceInfo(freeMb: 100), gpu: false);
    expect(c.fit, LocalFit.hard);
    expect(c.reasons, contains(LocalCheckReason.noSpace));
    expect(checkOpenModel(sam, const LocalDeviceInfo(freeMb: 100), gpu: false, downloaded: true).reasons, isNot(contains(LocalCheckReason.noSpace)));
    expect(checkOpenModel(sam, const LocalDeviceInfo(freeMb: 200), gpu: false).reasons, contains(LocalCheckReason.lowSpace));

    // GPU면 400MB × 3 = 1.2GB 필요: 2GB 기기는 어려움, 4GB는 주의, 8GB는 괜찮음
    expect(checkOpenModel(sam, const LocalDeviceInfo(memoryGb: 2), gpu: true).fit, LocalFit.hard);
    expect(checkOpenModel(sam, const LocalDeviceInfo(memoryGb: 4), gpu: true).fit, LocalFit.caution);
    expect(checkOpenModel(sam, const LocalDeviceInfo(memoryGb: 8), gpu: true).fit, LocalFit.ok);

    // 메모리를 모르는 휴대폰(iPhone Safari)은 무거운 모델만 주의
    c = checkOpenModel(sam, const LocalDeviceInfo(mobile: true), gpu: true);
    expect(c.fit, LocalFit.caution);
    expect(c.reasons, [LocalCheckReason.heavyForPhone]);
    expect(checkOpenModel(slim, const LocalDeviceInfo(mobile: true), gpu: false).fit, LocalFit.ok);

    // CPU로 큰 모델은 느릴 수 있음
    expect(checkOpenModel(sam, const LocalDeviceInfo(memoryGb: 8), gpu: false).reasons, [LocalCheckReason.slowOnCpu]);
  });

  test('분류 결과 → 라벨: 단일은 1등, 다중은 1등과 기준 이상, 프로젝트 클래스만', () {
    final scores = [const LocalScore('cat', 0.55), const LocalScore('dog', 0.35), const LocalScore('bird', 0.1), const LocalScore('other', 0.9)];
    expect(classificationToLabel(_proj(LabelingMode.singleClassification, ['cat', 'dog', 'bird']), scores), {
      'class': 'cat',
      'score': 55,
    }, reason: '1등 점수를 확신으로 남김');
    expect(classificationToLabel(_proj(LabelingMode.multiClassification, ['cat', 'dog', 'bird']), scores), {
      'classes': ['cat', 'dog'],
      'score': 55,
    });
    expect(() => classificationToLabel(_proj(LabelingMode.singleClassification, ['x']), scores), throwsA(isA<LocalModelNoResult>()));
  });

  test('박스 결과 → 라벨: 이름은 대소문자 무시로 맞추고, 0~1로 자르고, 없는 클래스는 버림', () {
    final project = _proj(LabelingMode.boundingBox, ['Person', 'car']);
    final out = boxesToLabel(project, [
      const LocalBox('person', 0.9, 0.1, 0.2, 0.5, 0.6),
      const LocalBox('car', 0.8, 0.7, 0.7, 1.2, 1.1),
      const LocalBox('dog', 0.99, 0, 0, 1, 1),
    ]);
    final boxes = out['boxes'] as List;
    expect(boxes, hasLength(2));
    expect(boxes[0]['class'], 'Person');
    expect(boxes[0]['w'], closeTo(0.4, 1e-9));
    expect(boxes[1]['w'], closeTo(0.3, 1e-9), reason: '이미지 밖은 잘라 냄');
    expect(out['score'], 80, reason: '남긴 상자 중 가장 낮은 점수');
    expect(() => boxesToLabel(project, [const LocalBox('dog', 0.9, 0, 0, 1, 1)]), throwsA(isA<LocalModelNoResult>()));
  });

  test('묻기 함수: 분류는 클래스 이름을, 이름 찾기는 클래스 이름을, COCO는 이름 없이', () async {
    final engine = FakeLocalModelEngine(scores: [const LocalScore('b', 0.8), const LocalScore('a', 0.2)]);
    final cls = _proj(LabelingMode.singleClassification, ['a', 'b']);
    expect(await localModelAsk(engine, openModelById('clip-b32')!, cls)([_img]), {'class': 'b', 'score': 80});
    expect(engine.lastLabels, ['a', 'b']);

    engine.boxes = [const LocalBox('a', 0.5, 0, 0, 0.5, 0.5)];
    final box = _proj(LabelingMode.boundingBox, ['a']);
    await localModelAsk(engine, openModelById('owlvit-b32')!, box)([_img]);
    expect(engine.lastLabels, ['a']);
    await localModelAsk(engine, openModelById('yolos-tiny')!, box)([_img]);
    expect(engine.lastLabels, isNull);

    expect(localModelAsk(engine, openModelById('clip-b32')!, cls)([const AutoLabelFile.text(name: 't.txt', text: 'hi')]), throwsA(isA<LocalModelNoResult>()));
  });

  group('받기·지우기 상태', () {
    Future<(ProviderContainer, FakeLocalModelEngine)> make({
      Map<String, Object> prefs = const {},
      Object? loadError,
      bool gpu = false,
      bool mobile = false,
    }) async {
      SharedPreferences.setMockInitialValues(prefs);
      final sp = await SharedPreferences.getInstance();
      final engine = FakeLocalModelEngine(loadError: loadError)..gpu = gpu;
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          localModelEngineProvider.overrideWithValue(engine),
          localIsMobileProvider.overrideWithValue(mobile),
        ],
      );
      addTearDown(c.dispose);
      return (c, engine);
    }

    test('받으면 받음과 실제 크기를 기억하고, 지우면 처음으로', () async {
      final (c, engine) = await make();
      final clip = openModelById('clip-b32')!;
      expect(c.read(localModelsProvider)[clip.id]!.status, LocalModelStatus.none);
      expect(await c.read(localModelsProvider.notifier).download(clip), isTrue);
      final st = c.read(localModelsProvider)[clip.id]!;
      expect(st.status, LocalModelStatus.ready);
      expect(st.total, 2 * 1024 * 1024);
      expect(c.read(sharedPreferencesProvider).getInt(LocalModelsNotifier.prefKey(clip.id)), 2 * 1024 * 1024);

      await c.read(localModelsProvider.notifier).remove(clip);
      expect(engine.removed, [clip.id]);
      expect(c.read(localModelsProvider)[clip.id]!.status, LocalModelStatus.none);
      expect(c.read(sharedPreferencesProvider).getInt(LocalModelsNotifier.prefKey(clip.id)), isNull);
    });

    test('다시 열어도 받은 모델은 받음으로', () async {
      final (c, _) = await make(prefs: {'flutter.${LocalModelsNotifier.prefKey('detr-r50')}': 5});
      expect(c.read(localModelsProvider)['detr-r50']!.status, LocalModelStatus.ready);
    });

    test('받다 실패하면 오류와 이유', () async {
      final (c, _) = await make(loadError: Exception('offline'));
      expect(await c.read(localModelsProvider.notifier).download(openModelById('clip-b32')!), isFalse);
      final st = c.read(localModelsProvider)['clip-b32']!;
      expect(st.status, LocalModelStatus.error);
      expect(st.error, contains('offline'));
    });

    test('WebGPU: 지원하면 기본으로 켜고, 받은 표시는 CPU용·GPU용을 따로 둠, 끄면 엔진에 알림', () async {
      final (c, engine) = await make(gpu: true, prefs: {'flutter.${LocalModelsNotifier.prefKey('clip-b32')}': 7});
      c.read(localModelsProvider);
      await c.read(localGpuProvider.notifier).ready;
      expect(c.read(localGpuProvider).active, isTrue);
      expect(engine.gpuSet, isTrue);
      expect(c.read(localModelsProvider)['clip-b32']!.status, LocalModelStatus.none, reason: 'CPU용만 받아 둠');

      final clip = openModelById('clip-b32')!;
      expect(await c.read(localModelsProvider.notifier).download(clip), isTrue);
      final sp = c.read(sharedPreferencesProvider);
      expect(sp.getInt(LocalModelsNotifier.prefKey(clip.id, gpu: true)), 2 * 1024 * 1024);
      expect(sp.getInt(LocalModelsNotifier.prefKey(clip.id)), 7, reason: 'CPU용 표시는 그대로');

      await c.read(localGpuProvider.notifier).setOn(false);
      expect(engine.gpuSet, isFalse);
      expect(sp.getBool(LocalGpuNotifier.prefKey), isFalse);
      expect(c.read(localModelsProvider)['clip-b32']!.total, 7, reason: 'CPU로 바꾸면 CPU용 표시');

      await c.read(localModelsProvider.notifier).remove(clip);
      expect(sp.getInt(LocalModelsNotifier.prefKey(clip.id)), isNull);
      expect(sp.getInt(LocalModelsNotifier.prefKey(clip.id, gpu: true)), isNull, reason: '지우면 둘 다');
    });

    test('WebGPU를 지원하지 않으면 켜져 있어도 CPU', () async {
      final (c, _) = await make();
      await c.read(localGpuProvider.notifier).ready;
      expect(c.read(localGpuProvider).on, isTrue);
      expect(c.read(localGpuProvider).active, isFalse);
    });

    test('휴대폰은 WebGPU를 기본으로 끄고(켤 수 있음), 사용자가 고른 값이 있으면 그대로', () async {
      final (c, engine) = await make(gpu: true, mobile: true);
      await c.read(localGpuProvider.notifier).ready;
      expect(c.read(localGpuProvider).available, isTrue);
      expect(c.read(localGpuProvider).active, isFalse);
      expect(engine.gpuSet, isFalse);
      await c.read(localGpuProvider.notifier).setOn(true);
      expect(c.read(localGpuProvider).active, isTrue);

      final (c2, _) = await make(gpu: true, mobile: true, prefs: {'flutter.${LocalGpuNotifier.prefKey}': true});
      await c2.read(localGpuProvider.notifier).ready;
      expect(c2.read(localGpuProvider).active, isTrue, reason: '휴대폰에서 켜 둔 사용자');
    });

    test('기기 정보에 휴대폰 여부를 채우고, 시험 실행은 결과를 모델별로 남기고 장치를 바꾸면 비움', () async {
      final (c, engine) = await make(gpu: true);
      engine.device = const LocalDeviceInfo(gpuName: 'apple', memoryGb: 8, freeMb: 1234);
      final d = await c.read(localDeviceProvider.future);
      expect((d.gpu, d.gpuName, d.memoryGb, d.freeMb, d.mobile), (true, 'apple', 8.0, 1234, false));

      c.read(localSelfTestProvider);
      final clip = openModelById('clip-b32')!;
      final r = await c.read(localSelfTestProvider.notifier).run(clip);
      expect(r.ok, isTrue);
      expect(r.device, 'webgpu');
      expect(c.read(localSelfTestProvider)[clip.id]!.result!.ms, 1200);

      await c.read(localGpuProvider.notifier).setOn(false);
      expect(c.read(localSelfTestProvider), isEmpty, reason: '장치가 바뀌면 이전 결과는 맞지 않음');
    });
  });
}

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/core/models/label/label_types.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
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
  Uint8List Function(int n)? mask;
  final segmentCalls = <(String key, double nx, double ny, int n)>[];

  FakeLocalModelEngine({this.scores = const [], this.boxes = const [], this.loadError});

  @override
  bool get supported => true;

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
  Future<List<LocalBox>> detect(OpenModel model, Uint8List image, {List<String>? labels}) async {
    lastLabels = labels;
    return boxes;
  }

  @override
  Future<Uint8List> segmentPoint(
    OpenModel model, {
    required Uint8List rgba,
    required int width,
    required int height,
    required String imageKey,
    required double nx,
    required double ny,
    required int gridSize,
  }) async {
    segmentCalls.add((imageKey, nx, ny, gridSize));
    return mask?.call(gridSize) ?? Uint8List(gridSize * gridSize);
  }
}

Project _proj(LabelingMode mode, List<String> classes) => Project(id: 'p', name: 'P', mode: mode, classes: classes);

final _img = AutoLabelFile.image(name: 'a.png', bytes: Uint8List(4), mimeType: 'image/png', width: 10, height: 10);

void main() {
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

  test('분류 결과 → 라벨: 단일은 1등, 다중은 1등과 기준 이상, 프로젝트 클래스만', () {
    final scores = [const LocalScore('cat', 0.55), const LocalScore('dog', 0.35), const LocalScore('bird', 0.1), const LocalScore('other', 0.9)];
    expect(classificationToLabel(_proj(LabelingMode.singleClassification, ['cat', 'dog', 'bird']), scores), {'class': 'cat'});
    expect(classificationToLabel(_proj(LabelingMode.multiClassification, ['cat', 'dog', 'bird']), scores), {
      'classes': ['cat', 'dog'],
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
    expect(() => boxesToLabel(project, [const LocalBox('dog', 0.9, 0, 0, 1, 1)]), throwsA(isA<LocalModelNoResult>()));
  });

  test('묻기 함수: 분류는 클래스 이름을, 이름 찾기는 클래스 이름을, COCO는 이름 없이', () async {
    final engine = FakeLocalModelEngine(scores: [const LocalScore('b', 0.8), const LocalScore('a', 0.2)]);
    final cls = _proj(LabelingMode.singleClassification, ['a', 'b']);
    expect(await localModelAsk(engine, openModelById('clip-b32')!, cls)([_img]), {'class': 'b'});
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
    Future<(ProviderContainer, FakeLocalModelEngine)> make({Map<String, Object> prefs = const {}, Object? loadError}) async {
      SharedPreferences.setMockInitialValues(prefs);
      final sp = await SharedPreferences.getInstance();
      final engine = FakeLocalModelEngine(loadError: loadError);
      final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(sp), localModelEngineProvider.overrideWithValue(engine)]);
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
  });
}

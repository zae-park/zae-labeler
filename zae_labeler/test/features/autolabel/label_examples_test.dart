// test/features/autolabel/label_examples_test.dart
//
// 사람 라벨 참고: 예시 고르기, Claude 요청에 예시 넣기, 기기 안 분류의 클래스 기준점, 사람 라벨과 먼저 맞춰 보기.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/features/autolabel/application/auto_label_provider.dart';
import 'package:zae_labeler/src/features/autolabel/presentation/auto_label_dialog.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/autolabel/application/example_check.dart';
import 'package:zae_labeler/src/features/project/application/project_providers.dart';
import 'package:zae_labeler/src/features/autolabel/application/auto_label_undo.dart';
import 'package:zae_labeler/src/features/autolabel/application/local_models_provider.dart';
import 'package:zae_labeler/src/features/autolabel/data/claude_labeler.dart';
import 'package:zae_labeler/src/features/autolabel/domain/label_examples.dart';
import 'package:zae_labeler/src/features/autolabel/domain/open_models.dart';

import '../../support/in_memory_storage_helper.dart';
import 'local_models_test.dart' show FakeLocalModelEngine;

Project _project(LabelingMode mode, {Map<String, ReviewMark> marks = const {}, List<String> classes = const ['cat', 'dog']}) => Project(
  id: 'p',
  name: 'Pets',
  mode: mode,
  classes: classes,
  dataInfos: [for (var i = 0; i < 8; i++) DataInfo(id: 'd$i', fileName: 'f$i.jpg')],
  review: ProjectReview(marks),
);

LabelModel _cls(String id, String c) => SingleClassificationLabelModel(dataId: id, label: c, labeledAt: DateTime(2026));

AutoLabelFile _img(String name, {int w = 400, int h = 200, List<int> bytes = const [1]}) =>
    AutoLabelFile.image(name: name, bytes: Uint8List.fromList(bytes), mimeType: 'image/jpeg', width: w, height: h);

void main() {
  group('예시 고르기', () {
    test('사람이 붙인 라벨만: 확인 안 한 AI 제안과 수정 요청은 빼고, 고친 AI 제안과 확인한 라벨은 넣음', () {
      final p = _project(
        LabelingMode.singleClassification,
        marks: {
          'd0': const ReviewMark(ReviewStatus.aiSuggested, 'claude'),
          'd1': const ReviewMark(ReviewStatus.aiSuggested, 'claude', true),
          'd2': const ReviewMark(ReviewStatus.needsFix, 'wrong'),
          'd3': const ReviewMark.approved('x'),
        },
      );
      final labels = [_cls('d0', 'cat'), _cls('d1', 'dog'), _cls('d2', 'cat'), _cls('d3', 'cat'), _cls('d4', 'dog')];
      final ids = pickExamples(p, labels).map((e) => e.itemId).toList();
      expect(ids, containsAll(['d1', 'd3', 'd4']));
      expect(ids, isNot(contains('d0')));
      expect(ids, isNot(contains('d2')));
    });

    test('클래스마다 고르게(확인한 라벨 먼저, 데이터 순서대로), 개수 제한과 제외 목록', () {
      final p = _project(LabelingMode.singleClassification, marks: {'d5': const ReviewMark.approved('x')});
      final labels = [for (var i = 0; i < 6; i++) _cls('d$i', 'cat'), _cls('d6', 'dog'), _cls('d7', 'dog')];
      final ex = pickExamples(p, labels, perClass: 2);
      expect(ex.map((e) => e.itemId), ['d5', 'd6', 'd0', 'd7'], reason: '고양이만 잔뜩 있어도 개가 빠지지 않음');
      expect(ex.first.answer, {'class': 'cat'});
      expect(pickExamples(p, labels, maxTotal: 3), hasLength(3));
      final held = pickExamples(p, labels, exclude: {for (final e in ex) e.itemId});
      expect(held.map((e) => e.itemId), ['d1', 'd2'], reason: '맞춰 보기는 예시와 겹치지 않음(개는 남은 것이 없음)');
      expect(coversAllClasses(p, ex), isTrue);
      expect(coversAllClasses(p, held), isFalse);
    });

    test('비교: 분류는 같은 클래스, 상자는 같은 클래스끼리 IoU 0.5 이상, 텍스트 구간은 같은 위치', () {
      expect(answersAgree(LabelingMode.singleClassification, {'class': 'cat'}, {'class': 'cat'}), isTrue);
      expect(
        answersAgree(
          LabelingMode.multiClassification,
          {
            'classes': ['dog', 'cat'],
          },
          {
            'classes': ['cat', 'dog'],
          },
        ),
        isTrue,
      );
      expect(
        answersAgree(
          LabelingMode.multiClassification,
          {
            'classes': ['cat'],
          },
          {
            'classes': ['cat', 'dog'],
          },
        ),
        isFalse,
      );
      Map<String, dynamic> box(String c, double x) => {
        'boxes': [
          {'class': c, 'x': x, 'y': 0.1, 'w': 0.4, 'h': 0.4},
        ],
      };
      expect(answersAgree(LabelingMode.boundingBox, box('cat', 0.12), box('cat', 0.1)), isTrue);
      expect(answersAgree(LabelingMode.boundingBox, box('cat', 0.4), box('cat', 0.1)), isFalse, reason: '많이 어긋남');
      expect(answersAgree(LabelingMode.boundingBox, box('dog', 0.1), box('cat', 0.1)), isFalse, reason: '클래스가 다름');
      expect(answersAgree(LabelingMode.keypoint, const {}, const {}), isNull, reason: '비교 규칙이 없는 종류');
    });
  });

  group('Claude 예시', () {
    test('예시를 작업 항목 앞에 두고 마지막 예시에 캐시 표시, 시스템 안내에 예시 기준', () {
      final p = _project(LabelingMode.singleClassification);
      final body = ClaudeLabeler.buildRequest(
        p,
        [_img('new.jpg')],
        'claude-opus-5-5',
        examples: [
          ClaudeExample([_img('ex1.jpg')], const {'class': 'cat'}),
          ClaudeExample([_img('ex2.jpg')], const {'class': 'dog'}),
        ],
      );
      final content = body['messages'][0]['content'] as List;
      final texts = [for (final c in content) c['type'] == 'text' ? c['text'] as String : '<image>'];
      expect(texts.indexWhere((t) => t.contains('ex1.jpg')), lessThan(texts.indexWhere((t) => t.contains('new.jpg'))));
      expect(texts, contains('Answer: {"class":"dog"}\n</example 2>'));
      final cached = [
        for (final (i, c) in content.indexed)
          if (c['cache_control'] != null) i,
      ];
      expect(cached, [texts.indexOf('Answer: {"class":"dog"}\n</example 2>')], reason: '예시 끝에 캐시 표시 하나');
      expect(content.where((c) => c['type'] == 'image'), hasLength(3));
      expect(body['system'], contains('<example>'));

      final plain = ClaudeLabeler.buildRequest(p, [_img('new.jpg')], 'claude-opus-5-5');
      expect(jsonEncode(plain), isNot(contains('cache_control')));
      expect(plain['system'], isNot(contains('<example>')));
    });

    test('예시 답 변환: 상자는 줄인 이미지의 픽셀로, 텍스트 구간은 글자와 몇 번째인지로', () {
      final boxes = ClaudeLabeler.exampleAnswer(
        _project(LabelingMode.boundingBox),
        {
          'boxes': [
            {'class': 'cat', 'x': 0.25, 'y': 0.5, 'w': 0.5, 'h': 0.25},
          ],
        },
        [_img('a.jpg', w: 400, h: 200)],
      );
      expect(boxes, {
        'boxes': [
          {'class': 'cat', 'x': 100, 'y': 100, 'w': 200, 'h': 50},
        ],
      });

      const doc = 'Tom met Tom in Paris.';
      final spans = ClaudeLabeler.exampleAnswer(
        _project(LabelingMode.textSpan, classes: const ['PER', 'LOC']),
        {
          'spans': [
            {'class': 'PER', 'start': 8, 'end': 11},
            {'class': 'LOC', 'start': 15, 'end': 20},
            {'class': 'LOC', 'start': 100, 'end': 105},
          ],
        },
        [const AutoLabelFile.text(name: 'a.txt', text: doc)],
      );
      expect(spans, {
        'spans': [
          {'class': 'PER', 'text': 'Tom', 'occurrence': 2},
          {'class': 'LOC', 'text': 'Paris', 'occurrence': 1},
        ],
      });
    });
  });

  group('기기 안 분류: 클래스 기준점', () {
    test('이름 점수는 애매해도 예시 기준점에 가까운 클래스를 고르고, 기준점이 빠진 클래스가 있으면 이름 점수만', () {
      // 이미지는 "dog" 예시와 거의 같은 방향, 이름과의 비슷함은 cat 쪽이 조금 높음
      const e = LocalEmbedding(
        [0.1, 1, 0],
        [
          [0.3, 0.9, 0.3],
          [0.2, 0.9, 0.35],
        ],
      );
      final protos = classPrototypes([
        ({'cat'}, [1.0, 0.0, 0.0]),
        ({'dog'}, [0.0, 1.0, 0.0]),
        ({'dog'}, [0.2, 1.0, 0.0]),
      ]);
      final withEx = blendedScores(const ['cat', 'dog'], e, protos);
      expect(withEx.reduce((a, b) => a.score > b.score ? a : b).label, 'dog');
      expect(withEx.fold(0.0, (s, x) => s + x.score), closeTo(1, 1e-9));

      final textOnly = blendedScores(const ['cat', 'dog'], e, {'cat': protos['cat']!});
      expect(textOnly.reduce((a, b) => a.score > b.score ? a : b).label, 'cat');
    });

    test('예시 이미지로 기준점을 만들고, 묻기 함수는 분류 대신 특징 벡터를 씀', () async {
      final engine = FakeLocalModelEngine()
        ..embedding = (img, labels) => LocalEmbedding(img.first == 1 ? [1.0, 0.0] : [0.0, 1.0], [
          [0.7, 0.7],
          [0.7, 0.7],
        ]);
      final p = _project(LabelingMode.singleClassification);
      final model = openModels.firstWhere((m) => m.task == OpenModelTask.zeroShotClassify);
      final protos = await buildClassPrototypes(
        engine,
        model,
        p,
        const [
          LabelExample('d0', {'class': 'cat'}),
          LabelExample('d1', {'class': 'dog'}),
          LabelExample('missing', {'class': 'dog'}),
        ],
        (id) async {
          if (id == 'missing') throw StateError('no file');
          return [
            _img(id, bytes: [id == 'd0' ? 1 : 2]),
          ];
        },
      );
      expect(protos.keys, unorderedEquals(['cat', 'dog']));
      final ask = localModelAsk(engine, model, p, prototypes: protos);
      expect(
        await ask([
          _img('x', bytes: [1]),
        ]),
        containsPair('class', 'cat'),
      );
      expect(
        await ask([
          _img('y', bytes: [2]),
        ]),
        containsPair('class', 'dog'),
      );
    });
  });

  group('기기 안 상자 찾기: 기준 점수 맞추기', () {
    Map<String, dynamic> human(List<(String, double)> boxes) => {
      'boxes': [
        for (final (c, x) in boxes) {'class': c, 'x': x, 'y': 0.1, 'w': 0.2, 'h': 0.2},
      ],
    };
    LocalBox found(String c, double score, double x) => LocalBox(c, score, x, 0.1, x + 0.2, 0.3);

    test('클래스마다 사람 상자와 가장 잘 맞는 점수: 잘못 찾은 것은 거르고, 기본값보다 낮아도 맞힌 것은 살림', () {
      final p = _project(LabelingMode.boundingBox, classes: const ['cat', 'dog', 'bird']);
      final t = calibrateThresholds(p, [
        ([found('cat', 0.3, 0.1), found('cat', 0.2, 0.6), found('Dog', 0.08, 0.4)], human([('cat', 0.1), ('dog', 0.4)])),
        ([found('cat', 0.35, 0.5), found('bird', 0.5, 0.1)], human([('cat', 0.5)])),
      ], 0.1);
      expect(t['cat'], 0.3, reason: '0.2짜리는 사람 상자가 없는 곳');
      expect(t['dog'], 0.08, reason: '기본값 0.1보다 낮지만 사람 상자와 맞음(이름은 대소문자 무시)');
      expect(t.containsKey('bird'), isFalse, reason: '사람 상자가 없는 클래스는 기본값');
    });

    test('예시로 낮은 기준에서 찾은 상자로 맞추고, 묻기 함수는 맞춘 점수로 거름', () async {
      final model = openModels.firstWhere((m) => m.task == OpenModelTask.zeroShotDetect);
      final p = _project(LabelingMode.boundingBox);
      final engine = FakeLocalModelEngine()
        ..boxesFor = (img) =>
            img.first == 1 ? [found('cat', 0.05, 0.1), found('cat', 0.04, 0.6)] : [found('cat', 0.06, 0.1), found('cat', 0.045, 0.6), found('cat', 0.03, 0.3)];
      final thresholds = await calibrateBoxThresholds(
        engine,
        model,
        p,
        [
          LabelExample('d0', human([('cat', 0.1)])),
        ],
        (id) async => [
          _img(id, bytes: [1]),
        ],
      );
      expect(engine.lastThreshold, calibrationFloor(model), reason: '기본값보다 낮은 점수까지 후보로 받음');
      expect(thresholds, {'cat': 0.05});

      final ask = localModelAsk(engine, model, p, thresholds: thresholds);
      final out = await ask([
        _img('x', bytes: [2]),
      ]);
      expect((out['boxes'] as List).map((b) => b['x']), [0.1], reason: '0.06만 남고 0.045, 0.03은 버림');
      expect(engine.lastThreshold, 0.05);
      // 맞추지 않으면 기준 점수를 엔진(모델 기본값)에 맡김
      await localModelAsk(engine, model, p)([
        _img('x', bytes: [2]),
      ]);
      expect(engine.lastThreshold, isNull);
    });
  });

  test('사람 라벨과 먼저 맞춰 보기: 같은 수, 실패는 따로 세고, 저장하지 않음', () async {
    final p = _project(LabelingMode.singleClassification);
    final humans = [_cls('d0', 'cat'), _cls('d1', 'dog'), _cls('d2', 'cat')];
    final r = await checkAgainstHumans(
      project: p,
      humans: humans,
      loadFiles: (id) async => [_img(id)],
      ask: (files) async => switch (files.single.name) {
        'd0' => {'class': 'cat'},
        'd1' => {'class': 'cat'},
        _ => throw const ClaudeError(ClaudeErrorKind.refusal, 'no'),
      },
    );
    expect((r!.total, r.agreed, r.failed, r.compared), (3, 1, 1, 2));
    expect(await checkAgainstHumans(project: _project(LabelingMode.keypoint), humans: humans, loadFiles: (_) async => [], ask: (_) async => {}), isNull);
  });

  testWidgets('대화상자: 사람 라벨 참고를 켜면 예시 항목은 대상에서 빼고, 먼저 맞춰 보면 같은 수를 보여 줌', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'flutter.autolabel_api_key': 'sk-test'});
    final sp = await SharedPreferences.getInstance();
    final p = _project(LabelingMode.singleClassification);
    final storage = InMemoryStorageHelper()
      ..projects = [p]
      ..seed('p', [for (var i = 0; i < 6; i++) _cls('d$i', i.isEven ? 'cat' : 'dog')]);
    final sent = <Map<String, dynamic>>[];
    final client = MockClient((req) async {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      sent.add(body);
      return http.Response(
        jsonEncode({
          'stop_reason': 'end_turn',
          'content': [
            {
              'type': 'text',
              'text': jsonEncode({'class': 'cat'}),
            },
          ],
        }),
        200,
      );
    });
    final container = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(storage),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(sp),
        autoLabelHttpClientProvider.overrideWithValue(client),
        autoLabelFileLoaderProvider.overrideWithValue((project, id) async => [_img(id)]),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: AutoLabelDialog(project: p)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('auto-label-examples')), findsOneWidget);
    expect(find.textContaining('Sends 4 labels people made'), findsOneWidget);
    expect(find.textContaining('Everything not approved, including human labels (4)'), findsOneWidget, reason: '예시 4개는 다시 라벨링하지 않음');

    await tester.tap(find.byKey(const ValueKey('auto-label-check')));
    await tester.pumpAndSettle();
    expect(find.text('Matched 1 of 2 human labels.'), findsOneWidget, reason: 'd4(cat)는 같고 d5(dog)는 다름');
    expect(sent, hasLength(2));
    expect(jsonEncode(sent.first), contains('cache_control'));
    expect(storage.stored('p', 'd5')?.label, 'dog', reason: '맞춰 보기는 저장하지 않음');

    await tester.tap(find.byKey(const ValueKey('auto-label-examples-switch')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Everything not approved, including human labels (8)'), findsOneWidget);
    expect(find.byKey(const ValueKey('auto-label-check-result')), findsNothing, reason: '설정이 바뀌면 지난 결과는 지움');
  });

  testWidgets('대화상자: 범위 셋(라벨 없음, 확인 안 한 AI 초벌, 사람 라벨까지), 덮어쓰기는 한 번 더 묻고, 끝나면 되돌리기', (tester) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'flutter.autolabel_api_key': 'sk-test'});
    final sp = await SharedPreferences.getInstance();
    final p = _project(
      LabelingMode.singleClassification,
      marks: {'d1': const ReviewMark(ReviewStatus.aiSuggested, 'AI'), 'd2': const ReviewMark(ReviewStatus.aiSuggested, 'AI', true)},
    );
    final storage = InMemoryStorageHelper()
      ..projects = [p]
      ..seed('p', [_cls('d0', 'cat'), _cls('d1', 'dog'), _cls('d2', 'dog')]);
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'stop_reason': 'end_turn',
          'content': [
            {
              'type': 'text',
              'text': jsonEncode({'class': 'dog'}),
            },
          ],
        }),
        200,
      ),
    );
    final container = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(storage),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(sp),
        autoLabelHttpClientProvider.overrideWithValue(client),
        autoLabelFileLoaderProvider.overrideWithValue((project, id) async => [_img(id)]),
      ],
    );
    addTearDown(container.dispose);
    await container.read(projectListProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: AutoLabelDialog(project: p)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // 예시를 끄면 사람 라벨(d0, 고친 초벌 d2)도 대상 후보가 됨
    await tester.tap(find.byKey(const ValueKey('auto-label-examples-switch')));
    await tester.pumpAndSettle();
    expect(find.text('Unlabeled items (5)'), findsOneWidget);
    expect(find.text('Redo unchecked AI drafts (1)'), findsOneWidget, reason: '사람이 고친 초벌은 빠짐');
    expect(find.text('Everything not approved, including human labels (8)'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('auto-label-scope-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('auto-label-start')));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 labels that people made or fixed'), findsOneWidget, reason: '덮어쓰기 전에 사람 라벨 수를 알림');
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
    expect(storage.stored('p', 'd0')?.label, 'cat', reason: '취소하면 아무것도 안 함');

    await tester.tap(find.byKey(const ValueKey('auto-label-start')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('auto-label-overwrite-ok')));
    await tester.pumpAndSettle();
    expect(storage.stored('p', 'd0')?.label, 'dog');
    expect(container.read(lastAutoLabelRunProvider).containsKey('p'), isTrue, reason: '검수 화면에서도 되돌릴 수 있게 기억');

    expect(find.byKey(const ValueKey('auto-label-review-now')), findsOneWidget, reason: '끝나면 바로 확인하러 가기');
    await tester.tap(find.byKey(const ValueKey('auto-label-undo')));
    await tester.pumpAndSettle();
    expect(find.text('Restored 8 items to how they were before the AI run.'), findsOneWidget);
    expect(storage.stored('p', 'd0')?.label, 'cat');
    expect(container.read(projectListProvider).value!.single.review['d2'], const ReviewMark(ReviewStatus.aiSuggested, 'AI', true), reason: '검수 표시도 전으로');
    expect(container.read(lastAutoLabelRunProvider).containsKey('p'), isFalse);
  });
}

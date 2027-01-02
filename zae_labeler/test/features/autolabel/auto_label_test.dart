// test/features/autolabel/auto_label_test.dart
//
// API 키 자동 라벨링: 요청 형식, 응답 해석(박스 픽셀 → 0~1), 오류·재시도, 여러 항목 실행 규칙.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/autolabel/application/auto_label_runner.dart';
import 'package:zae_labeler/src/features/autolabel/application/auto_label_undo.dart';
import 'package:zae_labeler/src/features/autolabel/data/claude_labeler.dart';
import 'package:zae_labeler/src/infra/repositories/label_repository.dart';
import 'package:zae_labeler/src/features/label/application/label_use_cases.dart';
import 'package:zae_labeler/src/infra/repositories/project_repository.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

Project _project(LabelingMode mode, {ProjectReview review = ProjectReview.empty}) => Project(
  id: 'p',
  name: 'Pets',
  mode: mode,
  classes: const ['cat', 'dog'],
  dataInfos: const [
    DataInfo(id: 'd0', fileName: 'a.jpg'),
    DataInfo(id: 'd1', fileName: 'b.jpg'),
    DataInfo(id: 'd2', fileName: 'c.jpg'),
  ],
  review: review,
);

final _img = AutoLabelFile.image(name: 'a.jpg', bytes: Uint8List.fromList([1, 2, 3]), mimeType: 'image/jpeg', width: 400, height: 200);

String _reply(Map<String, dynamic> out, {String stop = 'end_turn'}) => jsonEncode({
  'stop_reason': stop,
  'content': [
    {'type': 'thinking', 'thinking': ''},
    {'type': 'text', 'text': jsonEncode(out)},
  ],
});

ClaudeLabeler _labeler(MockClient client, {String model = 'claude-opus-5-5'}) =>
    ClaudeLabeler(client: client, apiKey: 'sk-test', model: model, backoff: (_, _) => Duration.zero);

void main() {
  group('요청', () {
    test('브라우저 직접 호출 헤더, 이미지·작업 설명, 클래스 enum 스키마', () async {
      late http.Request sent;
      final labeler = _labeler(
        MockClient((req) async {
          sent = req;
          return http.Response(_reply({'class': 'cat'}), 200);
        }),
      );
      final out = await labeler.label(_project(LabelingMode.singleClassification), [_img]);
      expect(out, {'class': 'cat'});

      expect(sent.url.toString(), 'https://api.anthropic.com/v1/messages');
      expect(sent.headers['x-api-key'], 'sk-test');
      expect(sent.headers['anthropic-dangerous-direct-browser-access'], 'true');
      expect(sent.headers['anthropic-version'], ClaudeLabeler.apiVersion);
      expect(sent.headers['anthropic-beta'], 'server-side-fallback-2026-07-01');

      final body = jsonDecode(sent.body) as Map<String, dynamic>;
      expect(body['model'], 'claude-opus-5-5');
      expect(body['fallbacks'], 'default');
      expect(body.containsKey('thinking'), isFalse);
      expect(body['output_config']['format']['schema']['properties']['class'], {
        'type': 'string',
        'enum': ['cat', 'dog'],
      });
      final content = body['messages'][0]['content'] as List;
      expect(content.map((c) => c['type']), ['text', 'image', 'text']);
      expect(content[0]['text'], contains('400×200 px'));
      expect(content[1]['source'], {
        'type': 'base64',
        'media_type': 'image/jpeg',
        'data': base64Encode([1, 2, 3]),
      });
    });

    test('Haiku에는 대체 모델 설정을 보내지 않는다', () {
      final body = ClaudeLabeler.buildRequest(_project(LabelingMode.singleClassification), [_img], 'claude-haiku-5-5');
      expect(body.containsKey('fallbacks'), isFalse);
    });

    test('교차 분류는 두 파일을 source/target으로, 텍스트 파일은 <file>로 감싼다', () {
      final body = ClaudeLabeler.buildRequest(_project(LabelingMode.crossClassification), [
        const AutoLabelFile.text(name: 'x.txt', text: 'hello'),
        const AutoLabelFile.text(name: 'y.txt', text: 'world'),
      ], 'claude-opus-5-5');
      final texts = [for (final c in body['messages'][0]['content'] as List) c['text'] as String];
      expect(texts[0], allOf(contains('(source)'), contains('<file>\nhello\n</file>')));
      expect(texts[1], contains('(target)'));
      expect(body['output_config']['format']['schema']['required'], ['relation']);
    });
  });

  group('응답', () {
    test('박스: 픽셀 → 0~1, 이미지 밖은 잘라 내고 크기 없는 상자는 버린다', () async {
      final labeler = _labeler(
        MockClient(
          (_) async => http.Response(
            _reply({
              'boxes': [
                {'class': 'cat', 'x': 40, 'y': 20, 'w': 200, 'h': 100},
                {'class': 'dog', 'x': 300, 'y': 150, 'w': 200, 'h': 100}, // 오른쪽 아래로 넘침
                {'class': 'dog', 'x': 10, 'y': 10, 'w': 0, 'h': 5},
              ],
            }),
            200,
          ),
        ),
      );
      final out = await labeler.label(_project(LabelingMode.boundingBox), [_img]);
      final boxes = out['boxes'] as List;
      expect(boxes, hasLength(2));
      expect(boxes[0], {'class': 'cat', 'x': 0.1, 'y': 0.1, 'w': 0.5, 'h': 0.5});
      expect(boxes[1], {'class': 'dog', 'x': 0.75, 'y': 0.75, 'w': 0.25, 'h': 0.25});
    });

    test('거절·잘림·JSON 아님은 항목 오류', () {
      expect(
        () => ClaudeLabeler.parseResponse(
          jsonEncode({
            'stop_reason': 'refusal',
            'content': [],
            'stop_details': {'explanation': 'nope'},
          }),
        ),
        throwsA(isA<ClaudeError>().having((e) => e.kind, 'kind', ClaudeErrorKind.refusal).having((e) => e.message, 'message', contains('nope'))),
      );
      expect(() => ClaudeLabeler.parseResponse(_reply({}, stop: 'max_tokens')), throwsA(isA<ClaudeError>()));
      expect(
        () => ClaudeLabeler.parseResponse(
          jsonEncode({
            'stop_reason': 'end_turn',
            'content': [
              {'type': 'text', 'text': 'cat'},
            ],
          }),
        ),
        throwsA(isA<ClaudeError>()),
      );
    });
  });

  group('오류', () {
    test('401은 실행을 멈추는 인증 오류(API 메시지 그대로)', () async {
      final labeler = _labeler(MockClient((_) async => http.Response('{"error":{"type":"authentication_error","message":"invalid x-api-key"}}', 401)));
      await expectLater(
        labeler.label(_project(LabelingMode.singleClassification), [_img]),
        throwsA(isA<ClaudeError>().having((e) => e.stopsRun, 'stopsRun', isTrue).having((e) => e.message, 'message', 'invalid x-api-key')),
      );
    });

    test('429·529는 다시 시도한다', () async {
      var calls = 0;
      final labeler = _labeler(
        MockClient((_) async {
          calls++;
          if (calls == 1) return http.Response('{}', 429, headers: {'retry-after': '1'});
          if (calls == 2) return http.Response('{}', 529);
          return http.Response(_reply({'class': 'dog'}), 200);
        }),
      );
      expect(await labeler.label(_project(LabelingMode.singleClassification), [_img]), {'class': 'dog'});
      expect(calls, 3);
    });

    test('연결 실패(CORS 등)는 실행을 멈춘다', () async {
      final labeler = _labeler(MockClient((_) async => throw http.ClientException('XMLHttpRequest error.')));
      await expectLater(
        labeler.label(_project(LabelingMode.singleClassification), [_img]),
        throwsA(isA<ClaudeError>().having((e) => e.kind, 'kind', ClaudeErrorKind.network)),
      );
    });
  });

  group('실행', () {
    late LabelUseCases labels;
    setUp(() {
      final storage = InMemoryStorageHelper();
      labels = LabelUseCases.from(LabelRepository(storageHelper: storage), ProjectRepository(storageHelper: storage, files: MemoryLocalFileStore()));
    });

    test('승인된 항목은 건너뛰고, 저장한 항목은 모델 이름으로 AI 제안 표시, 틀린 답은 실패로 센다', () async {
      final project = _project(LabelingMode.singleClassification, review: ProjectReview.empty.set('d0', const ReviewMark.approved()));
      final marks = <String, ReviewMark?>{};
      final answers = {'d1': 'dog', 'd2': 'bird'};
      final runner = AutoLabelRunner(
        project: project,
        loadFiles: (id) async => [AutoLabelFile.text(name: id, text: id)],
        ask: (files) async => {'class': answers[files.single.name]},
        labels: labels,
        markReview: (_, m) async => marks.addAll(m),
        source: 'Claude Opus 5.5',
      );
      final progress = <int>[];
      final r = await runner.run(['d0', 'd1', 'd2'], onProgress: (p) => progress.add(p.done));

      expect([r.total, r.done, r.saved], [2, 2, 1]);
      expect(r.failed.single.$1, 'd2');
      expect(r.failed.single.$2, contains('not a class'));
      expect(marks, {'d1': const ReviewMark(ReviewStatus.aiSuggested, 'Claude Opus 5.5')});
      expect((await labels.loadAll('p')).map((m) => (m as SingleClassificationLabelModel).label), ['dog']);
      expect(progress.last, 2);
    });

    test('검수자가 수정 필요로 돌려보낸 항목은 AI가 라벨을 채워도 수정 필요(메모)가 그대로', () async {
      final marks = <String, ReviewMark?>{};
      final runner = AutoLabelRunner(
        project: _project(LabelingMode.singleClassification, review: ProjectReview.empty.set('d0', const ReviewMark.needsFix('ears'))),
        loadFiles: (id) async => [AutoLabelFile.text(name: id, text: id)],
        ask: (_) async => {'class': 'dog'},
        labels: labels,
        markReview: (_, m) async => marks.addAll(m),
        source: 'AI',
      );
      final r = await runner.run(['d0', 'd1']);
      expect(r.saved, 2);
      expect(marks.keys, ['d1'], reason: 'd0의 수정 요청을 AI 표시로 덮지 않음');
    });

    test('기기 안 모델의 확신 점수는 검수 표시에 남고, 라벨에는 들어가지 않음', () async {
      final marks = <String, ReviewMark?>{};
      final runner = AutoLabelRunner(
        project: _project(LabelingMode.singleClassification),
        loadFiles: (id) async => [AutoLabelFile.text(name: id, text: id)],
        ask: (files) async => files.single.name == 'd0' ? {'class': 'dog', 'score': 37} : {'class': 'cat'},
        labels: labels,
        markReview: (_, m) async => marks.addAll(m),
        source: 'CLIP',
      );
      await runner.run(['d0', 'd1']);
      expect(marks['d0'], const ReviewMark(ReviewStatus.aiSuggested, 'CLIP', false, 37));
      expect(marks['d1']!.score, isNull, reason: '점수를 내지 않는 AI');
      expect((await labels.loadAll('p')).map((m) => (m as SingleClassificationLabelModel).label), unorderedEquals(['dog', 'cat']));
    });

    test('되돌리기: 이전 라벨과 검수 표시로 돌리되, 그 뒤에 사람이 고치거나 확인한 항목은 그대로', () async {
      await labels.save(
        projectId: 'p',
        dataId: 'd1',
        model: SingleClassificationLabelModel(dataId: 'd1', label: 'cat', labeledAt: DateTime(2026)),
      );
      var project = _project(LabelingMode.singleClassification);
      final marks = <String, ReviewMark?>{};
      final runner = AutoLabelRunner(
        project: project,
        loadFiles: (id) async => [AutoLabelFile.text(name: id, text: id)],
        ask: (_) async => {'class': 'dog'},
        labels: labels,
        markReview: (_, m) async => marks.addAll(m),
        source: 'AI',
      );
      await runner.run(['d0', 'd1', 'd2']);
      expect(runner.record.changes.keys, unorderedEquals(['d0', 'd1', 'd2']));
      expect((runner.record.changes['d1']!.before as SingleClassificationLabelModel).label, 'cat');
      expect(runner.record.changes['d0']!.before, isNull);

      // d2는 사람이 확인함
      project = project.copyWith(
        review: ProjectReview.empty
            .set('d0', const ReviewMark(ReviewStatus.aiSuggested, 'AI'))
            .set('d1', const ReviewMark(ReviewStatus.aiSuggested, 'AI'))
            .set('d2', const ReviewMark.approved('x')),
      );
      marks.clear();
      final r = await undoAutoLabelRun(project, runner.record, labels: labels, markReview: (_, m) async => marks.addAll(m));
      expect((r.restored, r.kept), (2, 1));
      expect(marks, {'d0': null, 'd1': null});
      final now = await labels.loadMap('p');
      expect((now['d1'] as SingleClassificationLabelModel).label, 'cat', reason: '사람 라벨로 돌아감');
      expect(now['d0']?.isLabeled ?? false, isFalse, reason: '라벨이 없던 항목은 비움');
      expect((now['d2'] as SingleClassificationLabelModel).label, 'dog', reason: '확인한 항목은 그대로');
    });

    test('키 오류가 나면 남은 항목을 묻지 않고 멈춘다(첫 항목은 혼자 보냄)', () async {
      var asked = 0;
      final runner = AutoLabelRunner(
        project: _project(LabelingMode.singleClassification),
        loadFiles: (id) async => const [],
        ask: (_) async {
          asked++;
          throw const ClaudeError(ClaudeErrorKind.auth, 'invalid x-api-key');
        },
        labels: labels,
        markReview: (_, _) async {},
        source: 'x',
      );
      final r = await runner.run(['d0', 'd1', 'd2']);
      expect(asked, 1);
      expect(r.stopError, 'invalid x-api-key');
      expect(r.saved, 0);
    });

    test('멈추기를 누르면 진행 중인 것만 끝내고 멈춘다', () async {
      late AutoLabelRunner runner;
      runner = AutoLabelRunner(
        project: _project(LabelingMode.singleClassification),
        loadFiles: (id) async => [AutoLabelFile.text(name: id, text: id)],
        ask: (_) async {
          runner.cancel();
          return {'class': 'cat'};
        },
        labels: labels,
        markReview: (_, _) async {},
        source: 'x',
        concurrency: 1,
      );
      final r = await runner.run(['d0', 'd1', 'd2']);
      expect([r.done, r.saved], [1, 1]);
    });
  });
}

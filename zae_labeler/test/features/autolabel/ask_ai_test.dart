// test/features/autolabel/ask_ai_test.dart
//
// AI에게 묻기: 도구를 쓰는 대화(요청 형식·덧붙이기·도구 오류·거절), 대화 상태, 패널 화면.
import 'dart:convert';

import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/review/domain/ai_action.dart';
import 'package:zae_labeler/src/features/autolabel/application/ask_ai_provider.dart';
import 'package:zae_labeler/src/features/autolabel/application/auto_label_provider.dart';
import 'package:zae_labeler/src/features/autolabel/data/claude_chat.dart';
import 'package:zae_labeler/src/features/autolabel/data/claude_labeler.dart';
import 'package:zae_labeler/src/features/autolabel/presentation/ask_ai_panel.dart';
import 'package:zae_labeler/src/features/project/application/project_providers.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';

import '../../support/in_memory_storage_helper.dart';

final _project = Project(
  id: 'p',
  name: 'Pets',
  mode: LabelingMode.singleClassification,
  classes: const ['cat', 'dog'],
  dataInfos: [for (var i = 0; i < 3; i++) DataInfo(id: 'd$i', fileName: 'img_$i.png')],
);

Map<String, dynamic> _toolUse(String id, String name, [Map<String, dynamic> input = const {}]) => {
  'stop_reason': 'tool_use',
  'content': [
    {'type': 'thinking', 'thinking': '', 'signature': 'sig-$id'},
    {'type': 'text', 'text': 'Let me check.'},
    {'type': 'tool_use', 'id': id, 'name': name, 'input': input},
  ],
};

Map<String, dynamic> _text(String text, {String stop = 'end_turn'}) => {
  'stop_reason': stop,
  'content': [
    {'type': 'text', 'text': text},
  ],
};

/// 차례대로 답하는 가짜 Anthropic. 받은 요청 본문을 [sent]에 남깁니다.
MockClient _anthropic(List<Object> replies, List<Map<String, dynamic>> sent, {List<http.Request>? requests}) {
  var i = 0;
  return MockClient((req) async {
    requests?.add(req);
    sent.add(jsonDecode(req.body) as Map<String, dynamic>);
    final r = replies[i++];
    if (r is http.Response) return r;
    return http.Response(jsonEncode(r), 200, headers: {'content-type': 'application/json'});
  });
}

void main() {
  group('ClaudeChat', () {
    test('도구를 쓰고 답한다: 헤더·도구·덧붙이기·도구 결과', () async {
      final sent = <Map<String, dynamic>>[];
      final requests = <http.Request>[];
      final calls = <(String, Map<String, dynamic>)>[];
      final chat = ClaudeChat(
        client: _anthropic(
          [
            _toolUse('t1', 'project_status', {'project_id': 'p'}),
            _text('83% done. Review 2 items next.'),
          ],
          sent,
          requests: requests,
        ),
        apiKey: 'sk-test',
        model: 'claude-opus-5-5',
        project: _project,
        language: 'ko',
        runTool: (name, input) async {
          calls.add((name, input));
          return '{"items":3}';
        },
      );
      final tools = <String>[];
      final reply = await chat.ask('어디까지 됐어?', onTool: tools.add);
      expect(reply.text, '83% done. Review 2 items next.');
      expect(reply.tools, ['project_status']);
      expect(tools, ['project_status']);
      expect(calls.single.$1, 'project_status');

      final h = requests.first.headers;
      expect(h['x-api-key'], 'sk-test');
      expect(h['anthropic-dangerous-direct-browser-access'], 'true');
      expect(h['anthropic-beta'], 'server-side-fallback-2026-07-01');
      final first = sent.first;
      expect(first['model'], 'claude-opus-5-5');
      expect(first['fallbacks'], 'default');
      expect(first['cache_control'], {'type': 'ephemeral'});
      expect(first.containsKey('thinking'), isFalse, reason: 'Opus 5.5는 생각을 끌 수 없음(기본 adaptive)');
      expect(first['output_config'], {'effort': 'low'});
      expect(
        [for (final t in first['tools'] as List) t['name']],
        ['project_status', 'get_project', 'get_quality', 'recent_activity', 'list_items', 'how_to', 'propose_action'],
      );
      expect(first['system'], contains('Reply in Korean'));
      expect(first['system'], contains('"p"'));

      // 두 번째 요청: Claude가 준 블록(생각 블록 포함)을 그대로 돌려보내고 도구 결과를 붙임
      final second = sent[1]['messages'] as List;
      expect(second, hasLength(3));
      expect(second[1]['role'], 'assistant');
      expect(second[1]['content'], _toolUse('t1', 'project_status', {'project_id': 'p'})['content']);
      expect(second[2]['content'], [
        {'type': 'tool_result', 'tool_use_id': 't1', 'content': '{"items":3}'},
      ]);
      expect(chat.messages, hasLength(4), reason: '질문·도구 요청·도구 결과·답');
    });

    test('도구가 실패하면 is_error로 알리고, Haiku는 대체 모델을 쓰지 않는다', () async {
      final sent = <Map<String, dynamic>>[];
      final chat = ClaudeChat(
        client: _anthropic([_toolUse('t1', 'get_quality'), _text('Not a team project.')], sent),
        apiKey: 'k',
        model: 'claude-haiku-5-5',
        project: _project,
        runTool: (_, _) async => throw const ClaudeToolFailure('not shared'),
      );
      await chat.ask('team?');
      expect(sent.first.containsKey('fallbacks'), isFalse);
      expect((sent[1]['messages'] as List)[2]['content'][0], {'type': 'tool_result', 'tool_use_id': 't1', 'content': 'not shared', 'is_error': true});
    });

    test('거절·오류면 이번 질문을 대화에서 빼고, 잘린 답은 표시한다', () async {
      final sent = <Map<String, dynamic>>[];
      final chat = ClaudeChat(
        client: _anthropic([
          _text('first'),
          {'stop_reason': 'refusal', 'content': <Object>[]},
          http.Response('{"error":{"message":"invalid x-api-key"}}', 401),
          _text('partial', stop: 'max_tokens'),
        ], sent),
        apiKey: 'k',
        model: 'claude-sonnet-5-5',
        project: _project,
        runTool: (_, _) async => '{}',
        backoff: (_, _) => Duration.zero,
      );
      await chat.ask('one');
      expect(chat.messages, hasLength(2));
      await expectLater(chat.ask('two'), throwsA(isA<ClaudeError>().having((e) => e.kind, 'kind', ClaudeErrorKind.refusal)));
      expect(chat.messages, hasLength(2), reason: '거절된 질문은 빠짐');
      await expectLater(chat.ask('three'), throwsA(isA<ClaudeError>().having((e) => e.kind, 'kind', ClaudeErrorKind.auth)));
      expect(chat.messages, hasLength(2));
      final r = await chat.ask('four');
      expect(r.truncated, isTrue);
      expect(chat.messages, hasLength(4));
    });

    test('도구 결과가 너무 길면 자른다', () async {
      final sent = <Map<String, dynamic>>[];
      final chat = ClaudeChat(
        client: _anthropic([_toolUse('t1', 'list_items'), _text('ok')], sent),
        apiKey: 'k',
        model: 'claude-opus-5-5',
        project: _project,
        runTool: (_, _) async => 'x' * 40000,
      );
      await chat.ask('list');
      final content = (sent[1]['messages'] as List)[2]['content'][0]['content'] as String;
      expect(content.length, lessThan(30100));
      expect(content, contains('cut'));
    });
  });

  group('대화 상태', () {
    late ProviderContainer c;
    late List<Map<String, dynamic>> sent;

    Future<void> setUp(List<Object> replies, {String key = 'sk-test'}) async {
      SharedPreferences.setMockInitialValues({if (key.isNotEmpty) 'flutter.autolabel_api_key': key});
      final sp = await SharedPreferences.getInstance();
      sent = [];
      final storage = InMemoryStorageHelper()
        ..projects = [_project]
        ..seed('p', [SingleClassificationLabelModel(dataId: 'd0', label: 'cat', labeledAt: DateTime(2026))]);
      c = ProviderContainer(
        overrides: [
          storageHelperProvider.overrideWithValue(storage),
          localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
          sharedPreferencesProvider.overrideWithValue(sp),
          autoLabelHttpClientProvider.overrideWithValue(_anthropic(replies, sent)),
        ],
      );
      addTearDown(c.dispose);
      await c.read(projectListProvider.future);
    }

    test('앱의 도구 처리기로 project_status를 실행하고 답을 쌓는다', () async {
      await setUp([_toolUse('t1', 'project_status'), _text('1 of 3 labeled.'), _text('Label d1 and d2.')]);
      final n = c.read(askAiProvider('p').notifier);
      await n.ask('status?', language: 'en');
      var s = c.read(askAiProvider('p'));
      expect(s.busy, isFalse);
      expect([for (final m in s.messages) m.text], ['status?', '1 of 3 labeled.']);
      expect(s.messages.last.tools, ['project_status']);
      final result = jsonDecode((sent[1]['messages'] as List)[2]['content'][0]['content'] as String) as Map;
      expect(result['progress']['labeled'], 1, reason: '실제 프로젝트 데이터로 답함');

      await n.ask('next?', language: 'en');
      s = c.read(askAiProvider('p'));
      expect(s.messages, hasLength(4));
      expect((sent.last['messages'] as List), hasLength(5), reason: '앞 대화를 이어서 보냄');
    });

    test('쓰기 도구는 실행하지 않는다', () async {
      await setUp([
        _toolUse('t1', 'set_labels', {'labels': <Object>[]}),
        _text('I cannot change labels.'),
      ]);
      await c.read(askAiProvider('p').notifier).ask('label all', language: 'en');
      final tr = (sent[1]['messages'] as List)[2]['content'][0];
      expect(tr['is_error'], isTrue);
      expect(tr['content'], contains('Unknown tool'));
    });

    test('제안(AI 4단계): 카드만 만들고, 확인해야 검수 표시를 저장한다', () async {
      await setUp([
        _toolUse('t1', 'propose_action', {
          'kind': 'needs_fix',
          'item_ids': ['d0', 'nope', 'd0'],
          'note': 'Check the ears',
          'reason': 'Looks like a fox',
        }),
        _text('I prepared a card. Press Run to send it back.'),
      ]);
      final n = c.read(askAiProvider('p').notifier);
      await n.ask('send d0 back', language: 'en');
      final tr = (sent[1]['messages'] as List)[2]['content'][0];
      expect(tr['is_error'], isNull);
      final result = jsonDecode(tr['content'] as String) as Map;
      expect(result['done'], isFalse);
      expect(result['skipped'], 2, reason: '없는 id와 중복');

      final a = c.read(askAiProvider('p')).messages.last.actions.single;
      expect(a.kind, AiActionKind.needsFix);
      expect(a.itemIds, ['d0']);
      expect(a.itemNames, ['img_0.png']);
      expect(a.state, AiActionState.pending);
      var p = (await c.read(projectListProvider.future)).single;
      expect(p.review.marks, isEmpty, reason: '확인 전에는 바뀌지 않음');

      expect(await n.confirm(a.id), isTrue);
      p = (await c.read(projectListProvider.future)).single;
      expect(p.review.marks['d0']?.status, ReviewStatus.needsFix);
      expect(p.review.marks['d0']?.note, 'Check the ears');
      expect(p.review.marks['d0']?.flaggedFp, isNotEmpty, reason: '돌려보낼 때의 라벨 지문(고쳤는지 보려고)');
      expect(c.read(askAiProvider('p')).messages.last.actions.single.state, AiActionState.done);
      expect(await n.confirm(a.id), isFalse, reason: '두 번 실행하지 않음');
    });

    test('제안: 라벨 없는 항목 승인·없는 id·메모 없는 수정 필요는 Claude에게 오류로 돌려준다', () async {
      await setUp([
        _toolUse('t1', 'propose_action', {
          'kind': 'approve',
          'item_ids': ['d1', 'd2'],
          'reason': 'x',
        }),
        _toolUse('t2', 'propose_action', {
          'kind': 'needs_fix',
          'item_ids': ['d0'],
          'reason': 'x',
        }),
        _toolUse('t3', 'propose_action', {'kind': 'auto_label', 'reason': 'Two items left'}),
        _toolUse('t4', 'propose_action', {'kind': 'request_feature', 'reason': 'x'}),
        _toolUse('t5', 'propose_action', {'kind': 'request_feature', 'note': 'Please add VOC export', 'reason': 'Not supported yet'}),
        _text('Done proposing.'),
      ]);
      await c.read(askAiProvider('p').notifier).ask('approve all', language: 'en');
      Map<String, dynamic> result(int i) => (sent[i]['messages'] as List).last['content'][0] as Map<String, dynamic>;
      expect(result(1)['is_error'], isTrue);
      expect(result(1)['content'], contains('can be approved'));
      expect(result(2)['is_error'], isTrue);
      expect(result(2)['content'], contains('note'));
      expect(result(3)['is_error'], isNull);
      expect(result(4)['is_error'], isTrue, reason: '요청 글 없음');
      expect(result(5)['is_error'], isNull);
      final actions = c.read(askAiProvider('p')).messages.last.actions;
      expect([for (final a in actions) a.kind], [AiActionKind.autoLabel, AiActionKind.requestFeature]);
      expect(actions.last.note, 'Please add VOC export');
      c.read(askAiProvider('p').notifier).dismiss(actions.first.id);
      expect(c.read(askAiProvider('p')).messages.last.actions.first.state, AiActionState.dismissed);
    });

    test('실패하면 오류와 다시 물을 질문을 남기고, 키를 지우면 대화도 지운다', () async {
      await setUp([http.Response('{"error":{"message":"overloaded"}}', 400), _text('ok')]);
      final n = c.read(askAiProvider('p').notifier);
      await n.ask('hi', language: 'en');
      var s = c.read(askAiProvider('p'));
      expect(s.error?.message, 'overloaded');
      expect(s.failedQuestion, 'hi');
      expect(s.messages, isEmpty);

      await n.ask('hi', language: 'en');
      expect(c.read(askAiProvider('p')).messages, hasLength(2));
      await c.read(autoLabelSettingsProvider.notifier).forgetKey();
      s = c.read(askAiProvider('p'));
      expect(s.messages, isEmpty);
    });
  });

  group('패널', () {
    Future<List<Map<String, dynamic>>> pump(WidgetTester tester, {String key = '', List<Object> replies = const []}) async {
      SharedPreferences.setMockInitialValues({if (key.isNotEmpty) 'flutter.autolabel_api_key': key});
      final sp = await SharedPreferences.getInstance();
      final sent = <Map<String, dynamic>>[];
      final storage = InMemoryStorageHelper()..projects = [_project];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageHelperProvider.overrideWithValue(storage),
            localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
            sharedPreferencesProvider.overrideWithValue(sp),
            autoLabelHttpClientProvider.overrideWithValue(_anthropic(replies, sent)),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              appBar: AppBar(actions: [AskAiButton(project: _project)]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return sent;
    }

    testWidgets('키가 없으면 키를 넣고, 넣으면 질문 예시가 보인다', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const ValueKey('ask-ai')));
      await tester.pumpAndSettle();
      expect(find.text('To ask AI, add your Anthropic API key.'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('ask-ai-key')), 'sk-ant-1');
      await tester.tap(find.byKey(const ValueKey('ask-ai-save-key')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('ask-ai-suggest-0')), findsOneWidget);
      expect(find.textContaining('Your data files are not sent'), findsOneWidget);
    });

    testWidgets('질문 예시를 누르면 답과 확인한 정보가 보인다', (tester) async {
      final sent = await pump(tester, key: 'sk-test', replies: [_toolUse('t1', 'project_status'), _text('Nothing is labeled yet.')]);
      await tester.tap(find.byKey(const ValueKey('ask-ai')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ask-ai-suggest-0')));
      await tester.pumpAndSettle();
      expect(find.text('Where does this project stand, and what should I do next?'), findsOneWidget);
      expect(find.text('Nothing is labeled yet.'), findsOneWidget);
      expect(find.text('Looked at: progress'), findsOneWidget);
      expect(sent.first['system'], contains('Reply in English'));

      await tester.tap(find.byKey(const ValueKey('ask-ai-new')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('ask-ai-suggest-0')), findsOneWidget, reason: '새 대화');
    });

    testWidgets('제안 카드: 무엇을 할지 보여 주고, 실행을 누르면 저장하고 완료로 바뀐다', (tester) async {
      await pump(
        tester,
        key: 'sk-test',
        replies: [
          _toolUse('t1', 'propose_action', {
            'kind': 'clear_mark',
            'item_ids': ['d0', 'd1', 'd2', 'x'],
            'reason': 'Start the review over',
          }),
          _text('Press Run to clear them.'),
        ],
      );
      await tester.tap(find.byKey(const ValueKey('ask-ai')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('ask-ai-input')), 'clear marks');
      await tester.tap(find.byKey(const ValueKey('ask-ai-send')));
      await tester.pumpAndSettle();
      expect(find.text('Clear review marks on 3 items'), findsOneWidget);
      expect(find.text('Start the review over'), findsOneWidget);
      expect(find.text('img_0.png, img_1.png, img_2.png'), findsOneWidget);
      expect(find.textContaining('1 items were left out'), findsOneWidget);
      expect(find.text('Looked at: suggestion'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ask-ai-action-run-0')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('ask-ai-action-run-0')), findsNothing);
      expect(find.text('Done.'), findsWidgets);
    });

    testWidgets('오류가 나면 알리고 다시 시도할 수 있다', (tester) async {
      await pump(tester, key: 'sk-test', replies: [http.Response('{"error":{"message":"bad key"}}', 401), _text('Fine.')]);
      await tester.tap(find.byKey(const ValueKey('ask-ai')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('ask-ai-input')), 'hello');
      await tester.tap(find.byKey(const ValueKey('ask-ai-send')));
      await tester.pumpAndSettle();
      expect(find.text('The API key was rejected. Check the key.'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ask-ai-retry')));
      await tester.pumpAndSettle();
      expect(find.text('Fine.'), findsOneWidget);
      expect(find.byKey(const ValueKey('ask-ai-error')), findsNothing);
    });
  });
}

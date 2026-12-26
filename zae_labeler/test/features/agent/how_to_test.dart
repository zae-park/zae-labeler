// test/features/agent/how_to_test.dart
//
// 사용법 검색(how_to): 자료가 site/pages와 같은지, 언어별로 맞는 글을 찾는지, 도구 응답 모양.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/features/agent/application/agent_tool_handler.dart';
import 'package:zae_labeler/src/features/agent/domain/how_to.dart';
import 'package:zae_labeler/src/features/label/label.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late HowToIndex index;
  setUpAll(() async => index = HowToIndex.fromJson(await rootBundle.loadString('assets/help/how_to.json')));

  test('자료에 6개 언어와 FAQ·기능·형식 글이 있다', () {
    expect(index.languages, containsAll(['en', 'ko', 'ja', 'zh', 'es', 'hi']));
    expect({for (final d in index.docs) d.slug}, containsAll(['faq', 'formats/yolo', 'features/team-labeling']));
    for (final d in index.docs) {
      expect(d.url, startsWith('https://zae-labeler.web.app/'));
      expect(d.text, isNotEmpty);
    }
  });

  test('한국어·영어·일본어 질문이 맞는 글을 찾는다', () {
    expect(index.search('YOLO로 어떻게 내보내?', lang: 'ko').first.slug, 'formats/yolo');
    expect(index.search('팀원 초대는?', lang: 'ko').map((d) => d.slug), anyOf(contains('faq'), contains('features/team-labeling')));
    expect(index.search('How do I invite teammates?').map((d) => d.slug), contains('features/team-labeling'));
    expect(index.search('Is it free?').first.heading, 'Is ZAE Labeler free?');
    expect(index.search('COCOで書き出すには', lang: 'ja').first.slug, 'formats/coco');
    expect(index.search('YOLO', lang: 'ko').every((d) => d.lang == 'ko'), isTrue);
  });

  test('없는 언어는 영어로, 맞는 글이 없으면 빈 목록', () {
    expect(index.search('export COCO', lang: 'fr').first.lang, 'en');
    expect(index.search('?!'), isEmpty);
    expect(index.search('qqqzzzxxx'), isEmpty);
  });

  test('how_to 도구: 결과·주소, 못 찾으면 안내', () async {
    final h = AgentToolHandler(
      projects: () async => const [],
      labels: _NoLabels(),
      readBytes: (_) async => Uint8List(0),
      downscale: (b, m) async => (b, m),
      markReview: (_, _) async {},
      onLabelsChanged: (_) {},
      howTo: () async => index,
    );
    final r = jsonDecode((await h.call('how_to', {'query': 'export YOLO', 'lang': 'ko-KR', 'limit': 2}))['content'][0]['text'] as String);
    final results = (r['results'] as List).cast<Map<String, dynamic>>();
    expect(results, hasLength(2));
    expect(results.first['url'], 'https://zae-labeler.web.app/ko/formats/yolo/');
    expect(results.first.keys, containsAll(['page', 'heading', 'text', 'url']));

    final none = jsonDecode((await h.call('how_to', {'query': 'qqqzzzxxx'}))['content'][0]['text'] as String);
    expect(none['results'], isEmpty);
    expect(none['note'], contains('faq'));
    expect((await h.call('how_to', const {}))['isError'], isTrue, reason: 'query 필요');
  });

  test('글자 묶음: 띄어쓰기 없는 한·중·일은 두 글자씩, 흔한 영어 낱말은 뺌', () {
    expect(howToTokens('내보내기'), containsAll(['내보', '보내', '내기']));
    expect(howToTokens('How do I export the YOLO labels?'), {'export', 'yolo', 'labels'});
  });
}

class _NoLabels implements LabelUseCases {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

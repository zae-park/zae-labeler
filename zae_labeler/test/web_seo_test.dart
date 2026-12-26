// test/web_seo_test.dart
//
// 검색·AI 크롤러가 읽는 web/ 파일이 망가지지 않았는지 확인합니다(JS 없이 읽히는 글, 메타, 구조화 데이터, robots, sitemap).
// 파일을 읽으므로 VM에서만 돕니다.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const site = 'https://zae-labeler.web.app/';

/// Windows에서는 git이 줄바꿈을 CRLF로 바꿔 받을 수 있어 LF로 맞춥니다.
String _read(String p) => File('web/$p').readAsStringSync().replaceAll('\r\n', '\n');
String? _meta(String html, String attr, String key) => RegExp('<meta $attr="${RegExp.escape(key)}" content="([^"]*)"').firstMatch(html)?.group(1);

void main() {
  final html = _read('index.html');

  test('index.html: 언어·제목·설명·대표 주소·공유 미리보기', () {
    expect(html, contains('<html lang="en">'));
    final title = RegExp(r'<title>([^<]+)</title>').firstMatch(html)!.group(1)!;
    expect(title, startsWith('ZAE Labeler'));
    expect(title.length, lessThanOrEqualTo(60));
    final desc = _meta(html, 'name', 'description')!;
    expect(desc.length, inInclusiveRange(70, 160));
    expect(html, contains('<link rel="canonical" href="$site">'));
    expect(_meta(html, 'property', 'og:image'), '${site}og.png');
    expect(File('web/og.png').existsSync(), isTrue);
  });

  test('index.html: JS 없이도 읽히는 소개 글이 있고, 앱이 뜨면 지운다', () {
    expect(html, contains('<div id="intro">'));
    expect(RegExp(r'<h1>ZAE Labeler</h1>').hasMatch(html), isTrue);
    expect(html, contains("'flutter-first-frame'"));
    expect(html, contains('flutter_bootstrap.js'));
  });

  test('index.html: 운영 배포가 GA를 넣을 자리가 있다', () {
    expect('<!-- GOOGLE_ANALYTICS -->'.allMatches(html).length, 1);
  });

  test('index.html: 구조화 데이터(JSON-LD)가 올바르고 검증 안 된 숫자가 없다', () {
    final raw = RegExp(r'<script type="application/ld\+json">(.*?)</script>', dotAll: true).firstMatch(html)!.group(1)!;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    expect(j['@type'], 'WebApplication');
    expect(j['url'], site);
    expect(j['offers']['price'], '0');
    expect(j.containsKey('aggregateRating'), isFalse);
    expect(j.containsKey('interactionStatistic'), isFalse);
  });

  test('robots.txt: 전체 허용 + AI 크롤러 명시 + sitemap 주소', () {
    final r = _read('robots.txt');
    expect(r, contains('User-agent: *\nAllow: /'));
    for (final bot in ['GPTBot', 'OAI-SearchBot', 'ClaudeBot', 'PerplexityBot', 'Google-Extended']) {
      expect(r, contains('User-agent: $bot'));
    }
    expect(r, isNot(contains('Disallow: /\n')));
    expect(r, contains('Sitemap: ${site}sitemap.xml'));
  });

  test('sitemap.xml: 운영 주소만 담는다', () {
    final s = _read('sitemap.xml');
    expect(s, startsWith('<?xml'));
    final locs = [for (final m in RegExp(r'<loc>([^<]+)</loc>').allMatches(s)) m.group(1)!];
    expect(locs, isNotEmpty);
    expect(locs.every((l) => l.startsWith(site)), isTrue);
  });

  test('manifest.json: 앱 이름·설명이 템플릿 기본값이 아니다', () {
    final m = jsonDecode(_read('manifest.json')) as Map<String, dynamic>;
    expect(m['name'], 'ZAE Labeler');
    expect(m['description'], isNot(contains('Flutter project')));
    for (final icon in m['icons'] as List) {
      expect(File('web/${icon['src']}').existsSync(), isTrue, reason: '${icon['src']}');
    }
  });

  test('firebase.json: 개발 사이트는 색인에서 뺀다', () {
    final f = jsonDecode(File('firebase.json').readAsStringSync()) as Map<String, dynamic>;
    final dev = (f['hosting'] as List).cast<Map<String, dynamic>>().firstWhere((h) => h['target'] == 'dev');
    final headers = [for (final h in dev['headers'] as List) ...(h['headers'] as List)];
    expect(headers.any((h) => h['key'] == 'X-Robots-Tag' && (h['value'] as String).contains('noindex')), isTrue);
    final prod = (f['hosting'] as List).cast<Map<String, dynamic>>().firstWhere((h) => h['target'] == 'prod');
    expect(jsonEncode(prod), isNot(contains('noindex')));
  });
}

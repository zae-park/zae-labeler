// test/site_gen_test.dart
//
// tool/gen_site.dart가 만드는 언어별 소개 페이지·sitemap 검사(SEO 2단계).
// 파일을 읽고 쓰므로 VM에서만 돕니다.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/features/locale/domain/app_language.dart';

import '../tool/gen_site.dart';

String? _meta(String html, String attr, String key) => RegExp('<meta $attr="${RegExp.escape(key)}" content="([^"]*)"').firstMatch(html)?.group(1);
String _unesc(String s) => s.replaceAll('&quot;', '"').replaceAll('&lt;', '<').replaceAll('&gt;', '>').replaceAll('&amp;', '&');

void main() {
  late Directory out;
  late Map<String, SiteCopy> copy;
  setUpAll(() {
    out = Directory.systemTemp.createTempSync('site_gen_');
    generateSite(Directory.current, out);
    copy = loadCopy(Directory.current);
  });
  tearDownAll(() => out.deleteSync(recursive: true));

  test('앱 안 사용법 자료(assets/help/how_to.json)가 site/pages와 같다', () {
    final checkedIn = File('assets/help/how_to.json').readAsStringSync().replaceAll('\r\n', '\n'); // Windows 체크아웃은 CRLF
    expect(checkedIn, renderHowTo(loadPages(Directory.current)), reason: 'site/pages를 고쳤으면 dart run tool/gen_how_to.dart');
  });

  test('방문 측정: ID가 없으면 넣지 않고, 운영 ID면 모든 정적 페이지 head에 넣는다', () {
    expect(File('${out.path}/ko/index.html').readAsStringSync(), isNot(contains('googletagmanager')));
    expect(gaSnippet(''), isEmpty);
    expect(gaSnippet("G-1'+x"), isEmpty, reason: '이상한 값은 넣지 않음');
    final ga = Directory.systemTemp.createTempSync('site_ga_');
    addTearDown(() => ga.deleteSync(recursive: true));
    gaTrackingId = 'G-TEST1234';
    addTearDown(() => gaTrackingId = '');
    generateSite(Directory.current, ga);
    final pages = ga.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.html')).toList();
    expect(pages.length, greaterThan(20));
    for (final f in pages) {
      final html = f.readAsStringSync();
      expect(html, contains('gtag/js?id=G-TEST1234'), reason: f.path);
      expect(html.indexOf('googletagmanager'), lessThan(html.indexOf('</head>')), reason: f.path);
    }
  });

  test('사이트 언어 목록 = 앱 언어 목록(순서는 영어 첫 화면 먼저)', () {
    expect({for (final l in siteLanguages) l.code}, {for (final l in appLanguages) l.code});
    for (final l in siteLanguages) {
      final a = appLanguageOf(l.code);
      expect(l.nativeName, a.nativeName, reason: l.code);
      expect(l.countryCode, a.countryCode, reason: l.code);
    }
    expect(siteLanguages.first.code, 'en');
  });

  for (final lang in siteLanguages.where((l) => l.code != 'en')) {
    test('${lang.code}: 제목·설명·대표 주소·언어 대체 링크·앱 열기·구조화 데이터', () {
      final html = File('${out.path}/${lang.code}/index.html').readAsStringSync();
      final c = copy[lang.code]!;
      expect(html, contains('<html lang="${lang.hreflang}">'));
      final title = _unesc(RegExp(r'<title>([^<]+)</title>').firstMatch(html)!.group(1)!);
      expect(title, startsWith('ZAE Labeler'));
      expect(title.runes.length, lessThanOrEqualTo(60));
      final desc = _unesc(_meta(html, 'name', 'description')!);
      expect(desc.runes.length, inInclusiveRange(50, 160));
      expect(html, contains('<link rel="canonical" href="${lang.url}">'));
      // 모든 언어 + x-default가 서로를 가리킴
      for (final other in siteLanguages) {
        expect(html, contains('<link rel="alternate" hreflang="${other.hreflang}" href="${other.url}">'));
      }
      expect(html, contains('hreflang="x-default" href="$siteUrl"'));
      expect(_meta(html, 'property', 'og:locale'), lang.ogLocale);
      expect(html, contains('class="cta" href="/?lang=${lang.code}"'));
      for (final f in c.features) {
        expect(html, contains(esc(f)), reason: '기능 이름 $f');
      }
      for (final f in c.facts) {
        expect(f, contains('ZAE Labeler'), reason: '소개 글은 이름을 담아 혼자 인용돼도 뜻이 통해야 함');
      }
      final ld = RegExp(r'<script type="application/ld\+json">(.*?)</script>', dotAll: true).firstMatch(html)!.group(1)!;
      final j = jsonDecode(ld) as Map<String, dynamic>;
      expect(j['url'], lang.url);
      expect(j['inLanguage'], lang.hreflang);
      expect(j['about']['offers']['price'], '0');
      final body = html.substring(html.indexOf('<body>'));
      expect(body, isNot(contains('{')), reason: 'ICU 자리표시자가 남으면 안 됨');
    });
  }

  test('영어는 첫 화면이 맡고 /en/은 만들지 않는다', () {
    expect(File('${out.path}/en/index.html').existsSync(), isFalse);
  });

  test('sitemap.xml: 모든 언어 주소와 서로의 대체 링크', () {
    final s = File('${out.path}/sitemap.xml').readAsStringSync();
    final locs = [for (final m in RegExp(r'<loc>([^<]+)</loc>').allMatches(s)) m.group(1)!];
    final pages = loadPages(Directory.current);
    expect(locs, [
      for (final l in siteLanguages) l.url,
      for (final p in pages)
        for (final l in p.languages) p.url(l.code),
    ]);
    expect('hreflang="x-default"'.allMatches(s).length, locs.length);
    expect(locs.toSet().length, locs.length, reason: '주소가 겹치면 안 됨');
    expect(s, contains('xmlns:xhtml="http://www.w3.org/1999/xhtml"'));
  });

  test('첫 화면(web/index.html): 같은 언어 대체 링크·언어 바꾸기, 영어 소개 글이 site.json과 같다', () {
    final html = File('web/index.html').readAsStringSync().replaceAll('\r\n', '\n');
    expect(html, contains(hreflangLinks()));
    expect(html, contains(languageNav('en', 'Languages')));
    for (final p in loadPages(Directory.current).where((p) => p.parent == null)) {
      expect(html, contains('<a href="${p.path('en')}">'), reason: '첫 화면에서 ${p.slug} 페이지로 가는 링크');
    }
    final plain = _unesc(html.replaceAll(RegExp(r'</?strong>'), ''));
    for (final f in copy['en']!.facts) {
      expect(plain, contains(f), reason: 'site.json의 영어 소개 글이 첫 화면과 달라짐');
    }
    expect(_unesc(_meta(html, 'name', 'description')!), copy['en']!.description);
    expect(_unesc(RegExp(r'<title>([^<]+)</title>').firstMatch(html)!.group(1)!), copy['en']!.title);
  });

  group('콘텐츠 페이지(site/pages)', () {
    late List<ContentPage> pages;
    setUpAll(() => pages = loadPages(Directory.current));

    test('site/pages의 파일 = contentPageSlugs, 영어는 모두 있고 언어 코드는 사이트 언어', () {
      final files = [
        for (final f in Directory('site/pages').listSync(recursive: true).whereType<File>())
          if (f.path.endsWith('.json')) f.path.replaceAll('\\', '/').split('site/pages/').last.replaceAll('.json', ''),
      ]..sort();
      expect(files, [...contentPageSlugs]..sort());
      for (final p in pages) {
        expect(p.langs.keys.toSet().difference({for (final l in siteLanguages) l.code}), isEmpty, reason: p.slug);
        if (p.parent != null) expect(contentPageSlugs, contains(p.parent), reason: '${p.slug}의 상위 페이지');
      }
    });

    test('언어별 페이지: 제목·설명 길이, 대표 주소, 서로의 대체 링크, 구조화 데이터, 앱 열기', () {
      for (final p in pages) {
        for (final lang in p.languages) {
          final why = '${lang.code}${p.path(lang.code)}';
          final html = File('${out.path}${p.path(lang.code)}index.html').readAsStringSync();
          final c = p.copy(lang.code);
          final title = _unesc(RegExp(r'<title>([^<]+)</title>').firstMatch(html)!.group(1)!);
          expect(title, c['title']);
          expect(title.runes.length, lessThanOrEqualTo(60), reason: why);
          expect(title, contains('ZAE Labeler'), reason: why);
          final desc = _unesc(_meta(html, 'name', 'description')!);
          expect(desc.runes.length, inInclusiveRange(50, 160), reason: why);
          expect(html, contains('<html lang="${lang.hreflang}">'));
          expect(html, contains('<link rel="canonical" href="${p.url(lang.code)}">'), reason: why);
          for (final o in p.languages) {
            expect(html, contains('<link rel="alternate" hreflang="${o.hreflang}" href="${p.url(o.code)}">'), reason: why);
          }
          expect(html, contains('hreflang="x-default" href="${p.url('en')}"'), reason: why);
          expect(html, contains('class="cta" href="/?lang=${lang.code}"'), reason: why);
          expect(html, contains('<a class="home" href="${lang.path}">'), reason: why);
          final body = html.substring(html.indexOf('<body>'));
          expect(body.replaceAll(RegExp(r'<pre>.*?</pre>', dotAll: true), ''), isNot(contains('{')), reason: '$why: 자리표시자가 남으면 안 됨');
          expect(RegExp(r'<h1>').allMatches(body).length, 1, reason: why);
          final ld =
              jsonDecode(RegExp(r'<script type="application/ld\+json">(.*?)</script>', dotAll: true).firstMatch(html)!.group(1)!) as Map<String, dynamic>;
          final graph = (ld['@graph'] as List).cast<Map<String, dynamic>>();
          final crumbs = graph.firstWhere((g) => g['@type'] == 'BreadcrumbList');
          final trail = crumbs['itemListElement'] as List;
          expect(trail.last['item'], p.url(lang.code));
          expect(trail.length, p.parent == null ? 2 : 3, reason: why);
          final steps = c['steps'] as Map<String, dynamic>?;
          if (steps != null) {
            final howTo = graph.firstWhere((g) => g['@type'] == 'HowTo');
            expect((howTo['step'] as List).length, (steps['list'] as List).length, reason: why);
            for (final t in (steps['list'] as List).cast<String>()) {
              expect(body, contains('<li>${esc(t)}</li>'), reason: '$why: 화면 단계와 구조화 데이터가 같아야 함');
            }
          }
          for (final child in pages.where((o) => o.parent == p.slug)) {
            expect(body, contains('<a href="${child.path(child.langs.containsKey(lang.code) ? lang.code : 'en')}">'), reason: '$why → ${child.slug}');
          }
          if (p.parent != null) {
            expect(c['lead'], contains('ZAE Labeler'), reason: '$why: 첫 문단은 이름을 담아야 함');
            expect(c['steps'], isNotNull, reason: '$why: 기능 페이지는 단계 설명');
          }
          if (p.slug == 'faq') {
            final faq = graph.firstWhere((g) => g['@type'] == 'FAQPage');
            final items = (c['items'] as List).cast<Map<String, dynamic>>();
            expect((faq['mainEntity'] as List).length, items.length);
            for (final it in items) {
              expect(body, contains('<h2>${esc(it['q'] as String)}</h2>'), reason: '화면 글과 구조화 데이터가 같아야 함');
              expect(it['a'], contains('ZAE Labeler'), reason: '답은 이름을 담아 혼자 인용돼도 뜻이 통해야 함: ${it['q']}');
            }
          }
        }
      }
    });

    test('번역이 있는 언어는 모두 같은 구성(질문 수·표 크기)', () {
      for (final p in pages) {
        final en = p.copy('en');
        for (final lang in p.languages) {
          final c = p.copy(lang.code);
          expect(c.keys.toSet(), en.keys.toSet(), reason: '${p.slug} ${lang.code}');
          expect((c['items'] as List?)?.length, (en['items'] as List?)?.length, reason: '${p.slug} ${lang.code}');
          final t = c['table'] as Map<String, dynamic>?, te = en['table'] as Map<String, dynamic>?;
          if (te != null) {
            expect((t!['rows'] as List).length, (te['rows'] as List).length);
            for (final r in (t['rows'] as List)) {
              expect((r as List).length, (te['columns'] as List).length, reason: '${p.slug} ${lang.code}: 칸 수');
            }
            expect(t['columns'], te['columns'], reason: '도구 이름 칸은 같아야 함');
          }
        }
      }
    });

    test('소개 페이지 아래 링크: 번역이 있으면 그 언어, 없으면 영어 페이지', () {
      for (final lang in siteLanguages.where((l) => l.code != 'en')) {
        final html = File('${out.path}/${lang.code}/index.html').readAsStringSync();
        for (final p in pages.where((p) => p.parent == null)) {
          final code = p.langs.containsKey(lang.code) ? lang.code : 'en';
          expect(html, contains('<a href="${p.path(code)}"'), reason: '${lang.code} → ${p.slug}');
        }
      }
    });
  });

  group('GEO 마무리: llms.txt·IndexNow', () {
    late List<ContentPage> pages;
    setUpAll(() => pages = loadPages(Directory.current));

    test('llms.txt: 제목·요약·모든 영어 페이지 링크·다른 언어·전문 링크', () {
      final s = File('${out.path}/llms.txt').readAsStringSync();
      expect(s, startsWith('# ZAE Labeler\n\n> ${copy['en']!.description}\n'));
      for (final p in pages) {
        expect(s, contains('](${p.url('en')}): '), reason: p.slug);
      }
      for (final l in siteLanguages.where((l) => l.code != 'en')) {
        expect(s, contains('](${l.url})'), reason: l.code);
      }
      expect(s, contains('${siteUrl}llms-full.txt'));
      final version = appVersion(Directory.current)!;
      expect(version, matches(RegExp(r'^\d+\.\d+\.\d+$')));
      expect(s, contains('Latest version: $version'));
      // 개인정보가 들어갈 자리가 없어야 함(메일 주소 형태 금지)
      expect(RegExp(r'[\w.+-]+@[\w-]+\.[\w.]+').hasMatch(s), isFalse);
    });

    test('llms-full.txt: 페이지마다 제목·출처·본문(FAQ 답, 단계, 예시 코드, 비교표)', () {
      final s = File('${out.path}/llms-full.txt').readAsStringSync();
      for (final p in pages) {
        final c = p.copy('en');
        expect(s, contains('## ${c['h1']}\n\nSource: ${p.url('en')}\n'), reason: p.slug);
        for (final it in (c['items'] as List? ?? const []).cast<Map<String, dynamic>>()) {
          expect(s, contains('### ${it['q']}\n\n${it['a']}'), reason: '${p.slug} FAQ');
        }
        if (c['steps'] case final Map<String, dynamic> st) {
          expect(s, contains('1. ${(st['list'] as List).first}'), reason: '${p.slug} 단계');
        }
      }
      expect(s, contains('```\n{\n  "images"'), reason: 'COCO 예시 코드');
      expect(s, contains('| --- | --- |'), reason: '비교표');
      expect(s, isNot(contains('{checked}')));
      expect(RegExp(r'[\w.+-]+@[\w-]+\.[\w.]+').hasMatch(s), isFalse);
    });

    test('IndexNow: 키 파일과 보낼 본문', () {
      expect(indexNowKey, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(File('${out.path}/$indexNowKey.txt').readAsStringSync(), indexNowKey);
      final urls = sitemapLocs(File('${out.path}/sitemap.xml').readAsStringSync());
      final body = indexNowPayload(urls);
      expect(body['host'], 'zae-labeler.web.app');
      expect(body['keyLocation'], '$siteUrl$indexNowKey.txt');
      expect(body['urlList'], urls);
      expect(urls, hasLength(lessThanOrEqualTo(10000)), reason: 'IndexNow 한 번에 최대 10,000개');
      expect(urls.every((u) => u.startsWith(siteUrl)), isTrue, reason: '같은 호스트만');
    });

    test('robots.txt가 llms.txt를 알림', () {
      expect(File('web/robots.txt').readAsStringSync(), contains('${siteUrl}llms.txt'));
    });
  });
}

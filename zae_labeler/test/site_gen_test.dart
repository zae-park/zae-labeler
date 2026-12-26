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
    expect(locs, [for (final l in siteLanguages) l.url]);
    expect('hreflang="x-default"'.allMatches(s).length, siteLanguages.length);
    expect('<xhtml:link'.allMatches(s).length, siteLanguages.length * (siteLanguages.length + 1));
    expect(s, contains('xmlns:xhtml="http://www.w3.org/1999/xhtml"'));
  });

  test('첫 화면(web/index.html): 같은 언어 대체 링크·언어 바꾸기, 영어 소개 글이 site.json과 같다', () {
    final html = File('web/index.html').readAsStringSync().replaceAll('\r\n', '\n');
    expect(html, contains(hreflangLinks()));
    expect(html, contains(languageNav('en', 'Languages')));
    final plain = _unesc(html.replaceAll(RegExp(r'</?strong>'), ''));
    for (final f in copy['en']!.facts) {
      expect(plain, contains(f), reason: 'site.json의 영어 소개 글이 첫 화면과 달라짐');
    }
    expect(_unesc(_meta(html, 'name', 'description')!), copy['en']!.description);
    expect(_unesc(RegExp(r'<title>([^<]+)</title>').firstMatch(html)!.group(1)!), copy['en']!.title);
  });
}

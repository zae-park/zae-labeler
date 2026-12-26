// tool/gen_site.dart
//
// 검색·AI 크롤러용 언어별 소개 페이지를 만듭니다(SEO 2단계).
//
//   dart run tool/gen_site.dart            # build/web 에 씁니다(flutter build web 다음에 실행)
//   dart run tool/gen_site.dart <출력폴더>
//
// - /ko/ /ja/ /zh/ /es/ /hi/ : JS 없이 읽히는 가벼운 정적 HTML. "앱 열기"는 /?lang=<코드>
// - 영어는 첫 화면(/, web/index.html)이 맡습니다. 따로 /en/을 만들지 않아 같은 글이 두 주소에 생기지 않습니다.
// - sitemap.xml: 모든 언어 주소 + 서로의 언어 대체 링크(hreflang)
//
// 문구: site/site.json(제목·설명·소개 글·버튼) + lib/l10n/<코드>.arb의 splash_* (앱과 같은 기능 이름·한 줄 소개)
import 'dart:convert';
import 'dart:io';

const siteUrl = 'https://zae-labeler.web.app/';

/// 언어 목록(앱의 appLanguages와 같은 순서·이름·나라 코드여야 합니다. 테스트가 확인).
const siteLanguages = <SiteLanguage>[
  SiteLanguage('en', 'English', 'US', 'en', 'en_US'),
  SiteLanguage('ko', '한국어', 'KR', 'ko', 'ko_KR'),
  SiteLanguage('ja', '日本語', 'JP', 'ja', 'ja_JP'),
  SiteLanguage('zh', '简体中文', 'CN', 'zh-Hans', 'zh_CN'),
  SiteLanguage('es', 'Español', 'ES', 'es', 'es_ES'),
  SiteLanguage('hi', 'हिन्दी', 'IN', 'hi', 'hi_IN'),
];

/// 앱 번역에서 가져오는 기능 이름(시작 화면 알약과 같은 순서).
const featureKeys = [
  'splash_featClassify',
  'splash_featBox',
  'splash_featPolygon',
  'splash_featKeypoint',
  'splash_featSeg',
  'splash_featTimeseries',
  'splash_featCollab',
  'splash_featReview',
  'splash_featAgent',
  'splash_featExport',
];

class SiteLanguage {
  final String code, nativeName, countryCode, hreflang, ogLocale;
  const SiteLanguage(this.code, this.nativeName, this.countryCode, this.hreflang, this.ogLocale);

  /// 이 언어 소개 페이지 주소. 영어는 첫 화면.
  String get url => code == 'en' ? siteUrl : '$siteUrl$code/';

  /// 앱을 이 언어로 여는 주소(저장된 언어가 없을 때만 적용).
  String get appUrl => '/?lang=$code';
}

/// 한 언어의 문구.
class SiteCopy {
  final String title, description, tagline, subline, cta, featuresLabel, languagesLabel, openSource;
  final List<String> badges, facts, features;
  SiteCopy({
    required this.title,
    required this.description,
    required this.tagline,
    required this.subline,
    required this.cta,
    required this.featuresLabel,
    required this.languagesLabel,
    required this.openSource,
    required this.badges,
    required this.facts,
    required this.features,
  });
}

/// [root]: 앱 폴더(zae_labeler/). 언어별 문구를 읽어 돌려줍니다.
Map<String, SiteCopy> loadCopy(Directory root) {
  final site = jsonDecode(File('${root.path}/site/site.json').readAsStringSync())['languages'] as Map<String, dynamic>;
  final out = <String, SiteCopy>{};
  for (final lang in siteLanguages) {
    final s = site[lang.code] as Map<String, dynamic>? ?? (throw StateError('site/site.json에 ${lang.code}가 없습니다'));
    final arb = jsonDecode(File('${root.path}/lib/l10n/${lang.code}.arb').readAsStringSync()) as Map<String, dynamic>;
    String a(String k) => arb[k] as String? ?? (throw StateError('${lang.code}.arb에 $k가 없습니다'));
    out[lang.code] = SiteCopy(
      title: s['title'] as String,
      description: s['description'] as String,
      tagline: a('splash_tagline'),
      subline: a('splash_subline'),
      cta: s['cta'] as String,
      featuresLabel: s['featuresLabel'] as String,
      languagesLabel: s['languagesLabel'] as String,
      openSource: s['openSource'] as String,
      badges: (s['badges'] as List).cast<String>(),
      facts: (s['facts'] as List).cast<String>(),
      features: [for (final k in featureKeys) a(k)],
    );
  }
  return out;
}

String esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

/// 모든 페이지 head에 넣는 언어 대체 링크(영어 첫 화면 포함, x-default = 첫 화면).
String hreflangLinks({String indent = '  '}) => [
  for (final l in siteLanguages) '$indent<link rel="alternate" hreflang="${l.hreflang}" href="${l.url}">',
  '$indent<link rel="alternate" hreflang="x-default" href="$siteUrl">',
].join('\n');

/// 언어 바꾸기 링크(크롤러가 다른 언어 페이지를 찾는 길이기도 함).
String languageNav(String current, String label) {
  final items = [
    for (final l in siteLanguages)
      l.code == current
          ? '<li><span aria-current="page">${esc(l.nativeName)} <small>${l.countryCode}</small></span></li>'
          : '<li><a href="${l.code == 'en' ? '/' : '/${l.code}/'}" hreflang="${l.hreflang}" lang="${l.hreflang}">${esc(l.nativeName)} <small>${l.countryCode}</small></a></li>',
  ];
  return '<nav aria-label="${esc(label)}"><ul class="langs">${items.join()}</ul></nav>';
}

String _jsonLd(SiteLanguage lang, SiteCopy c) => const JsonEncoder.withIndent('  ').convert({
  '@context': 'https://schema.org',
  '@type': 'WebPage',
  'name': c.title,
  'url': lang.url,
  'inLanguage': lang.hreflang,
  'description': c.description,
  'about': {
    '@type': 'WebApplication',
    'name': 'ZAE Labeler',
    'url': siteUrl,
    'applicationCategory': 'DeveloperApplication',
    'operatingSystem': 'Web, Windows, Linux',
    'isAccessibleForFree': true,
    'offers': {'@type': 'Offer', 'price': '0', 'priceCurrency': 'USD'},
    'inLanguage': [for (final l in siteLanguages) l.hreflang],
    'featureList': c.features,
  },
});

const _css = '''
    :root { color-scheme: light dark; }
    body { margin: 0; background: #F7F7FB; color: #1C1B1F; font: 16px/1.6 system-ui, -apple-system, "Segoe UI", Roboto, "Noto Sans", sans-serif; }
    html:lang(ko) body { word-break: keep-all; overflow-wrap: anywhere; }
    main { max-width: 680px; margin: 0 auto; padding: 48px 24px 40px; }
    header { text-align: center; }
    header img { width: 96px; height: 96px; border-radius: 24px; box-shadow: 0 8px 24px rgba(79, 70, 229, .18); }
    h1 { font-size: 32px; margin: 18px 0 4px; letter-spacing: -.01em; }
    .tag { font-size: 19px; font-weight: 650; margin: 0 0 6px; }
    .sub { color: #5F5C66; margin: 0 0 18px; }
    .badges, .feats, .langs { list-style: none; padding: 0; display: flex; flex-wrap: wrap; gap: 8px; justify-content: center; }
    .badges li { background: #EEEBFF; color: #3E36B8; border-radius: 999px; padding: 4px 12px; font-size: 14px; font-weight: 600; }
    .cta { display: inline-block; margin: 8px 0 26px; background: #4F46E5; color: #fff; text-decoration: none; font-weight: 700; font-size: 18px; padding: 14px 28px; border-radius: 14px; box-shadow: 0 6px 18px rgba(79, 70, 229, .3); }
    .cta:hover { background: #4338CA; }
    .feats li { background: #fff; border: 1px solid #E4E2EA; border-radius: 999px; padding: 5px 12px; font-size: 14px; }
    section.facts { margin: 26px 0; color: #34313A; }
    section.facts p { margin: 0 0 12px; }
    .langs { margin-top: 28px; }
    .langs a, .langs span { display: inline-block; padding: 4px 10px; border-radius: 8px; font-size: 14px; color: #4F46E5; text-decoration: none; border: 1px solid #E4E2EA; background: #fff; }
    .langs span { color: #1C1B1F; font-weight: 700; border-color: #4F46E5; }
    .langs small { color: #79767F; font-size: 11px; font-weight: 600; }
    footer { margin-top: 26px; text-align: center; font-size: 13px; color: #79767F; }
    footer a { color: #4F46E5; }
    @media (prefers-color-scheme: dark) {
      body { background: #141218; color: #E6E1E5; }
      .sub, section.facts { color: #CAC4D0; }
      .feats li, .langs a, .langs span { background: #1D1B20; border-color: #36343B; }
      .langs span { color: #E6E1E5; border-color: #A5A0FF; }
      .badges li { background: #2A2550; color: #C9C4FF; }
      footer { color: #938F99; }
    }''';

/// 한 언어 소개 페이지 HTML.
String renderPage(SiteLanguage lang, SiteCopy c) {
  final facts = [for (final f in c.facts) '      <p>${esc(f).replaceFirst('ZAE Labeler', '<strong>ZAE Labeler</strong>')}</p>'].join('\n');
  return '''<!DOCTYPE html>
<html lang="${lang.hreflang}">

<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${esc(c.title)}</title>
  <meta name="description" content="${esc(c.description)}">
  <link rel="canonical" href="${lang.url}">
${hreflangLinks()}
  <meta name="theme-color" content="#4F46E5">
  <meta property="og:type" content="website">
  <meta property="og:site_name" content="ZAE Labeler">
  <meta property="og:url" content="${lang.url}">
  <meta property="og:title" content="${esc(c.title)}">
  <meta property="og:description" content="${esc(c.description)}">
  <meta property="og:locale" content="${lang.ogLocale}">
  <meta property="og:image" content="${siteUrl}og.png">
  <meta property="og:image:width" content="1200">
  <meta property="og:image:height" content="630">
  <meta name="twitter:card" content="summary_large_image">
  <link rel="icon" href="/zaevicon.ico">
  <link rel="apple-touch-icon" href="/icons/apple-touch-icon.png">
  <script type="application/ld+json">
${_jsonLd(lang, c)}
  </script>
  <style>$_css
  </style>
</head>

<body>
  <main>
    <header>
      <img src="/icons/Icon-192.png" alt="ZAE Labeler logo" width="96" height="96">
      <h1>ZAE Labeler</h1>
      <p class="tag">${esc(c.tagline)}</p>
      <p class="sub">${esc(c.subline)}</p>
      <ul class="badges">${[for (final b in c.badges) '<li>${esc(b)}</li>'].join()}</ul>
      <a class="cta" href="${lang.appUrl}">${esc(c.cta)} →</a>
      <ul class="feats" aria-label="${esc(c.featuresLabel)}">${[for (final f in c.features) '<li>${esc(f)}</li>'].join()}</ul>
    </header>
    <section class="facts">
$facts
    </section>
    ${languageNav(lang.code, c.languagesLabel)}
    <footer>${esc(c.openSource)} · <a href="https://github.com/zae-park/zae-labeler">GitHub</a></footer>
  </main>
</body>

</html>
''';
}

/// 모든 언어 주소와 서로의 대체 링크를 담은 sitemap.
String renderSitemap() {
  final alts = [
    for (final l in siteLanguages) '    <xhtml:link rel="alternate" hreflang="${l.hreflang}" href="${l.url}"/>',
    '    <xhtml:link rel="alternate" hreflang="x-default" href="$siteUrl"/>',
  ];
  final urls = [
    for (final l in siteLanguages)
      '  <url>\n    <loc>${l.url}</loc>\n${alts.join('\n')}\n    <changefreq>weekly</changefreq>\n    <priority>${l.code == 'en' ? '1.0' : '0.8'}</priority>\n  </url>',
  ];
  return '<?xml version="1.0" encoding="UTF-8"?>\n'
      '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">\n'
      '${urls.join('\n')}\n'
      '</urlset>\n';
}

/// [root](앱 폴더)의 문구로 [out]에 소개 페이지와 sitemap을 씁니다. 쓴 파일 경로(out 기준)를 돌려줍니다.
List<String> generateSite(Directory root, Directory out) {
  final copy = loadCopy(root);
  final written = <String>[];
  void write(String rel, String content) {
    final f = File('${out.path}/$rel');
    f.parent.createSync(recursive: true);
    f.writeAsStringSync(content);
    written.add(rel);
  }

  for (final lang in siteLanguages) {
    if (lang.code == 'en') continue; // 첫 화면(web/index.html)이 맡음
    write('${lang.code}/index.html', renderPage(lang, copy[lang.code]!));
  }
  write('sitemap.xml', renderSitemap());
  return written;
}

void main(List<String> args) {
  final root = Directory.current;
  final out = Directory(args.isNotEmpty ? args.first : 'build/web');
  if (!out.existsSync()) {
    stderr.writeln('출력 폴더가 없습니다: ${out.path} (먼저 flutter build web)');
    exit(1);
  }
  final files = generateSite(root, out);
  stdout.writeln('소개 페이지 ${files.length}개 → ${out.path}: ${files.join(', ')}');
}

// tool/gen_site.dart
//
// 검색·AI 크롤러용 정적 페이지를 만듭니다(SEO 2·3단계).
//
//   dart run tool/gen_site.dart            # build/web 에 씁니다(flutter build web 다음에 실행)
//   dart run tool/gen_site.dart <출력폴더>
//
// - /ko/ /ja/ /zh/ /es/ /hi/ : JS 없이 읽히는 가벼운 정적 소개 HTML. "앱 열기"는 /?lang=<코드>
// - 영어 소개는 첫 화면(/, web/index.html)이 맡습니다. 따로 /en/을 만들지 않아 같은 글이 두 주소에 생기지 않습니다.
// - 콘텐츠 페이지: site/pages/<slug>.json → 영어 /<slug>/, 그 밖의 언어 /<코드>/<slug>/
//   (번역이 있는 언어만 만듭니다. faq는 FAQPage, 모든 콘텐츠 페이지에 BreadcrumbList 구조화 데이터)
// - sitemap.xml: 모든 주소 + 서로의 언어 대체 링크(hreflang)
//
// 문구: site/site.json(제목·설명·소개 글·버튼) + lib/l10n/<코드>.arb의 splash_* (앱과 같은 기능 이름·한 줄 소개)
//       + site/pages/*.json(콘텐츠 페이지)
import 'dart:convert';
import 'dart:io';

const siteUrl = 'https://zae-labeler.web.app/';

/// 방문 측정(GA4) ID. 운영 배포 때만 환경 변수 GA_TRACKING_ID로 넘겨, 앱 첫 화면과 같은 측정 코드를 넣습니다.
/// 비어 있으면(개발·테스트) 넣지 않습니다.
String gaTrackingId = '';

/// GA4 측정 코드. ID가 G-로 시작하는 영문·숫자일 때만 넣습니다.
String gaSnippet(String id) {
  if (!RegExp(r'^G-[A-Z0-9]{4,20}$').hasMatch(id)) return '';
  return "  <script async src=\"https://www.googletagmanager.com/gtag/js?id=$id\"></script>\n"
      "  <script>window.dataLayer=window.dataLayer||[];function gtag(){dataLayer.push(arguments);}gtag('js',new Date());gtag('config','$id');</script>\n";
}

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

/// 콘텐츠 페이지 순서. 위쪽 단계(소개 페이지 아래·상단 링크)와 그 아래 하위 페이지(`features/...`).
/// site/pages의 파일은 모두 여기 있어야 합니다(테스트가 확인).
const contentPageSlugs = [
  'faq',
  'features',
  'formats',
  'compare',
  'features/image-classification',
  'features/bounding-box',
  'features/polygon',
  'features/keypoints',
  'features/segmentation',
  'features/time-series',
  'features/text-spans',
  'features/team-labeling',
  'features/review-approval',
  'features/ai-pre-labeling',
  'formats/coco',
  'formats/yolo',
  'formats/pascal-voc',
  'formats/csv-json',
];

class SiteLanguage {
  final String code, nativeName, countryCode, hreflang, ogLocale;
  const SiteLanguage(this.code, this.nativeName, this.countryCode, this.hreflang, this.ogLocale);

  /// 이 언어 소개 페이지 주소. 영어는 첫 화면.
  String get url => code == 'en' ? siteUrl : '$siteUrl$code/';

  /// 사이트 안 경로.
  String get path => code == 'en' ? '/' : '/$code/';

  /// 앱을 이 언어로 여는 주소(저장된 언어가 없을 때만 적용).
  String get appUrl => '/?lang=$code';
}

/// 한 언어의 문구.
class SiteCopy {
  final String title, description, tagline, subline, cta, featuresLabel, languagesLabel, openSource, loading;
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
    required this.loading,
    required this.badges,
    required this.facts,
    required this.features,
  });
}

/// `site/pages/<slug>.json` 한 개: 언어별 문구(번역이 있는 언어만 페이지를 만듭니다).
class ContentPage {
  final String slug;
  final String? checked;
  final Map<String, Map<String, dynamic>> langs;
  ContentPage(this.slug, this.langs, {this.checked});

  /// 사이트 안 경로. 영어 `/<slug>/`, 그 밖의 언어 `/<코드>/<slug>/`
  String path(String code) => code == 'en' ? '/$slug/' : '/$code/$slug/';
  String url(String code) => '$siteUrl${path(code).substring(1)}';
  Map<String, dynamic> copy(String code) => langs[code]!;
  String nav(String code) => copy(code)['nav'] as String;

  /// 상위 페이지 slug(`features/polygon` → `features`). 위쪽 단계면 null.
  String? get parent => slug.contains('/') ? slug.substring(0, slug.lastIndexOf('/')) : null;

  /// 번역이 있는 언어(사이트 언어 순서).
  List<SiteLanguage> get languages => [
    for (final l in siteLanguages)
      if (langs.containsKey(l.code)) l,
  ];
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
      loading: s['loading'] as String,
      badges: (s['badges'] as List).cast<String>(),
      facts: (s['facts'] as List).cast<String>(),
      features: [for (final k in featureKeys) a(k)],
    );
  }
  return out;
}

/// site/pages의 콘텐츠 페이지를 [contentPageSlugs] 순서로 읽습니다.
List<ContentPage> loadPages(Directory root) {
  final pages = <ContentPage>[];
  for (final slug in contentPageSlugs) {
    final j = jsonDecode(File('${root.path}/site/pages/$slug.json').readAsStringSync()) as Map<String, dynamic>;
    final langs = (j['langs'] as Map<String, dynamic>).map((k, v) => MapEntry(k, v as Map<String, dynamic>));
    if (!langs.containsKey('en')) throw StateError('site/pages/$slug.json에 en이 없습니다');
    pages.add(ContentPage(slug, langs, checked: j['checked'] as String?));
  }
  return pages;
}

String esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

/// 소개 페이지 head에 넣는 언어 대체 링크(영어 첫 화면 포함, x-default = 첫 화면).
String hreflangLinks({String indent = '  '}) => [
  for (final l in siteLanguages) '$indent<link rel="alternate" hreflang="${l.hreflang}" href="${l.url}">',
  '$indent<link rel="alternate" hreflang="x-default" href="$siteUrl">',
].join('\n');

/// 언어 바꾸기 링크(크롤러가 다른 언어 페이지를 찾는 길이기도 함).
/// [hrefs]를 주면 그 언어들만 그 주소로(콘텐츠 페이지), 없으면 모든 언어의 소개 페이지로.
String languageNav(String current, String label, {Map<String, String>? hrefs}) {
  final items = [
    for (final l in siteLanguages)
      if (hrefs == null || hrefs.containsKey(l.code))
        l.code == current
            ? '<li><span aria-current="page">${esc(l.nativeName)} <small>${l.countryCode}</small></span></li>'
            : '<li><a href="${hrefs?[l.code] ?? l.path}" hreflang="${l.hreflang}" lang="${l.hreflang}">${esc(l.nativeName)} <small>${l.countryCode}</small></a></li>',
  ];
  return '<nav aria-label="${esc(label)}"><ul class="langs">${items.join()}</ul></nav>';
}

/// 소개 페이지 아래의 콘텐츠 페이지 링크. 그 언어 번역이 없으면 영어 페이지로.
String pageLinks(String code, List<ContentPage> pages) => [
  for (final p in pages.where((p) => p.parent == null))
    p.langs.containsKey(code)
        ? '<a href="${p.path(code)}">${esc(p.nav(code))}</a>'
        : '<a href="${p.path('en')}" hreflang="en" lang="en">${esc(p.nav('en'))}</a>',
].join(' | ');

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
    'operatingSystem': 'Web, Windows, macOS, Linux',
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
    main.wide { max-width: 960px; padding-top: 20px; }
    header { text-align: center; }
    header img { width: 96px; height: 96px; border-radius: 24px; box-shadow: 0 8px 24px rgba(79, 70, 229, .18); }
    h1 { font-size: 32px; margin: 18px 0 4px; letter-spacing: -.01em; }
    .tag { font-size: 19px; font-weight: 650; margin: 0 0 6px; }
    .sub { color: #5F5C66; margin: 0 0 18px; }
    .badges, .feats, .langs { list-style: none; padding: 0; display: flex; flex-wrap: wrap; gap: 8px; justify-content: center; }
    .badges li { background: #EEEBFF; color: #3E36B8; border-radius: 999px; padding: 4px 12px; font-size: 14px; font-weight: 600; }
    .cta { display: inline-block; margin: 8px 0 26px; background: #6D5DF6; color: #fff; text-decoration: none; font-weight: 700; font-size: 18px; padding: 14px 28px; border-radius: 14px; box-shadow: 0 6px 18px rgba(79, 70, 229, .3); }
    .cta:hover { background: #4338CA; }
    .feats li { background: #fff; border: 1px solid #E4E2EA; border-radius: 999px; padding: 5px 12px; font-size: 14px; }
    section.facts { margin: 26px 0; color: #34313A; }
    section.facts p { margin: 0 0 12px; }
    .langs { margin-top: 28px; }
    .langs a, .langs span { display: inline-block; padding: 4px 10px; border-radius: 8px; font-size: 14px; color: #6D5DF6; text-decoration: none; border: 1px solid #E4E2EA; background: #fff; }
    .langs span { color: #1C1B1F; font-weight: 700; border-color: #6D5DF6; }
    .langs small { color: #79767F; font-size: 11px; font-weight: 600; }
    footer { margin-top: 26px; text-align: center; font-size: 13px; color: #79767F; }
    footer a { color: #6D5DF6; }
    .top { display: flex; align-items: center; gap: 14px; flex-wrap: wrap; font-size: 14px; }
    .top a { color: #6D5DF6; text-decoration: none; }
    .top .home { display: flex; align-items: center; gap: 8px; font-weight: 700; font-size: 16px; color: inherit; margin-right: auto; }
    .top .home img { width: 32px; height: 32px; border-radius: 8px; }
    article h1 { font-size: 30px; line-height: 1.25; margin: 28px 0 8px; }
    article .lead { font-size: 18px; color: #5F5C66; margin: 0 0 24px; }
    article h2 { font-size: 20px; line-height: 1.35; margin: 28px 0 6px; }
    article p { margin: 0 0 12px; }
    .table { overflow-x: auto; margin: 8px 0 20px; }
    table { border-collapse: collapse; width: 100%; min-width: 760px; font-size: 14px; line-height: 1.45; background: #fff; }
    caption { text-align: left; font-weight: 700; padding: 0 0 6px; }
    th, td { border: 1px solid #E4E2EA; padding: 8px 10px; vertical-align: top; text-align: left; }
    thead th { background: #EEEBFF; }
    tbody th { background: #FAFAFD; min-width: 110px; }
    .note { font-size: 13px; color: #79767F; }
    article ol { padding-left: 22px; margin: 0 0 12px; }
    pre { background: #1D1B20; color: #E6E1E5; border-radius: 10px; padding: 12px 14px; overflow-x: auto; font: 13px/1.5 ui-monospace, SFMono-Regular, Menlo, Consolas, monospace; margin: 0 0 16px; }
    article ol li { margin: 0 0 8px; }
    .cards { list-style: none; padding: 0; display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 12px; margin: 8px 0 20px; }
    .cards a { display: block; height: 100%; box-sizing: border-box; background: #fff; border: 1px solid #E4E2EA; border-radius: 14px; padding: 14px 16px; color: inherit; text-decoration: none; }
    .cards a:hover { border-color: #6D5DF6; }
    .cards strong { display: block; color: #6D5DF6; margin-bottom: 4px; }
    .cards span { font-size: 14px; color: #5F5C66; }
    .related { font-size: 14px; margin-top: 24px; }
    .related a { color: #6D5DF6; }
    .top a[aria-current] { font-weight: 700; text-decoration: underline; }
    article .center { text-align: center; margin-top: 28px; }
    figure { margin: 4px 0 24px; }
    figure img { display: block; width: 100%; height: auto; border-radius: 12px; }
    figcaption { font-size: 13px; color: #79767F; text-align: center; margin-top: 6px; }
    @media (prefers-color-scheme: dark) {
      body { background: #141218; color: #E6E1E5; }
      .sub, section.facts, article .lead { color: #CAC4D0; }
      .feats li, .langs a, .langs span { background: #1D1B20; border-color: #36343B; }
      .langs span { color: #E6E1E5; border-color: #A5A0FF; }
      .badges li { background: #2A2550; color: #C9C4FF; }
      footer { color: #938F99; }
      .top a, footer a, .langs a { color: #A5A0FF; }
      table { background: #1D1B20; }
      th, td { border-color: #36343B; }
      thead th { background: #2A2550; }
      tbody th { background: #211F26; }
      .cards a { background: #1D1B20; border-color: #36343B; }
      .cards strong { color: #A5A0FF; }
      .cards span { color: #CAC4D0; }
    }''';

String _head({
  required String lang,
  required String title,
  required String description,
  required String url,
  required String alternates,
  required String ogType,
  required String ogLocale,
  required String jsonLd,
}) =>
    '''<!DOCTYPE html>
<html lang="$lang">

<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${esc(title)}</title>
  <meta name="description" content="${esc(description)}">
  <link rel="canonical" href="$url">
$alternates
  <meta name="theme-color" content="#6D5DF6">
  <meta property="og:type" content="$ogType">
  <meta property="og:site_name" content="ZAE Labeler">
  <meta property="og:url" content="$url">
  <meta property="og:title" content="${esc(title)}">
  <meta property="og:description" content="${esc(description)}">
  <meta property="og:locale" content="$ogLocale">
  <meta property="og:image" content="${siteUrl}og.png">
  <meta property="og:image:width" content="1200">
  <meta property="og:image:height" content="630">
  <meta name="twitter:card" content="summary_large_image">
  <link rel="icon" href="/zaevicon.ico">
  <link rel="apple-touch-icon" href="/icons/apple-touch-icon.png">
  <script type="application/ld+json">
$jsonLd
  </script>
  <style>$_css
  </style>
${gaSnippet(gaTrackingId)}</head>
''';

String _footer(SiteCopy c, [String links = '']) =>
    '<footer>${links.isEmpty ? '' : '$links | '}${esc(c.openSource)} | <a href="https://github.com/zae-park/zae-labeler">GitHub</a></footer>';

/// 한 언어 소개 페이지 HTML.
String renderPage(SiteLanguage lang, SiteCopy c, [List<ContentPage> pages = const []]) {
  final facts = [for (final f in c.facts) '      <p>${esc(f).replaceFirst('ZAE Labeler', '<strong>ZAE Labeler</strong>')}</p>'].join('\n');
  final head = _head(
    lang: lang.hreflang,
    title: c.title,
    description: c.description,
    url: lang.url,
    alternates: hreflangLinks(),
    ogType: 'website',
    ogLocale: lang.ogLocale,
    jsonLd: _jsonLd(lang, c),
  );
  return '''$head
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
    ${_footer(c, pageLinks(lang.code, pages))}
  </main>
</body>

</html>
''';
}

String _pageJsonLd(ContentPage p, SiteLanguage lang, List<ContentPage> pages) {
  final c = p.copy(lang.code);
  final parent = p.parent == null ? null : pages.firstWhere((o) => o.slug == p.parent);
  final steps = c['steps'] as Map<String, dynamic>?;
  final page = <String, dynamic>{
    '@type': p.slug == 'faq' ? 'FAQPage' : 'WebPage',
    'name': c['title'],
    'url': p.url(lang.code),
    'inLanguage': lang.hreflang,
    'description': c['description'],
    'isPartOf': {'@type': 'WebSite', 'name': 'ZAE Labeler', 'url': siteUrl},
    if (p.slug == 'faq')
      'mainEntity': [
        for (final it in (c['items'] as List).cast<Map<String, dynamic>>())
          {
            '@type': 'Question',
            'name': it['q'],
            'acceptedAnswer': {'@type': 'Answer', 'text': it['a']},
          },
      ],
  };
  final trail = [
    ('ZAE Labeler', lang.url),
    if (parent != null)
      (parent.nav(parent.langs.containsKey(lang.code) ? lang.code : 'en'), parent.url(parent.langs.containsKey(lang.code) ? lang.code : 'en')),
    (c['nav'] as String, p.url(lang.code)),
  ];
  final crumbs = {
    '@type': 'BreadcrumbList',
    'itemListElement': [
      for (var i = 0; i < trail.length; i++) {'@type': 'ListItem', 'position': i + 1, 'name': trail[i].$1, 'item': trail[i].$2},
    ],
  };
  final howTo = steps == null
      ? null
      : {
          '@type': 'HowTo',
          'name': steps['h2'],
          'inLanguage': lang.hreflang,
          'tool': {'@type': 'HowToTool', 'name': 'ZAE Labeler'},
          'step': [
            for (final (i, t) in (steps['list'] as List).cast<String>().indexed) {'@type': 'HowToStep', 'position': i + 1, 'text': t},
          ],
        };
  return const JsonEncoder.withIndent('  ').convert({
    '@context': 'https://schema.org',
    '@graph': [page, crumbs, ?howTo],
  });
}

/// 흐름 그림 PNG가 있는 폴더(tool/site_images/site_images_test.dart가 만듦). 배포 때 web/ 그대로 올라갑니다.
const siteImageDir = 'web/site-img';

/// 페이지의 `figure: {image, alt}` → 그 언어 그림(없으면 영어 그림) 한 장
String _figure(Map<String, dynamic> c, String code) {
  final f = c['figure'] as Map<String, dynamic>?;
  if (f == null) return '';
  final image = f['image'] as String;
  final lang = File('$siteImageDir/$image-$code.png').existsSync() ? code : 'en';
  final alt = esc(f['alt'] as String);
  return '      <figure><img src="/site-img/$image-$lang.png" alt="$alt" width="960" height="540" loading="lazy" decoding="async"><figcaption>$alt</figcaption></figure>\n';
}

String _pageBody(ContentPage p, Map<String, dynamic> c, String code, List<ContentPage> pages) {
  final b = StringBuffer();
  b.write(_figure(c, code));
  final children = [
    for (final o in pages)
      if (o.parent == p.slug) o,
  ];
  if (children.isNotEmpty) {
    b.writeln('      <ul class="cards">');
    for (final o in children) {
      final oc = o.langs.containsKey(code) ? code : 'en';
      b.writeln('        <li><a href="${o.path(oc)}"><strong>${esc(o.nav(oc))}</strong><span>${esc(o.copy(oc)['description'] as String)}</span></a></li>');
    }
    b.writeln('      </ul>');
  }
  final steps = c['steps'] as Map<String, dynamic>?;
  if (steps != null) {
    b.writeln('      <h2>${esc(steps['h2'] as String)}</h2>');
    b.writeln('      <ol>');
    for (final t in (steps['list'] as List).cast<String>()) {
      b.writeln('        <li>${esc(t)}</li>');
    }
    b.writeln('      </ol>');
  }
  for (final it in (c['items'] as List? ?? const []).cast<Map<String, dynamic>>()) {
    b.writeln('      <h2>${esc(it['q'] as String)}</h2>');
    b.writeln('      <p>${esc(it['a'] as String)}</p>');
  }
  final t = c['table'] as Map<String, dynamic>?;
  if (t != null) {
    final cols = (t['columns'] as List).cast<String>();
    b.writeln('      <div class="table"><table>');
    b.writeln('        <caption>${esc(t['caption'] as String)}</caption>');
    b.writeln('        <thead><tr>${[for (final col in cols) '<th scope="col">${esc(col)}</th>'].join()}</tr></thead>');
    b.writeln('        <tbody>');
    for (final row in (t['rows'] as List).cast<List>()) {
      final r = row.cast<String>();
      b.writeln('          <tr><th scope="row">${esc(r.first)}</th>${[for (final cell in r.skip(1)) '<td>${esc(cell)}</td>'].join()}</tr>');
    }
    b.writeln('        </tbody>');
    b.writeln('      </table></div>');
  }
  for (final sec in (c['sections'] as List? ?? const []).cast<Map<String, dynamic>>()) {
    b.writeln('      <h2>${esc(sec['h2'] as String)}</h2>');
    for (final para in (sec['paragraphs'] as List).cast<String>()) {
      b.writeln('      <p>${esc(para)}</p>');
    }
    if (sec['code'] case final String code) b.writeln('      <pre><code>${esc(code)}</code></pre>');
  }
  final note = c['note'] as String?;
  if (note != null) b.writeln('      <p class="note">${esc(note.replaceAll('{checked}', p.checked ?? ''))}</p>');
  final siblings = p.parent == null
      ? const <ContentPage>[]
      : [
          for (final o in pages)
            if (o.parent == p.parent && o.slug != p.slug) o,
        ];
  if (siblings.isNotEmpty) {
    final links = [
      for (final o in siblings)
        o.langs.containsKey(code) ? '<a href="${o.path(code)}">${esc(o.nav(code))}</a>' : '<a href="${o.path('en')}" hreflang="en">${esc(o.nav('en'))}</a>',
    ];
    b.writeln('      <p class="related">${links.join(' | ')}</p>');
  }
  return b.toString();
}

/// 콘텐츠 페이지 HTML.
String renderContentPage(ContentPage p, SiteLanguage lang, SiteCopy home, List<ContentPage> pages) {
  final c = p.copy(lang.code);
  final langs = p.languages;
  final alternates = [
    for (final l in langs) '  <link rel="alternate" hreflang="${l.hreflang}" href="${p.url(l.code)}">',
    '  <link rel="alternate" hreflang="x-default" href="${p.url('en')}">',
  ].join('\n');
  final others = [
    for (final o in pages)
      if (o.parent == null && o.langs.containsKey(lang.code))
        o.slug == p.slug
            ? '<a href="${o.path(lang.code)}" aria-current="page">${esc(o.nav(lang.code))}</a>'
            : o.slug == p.parent
            ? '<a href="${o.path(lang.code)}" aria-current="true">${esc(o.nav(lang.code))}</a>'
            : '<a href="${o.path(lang.code)}">${esc(o.nav(lang.code))}</a>',
  ];
  final head = _head(
    lang: lang.hreflang,
    title: c['title'] as String,
    description: c['description'] as String,
    url: p.url(lang.code),
    alternates: alternates,
    ogType: 'article',
    ogLocale: lang.ogLocale,
    jsonLd: _pageJsonLd(p, lang, pages),
  );
  return '''$head
<body>
  <main${c['table'] != null || pages.any((o) => o.parent == p.slug) ? ' class="wide"' : ''}>
    <nav class="top"><a class="home" href="${lang.path}"><img src="/icons/Icon-192.png" alt="" width="32" height="32">ZAE Labeler</a>${others.join()}</nav>
    <article>
      <h1>${esc(c['h1'] as String)}</h1>
      <p class="lead">${esc(c['lead'] as String)}</p>
${_pageBody(p, c, lang.code, pages)}      <p class="center"><a class="cta" href="${lang.appUrl}">${esc(home.cta)} →</a></p>
    </article>
    ${languageNav(lang.code, home.languagesLabel, hrefs: {for (final l in langs) l.code: p.path(l.code)})}
    ${_footer(home)}
  </main>
</body>

</html>
''';
}

String _sitemapUrl(String loc, List<(String, String)> alternates, String xDefault, String priority) {
  final alts = [
    for (final (hreflang, href) in alternates) '    <xhtml:link rel="alternate" hreflang="$hreflang" href="$href"/>',
    '    <xhtml:link rel="alternate" hreflang="x-default" href="$xDefault"/>',
  ];
  return '  <url>\n    <loc>$loc</loc>\n${alts.join('\n')}\n    <changefreq>weekly</changefreq>\n    <priority>$priority</priority>\n  </url>';
}

/// 모든 주소(소개·콘텐츠 페이지)와 서로의 언어 대체 링크를 담은 sitemap.
String renderSitemap([List<ContentPage> pages = const []]) {
  final home = [for (final l in siteLanguages) (l.hreflang, l.url)];
  final urls = [
    for (final l in siteLanguages) _sitemapUrl(l.url, home, siteUrl, l.code == 'en' ? '1.0' : '0.8'),
    for (final p in pages)
      for (final l in p.languages) _sitemapUrl(p.url(l.code), [for (final o in p.languages) (o.hreflang, p.url(o.code))], p.url('en'), '0.7'),
  ];
  return '<?xml version="1.0" encoding="UTF-8"?>\n'
      '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">\n'
      '${urls.join('\n')}\n'
      '</urlset>\n';
}

/// [root](앱 폴더)의 문구로 [out]에 페이지와 sitemap을 씁니다. 쓴 파일 경로(out 기준)를 돌려줍니다.
/// IndexNow 키. 공개되는 값이며 `/<키>.txt`로 함께 올라가 사이트 소유를 증명합니다.
const indexNowKey = 'c5d321abd7d972c7fe0e509c919d3ba2';

/// IndexNow에 보낼 본문(바뀐 주소 목록). 받은 검색엔진(Bing·Naver 등)이 서로 공유합니다.
Map<String, Object> indexNowPayload(List<String> urls) => {
  'host': Uri.parse(siteUrl).host,
  'key': indexNowKey,
  'keyLocation': '$siteUrl$indexNowKey.txt',
  'urlList': urls,
};

/// sitemap.xml의 `<loc>` 주소들.
List<String> sitemapLocs(String xml) => [for (final m in RegExp(r'<loc>([^<]+)</loc>').allMatches(xml)) m.group(1)!];

String _mdCell(String s) => s.replaceAll('|', r'\|').replaceAll('\n', ' ');

/// llms.txt(https://llmstxt.org): AI가 읽기 좋은 사이트 요약과 페이지 목록(영어).
String renderLlms(SiteCopy en, List<ContentPage> pages, {String? version}) {
  final b = StringBuffer()
    ..writeln('# ZAE Labeler')
    ..writeln()
    ..writeln('> ${en.description}')
    ..writeln();
  for (final f in en.facts) {
    b
      ..writeln(f)
      ..writeln();
  }
  b
    ..writeln('- App: $siteUrl')
    ..writeln('- Source code (MIT license): https://github.com/zae-park/zae-labeler')
    ..writeln('- Desktop builds: https://github.com/zae-park/zae-labeler/releases');
  if (version != null) b.writeln('- Latest version: $version');
  b
    ..writeln('- Full text of the pages below: ${siteUrl}llms-full.txt')
    ..writeln();
  for (final top in pages.where((p) => p.parent == null)) {
    b
      ..writeln('## ${top.nav('en')}')
      ..writeln()
      ..writeln('- [${top.copy('en')['h1']}](${top.url('en')}): ${top.copy('en')['description']}');
    for (final child in pages.where((p) => p.parent == top.slug)) {
      b.writeln('- [${child.copy('en')['h1']}](${child.url('en')}): ${child.copy('en')['description']}');
    }
    b.writeln();
  }
  b
    ..writeln('## Other languages')
    ..writeln();
  for (final l in siteLanguages.where((l) => l.code != 'en')) {
    b.writeln('- [${l.nativeName}](${l.url})');
  }
  return b.toString();
}

/// llms-full.txt: 모든 콘텐츠 페이지의 영어 본문을 마크다운 한 파일로.
String renderLlmsFull(SiteCopy en, List<ContentPage> pages, {String? version}) {
  final b = StringBuffer()
    ..writeln('# ZAE Labeler')
    ..writeln()
    ..writeln('> ${en.description}')
    ..writeln();
  for (final f in en.facts) {
    b
      ..writeln(f)
      ..writeln();
  }
  b.writeln('App: $siteUrl | Source code (MIT): https://github.com/zae-park/zae-labeler${version == null ? '' : ' | Latest version: $version'}');
  for (final p in pages) {
    final c = p.copy('en');
    b
      ..writeln()
      ..writeln('---')
      ..writeln()
      ..writeln('## ${c['h1']}')
      ..writeln()
      ..writeln('Source: ${p.url('en')}')
      ..writeln()
      ..writeln(c['lead']);
    if (c['steps'] case final Map<String, dynamic> st) {
      b
        ..writeln()
        ..writeln('### ${st['h2']}')
        ..writeln();
      final list = (st['list'] as List).cast<String>();
      for (var i = 0; i < list.length; i++) {
        b.writeln('${i + 1}. ${list[i]}');
      }
    }
    for (final sec in (c['sections'] as List? ?? const []).cast<Map<String, dynamic>>()) {
      b
        ..writeln()
        ..writeln('### ${sec['h2']}');
      for (final para in (sec['paragraphs'] as List).cast<String>()) {
        b
          ..writeln()
          ..writeln(para);
      }
      if (sec['code'] case final String code) {
        b
          ..writeln()
          ..writeln('```')
          ..writeln(code)
          ..writeln('```');
      }
    }
    if (c['table'] case final Map<String, dynamic> t) {
      final cols = (t['columns'] as List).cast<String>();
      b
        ..writeln()
        ..writeln('### ${t['caption']}')
        ..writeln()
        ..writeln('| ${cols.map(_mdCell).join(' | ')} |')
        ..writeln('|${' --- |' * cols.length}');
      for (final row in (t['rows'] as List).cast<List>()) {
        b.writeln('| ${row.cast<String>().map(_mdCell).join(' | ')} |');
      }
    }
    for (final it in (c['items'] as List? ?? const []).cast<Map<String, dynamic>>()) {
      b
        ..writeln()
        ..writeln('### ${it['q']}')
        ..writeln()
        ..writeln(it['a']);
    }
    if (c['note'] case final String note) {
      b
        ..writeln()
        ..writeln(note.replaceAll('{checked}', p.checked ?? ''));
    }
  }
  return b.toString();
}

/// pubspec.yaml의 버전(빌드 번호 제외).
String? appVersion(Directory root) {
  final f = File('${root.path}/pubspec.yaml');
  if (!f.existsSync()) return null;
  return RegExp(r'^version:\s*([0-9][^+\s]*)', multiLine: true).firstMatch(f.readAsStringSync())?.group(1);
}

List<String> generateSite(Directory root, Directory out) {
  final copy = loadCopy(root);
  final pages = loadPages(root);
  final written = <String>[];
  void write(String rel, String content) {
    final f = File('${out.path}/$rel');
    f.parent.createSync(recursive: true);
    f.writeAsStringSync(content);
    written.add(rel);
  }

  for (final lang in siteLanguages) {
    if (lang.code == 'en') continue; // 첫 화면(web/index.html)이 맡음
    write('${lang.code}/index.html', renderPage(lang, copy[lang.code]!, pages));
  }
  for (final p in pages) {
    for (final lang in p.languages) {
      write('${p.path(lang.code).substring(1)}index.html', renderContentPage(p, lang, copy[lang.code]!, pages));
    }
  }
  write('sitemap.xml', renderSitemap(pages));
  final version = appVersion(root);
  write('llms.txt', renderLlms(copy['en']!, pages, version: version));
  write('llms-full.txt', renderLlmsFull(copy['en']!, pages, version: version));
  write('$indexNowKey.txt', indexNowKey);
  return written;
}

/// 앱 안 "AI에게 묻기"·PC 에이전트의 사용법 검색(how_to)용 자료: 페이지를 단락 단위로 펼칩니다.
/// `dart run tool/gen_how_to.dart`가 assets/help/how_to.json으로 씁니다(테스트가 최신인지 확인).
String renderHowTo(List<ContentPage> pages) {
  final docs = <Map<String, String>>[];
  for (final p in pages) {
    for (final MapEntry(key: code, value: c) in p.langs.entries) {
      void add(String heading, String text) {
        if (text.trim().isEmpty) return;
        docs.add({'slug': p.slug, 'lang': code, 'url': p.url(code), 'title': c['h1'] as String, 'heading': heading, 'text': text.trim()});
      }

      add(c['h1'] as String, c['lead'] as String? ?? '');
      if (c['steps'] case {'h2': final String h, 'list': final List list}) {
        add(h, [for (final (i, t) in list.cast<String>().indexed) '${i + 1}. $t'].join('\n'));
      }
      for (final it in (c['items'] as List? ?? const []).cast<Map<String, dynamic>>()) {
        add(it['q'] as String, it['a'] as String);
      }
      for (final sec in (c['sections'] as List? ?? const []).cast<Map<String, dynamic>>()) {
        add(sec['h2'] as String, (sec['paragraphs'] as List? ?? const []).cast<String>().join('\n'));
      }
    }
  }
  return '${const JsonEncoder.withIndent(null).convert({'version': 1, 'docs': docs})}\n';
}

/// 첫 화면(web/index.html)의 로딩 소개를 사용자 언어로 바꾸는 스크립트(표시 사이 자리에 들어감).
/// 언어는 앱과 같은 순서: 저장된 언어 → 주소의 ?lang= → 브라우저 언어 → 영어(그대로 둠).
const introStart = '<!-- intro-i18n: dart run tool/gen_site.dart --intro 로 만듭니다 -->';
const introEnd = '<!-- /intro-i18n -->';

String introI18nScript(Map<String, SiteCopy> copy) {
  final dict = {
    for (final l in siteLanguages)
      if (l.code != 'en')
        l.code: {'h': l.hreflang, 't': copy[l.code]!.tagline, 's': copy[l.code]!.subline, 'l': copy[l.code]!.loading, 'f': copy[l.code]!.features},
  };
  final codes = [for (final l in siteLanguages) l.code];
  return '$introStart\n${_introJs.replaceAll('__T__', jsonEncode(dict)).replaceAll('__OK__', jsonEncode(codes))}  $introEnd';
}

const _introJs = r'''  <script>
    (function () {
      var T = __T__;
      var ok = __OK__;
      function pick() {
        try { var s = localStorage.getItem('flutter.user_locale'); if (s) { s = s.replace(/"/g, ''); if (ok.indexOf(s) >= 0) return s; } } catch (e) {}
        var q = /[?&]lang=([a-zA-Z]+)/.exec(location.search); if (q && ok.indexOf(q[1].toLowerCase()) >= 0) return q[1].toLowerCase();
        var ls = navigator.languages && navigator.languages.length ? navigator.languages : [navigator.language || 'en'];
        var c = String(ls[0]).toLowerCase().split('-')[0]; return ok.indexOf(c) >= 0 ? c : 'en';
      }
      var t = T[pick()]; if (!t) return;
      var root = document.getElementById('intro'); if (!root) return;
      document.documentElement.lang = t.h;
      root.querySelector('.tag').textContent = t.t;
      root.querySelector('.sub').textContent = t.s;
      root.querySelector('.loading').lastChild.textContent = t.l;
      var li = root.querySelectorAll('ul[aria-label="Features"] li');
      for (var i = 0; i < li.length && i < t.f.length; i++) li[i].textContent = t.f[i];
      var fx = root.querySelector('.facts'); if (fx) fx.hidden = true;
      var en = root.querySelector('.langs span'), cur = root.querySelector('.langs a[hreflang="' + t.h + '"]');
      if (en && cur) { en.removeAttribute('aria-current'); en.style.fontWeight = '400'; en.style.borderColor = '#E4E2EA'; cur.setAttribute('aria-current', 'page'); cur.style.fontWeight = '700'; cur.style.borderColor = '#6D5DF6'; }
    })();
  </script>
''';

/// web/index.html의 표시 사이를 [introI18nScript]로 바꿉니다.
String withIntroScript(String html, Map<String, SiteCopy> copy) {
  final a = html.indexOf(introStart), b = html.indexOf(introEnd);
  if (a < 0 || b < a) throw StateError('web/index.html에 intro-i18n 표시가 없습니다');
  return html.replaceRange(a, b + introEnd.length, introI18nScript(copy));
}

void main(List<String> args) {
  if (args.contains('--intro')) {
    final f = File('web/index.html');
    f.writeAsStringSync(withIntroScript(f.readAsStringSync(), loadCopy(Directory.current)));
    stdout.writeln('web/index.html 로딩 소개 번역을 새로 썼습니다');
    return;
  }
  gaTrackingId = (Platform.environment['GA_TRACKING_ID'] ?? '').trim();
  final root = Directory.current;
  final out = Directory(args.isNotEmpty ? args.first : 'build/web');
  if (!out.existsSync()) {
    stderr.writeln('출력 폴더가 없습니다: ${out.path} (먼저 flutter build web)');
    exit(1);
  }
  final files = generateSite(root, out);
  stdout.writeln('페이지 ${files.length}개 → ${out.path}: ${files.join(', ')}');
}

// lib/src/features/agent/domain/how_to.dart
//
// 사용법 검색(how_to): 소개 사이트의 FAQ·기능·형식 글(assets/help/how_to.json)을 단락 단위로 찾습니다.
// 서버 없이 앱 안에서 찾습니다. 띄어쓰기가 없는 한·중·일 문장도 맞도록 두 글자 묶음으로도 비교합니다.
import 'dart:convert';

class HowToDoc {
  final String slug;
  final String lang;
  final String url;
  final String title;
  final String heading;
  final String text;

  const HowToDoc({required this.slug, required this.lang, required this.url, required this.title, required this.heading, required this.text});

  factory HowToDoc.fromJson(Map<String, dynamic> j) =>
      HowToDoc(slug: '${j['slug']}', lang: '${j['lang']}', url: '${j['url']}', title: '${j['title']}', heading: '${j['heading']}', text: '${j['text']}');

  Map<String, dynamic> toJson() => {'page': title, 'heading': heading, 'text': text, 'url': url};
}

final _latin = RegExp(r'[a-z0-9]+');
final _cjk = RegExp(r'[\u3040-\u30ff\u3400-\u9fff\uac00-\ud7af]+');
final _word = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);

/// 흔해서 순위에 도움이 안 되는 말(영어)
const _stop = {'the', 'and', 'for', 'how', 'can', 'what', 'does', 'with', 'zae', 'labeler', 'you', 'your', 'are', 'is', 'do', 'to', 'in', 'of', 'a', 'my', 'i'};

/// 검색 단위: 영문·숫자 낱말, 그 밖의 문자 낱말, 한·중·일 글자는 두 글자 묶음.
Set<String> howToTokens(String s) {
  final lower = s.toLowerCase();
  final out = <String>{};
  for (final m in _latin.allMatches(lower)) {
    final w = m.group(0)!;
    if (w.length >= 2 && !_stop.contains(w)) out.add(w);
  }
  for (final m in _word.allMatches(lower)) {
    final w = m.group(0)!;
    if (_latin.hasMatch(w) || _cjk.hasMatch(w)) continue;
    if (w.length >= 2) out.add(w);
  }
  for (final m in _cjk.allMatches(lower)) {
    final run = m.group(0)!;
    if (run.length == 1) continue;
    for (var i = 0; i + 1 < run.length; i++) {
      out.add(run.substring(i, i + 2));
    }
  }
  return out;
}

class HowToIndex {
  final List<HowToDoc> docs;
  final List<(String, String, String)> _lowered;

  HowToIndex(this.docs) : _lowered = [for (final d in docs) (d.slug, '${d.title} ${d.heading}'.toLowerCase(), d.text.toLowerCase())];

  factory HowToIndex.fromJson(String source) {
    final j = jsonDecode(source) as Map<String, dynamic>;
    return HowToIndex([for (final d in (j['docs'] as List).cast<Map<String, dynamic>>()) HowToDoc.fromJson(d)]);
  }

  Set<String> get languages => {for (final d in docs) d.lang};

  /// [lang] 글에서 [query]와 가장 잘 맞는 단락. 맞는 것이 없으면 영어 글에서 찾습니다.
  List<HowToDoc> search(String query, {String lang = 'en', int limit = 3}) {
    final tokens = howToTokens(query);
    if (tokens.isEmpty) return const [];
    final code = languages.contains(lang) ? lang : 'en';
    var hits = _search(tokens, code, limit);
    if (hits.isEmpty && code != 'en') hits = _search(tokens, 'en', limit);
    return hits;
  }

  List<HowToDoc> _search(Set<String> tokens, String lang, int limit) {
    final scored = <(double, int)>[];
    for (final (i, d) in docs.indexed) {
      if (d.lang != lang) continue;
      final (slug, head, text) = _lowered[i];
      var score = 0.0;
      var matched = 0;
      for (final t in tokens) {
        final inHead = head.contains(t), inText = text.contains(t);
        if (inHead) score += 3;
        if (inText) score += 1;
        // 그 주제의 페이지(formats/yolo 등)를 위로
        if (t.length >= 3 && slug.contains(t)) score += 2;
        if (inHead || inText) matched++;
      }
      if (matched == 0) continue;
      // 질문 낱말을 많이 덮을수록 위로
      score *= matched / tokens.length;
      scored.add((score, i));
    }
    scored.sort((a, b) => b.$1 != a.$1 ? b.$1.compareTo(a.$1) : a.$2.compareTo(b.$2));
    return [for (final s in scored.take(limit)) docs[s.$2]];
  }
}

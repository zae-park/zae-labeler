// test/l10n_completeness_test.dart
//
// 모든 언어 파일이 영어(기준)와 같은 문구를 빠짐없이 갖고, 자리표시자({name} 등)를 그대로 쓰는지 확인합니다.
// en.arb에 키를 더하면 ko·ja·zh·es·hi.arb에도 번역을 넣어야 이 테스트가 통과합니다.
// 파일을 읽으므로 VM에서만 돕니다.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _arb(String lang) => jsonDecode(File('lib/l10n/$lang.arb').readAsStringSync()) as Map<String, dynamic>;

/// 문구가 쓰는 자리표시자 이름들(ICU plural 안의 것 포함).
Set<String> _placeholders(String s) => {for (final m in RegExp(r'\{([A-Za-z_]\w*)[,}]').allMatches(s)) m.group(1)!};

void main() {
  final en = _arb('en');
  final keys = [
    for (final k in en.keys)
      if (!k.startsWith('@')) k,
  ];

  for (final lang in const ['ko', 'ja', 'zh', 'es', 'hi']) {
    test('$lang.arb: 모든 문구가 있고 자리표시자가 같다', () {
      final t = _arb(lang);
      expect(t['@@locale'], lang);
      final missing = [
        for (final k in keys)
          if (t[k] is! String || (t[k] as String).trim().isEmpty) k,
      ];
      expect(missing, isEmpty, reason: '$lang에 빠진 문구');
      final extra = [
        for (final k in t.keys)
          if (!k.startsWith('@') && !en.containsKey(k)) k,
      ];
      expect(extra, isEmpty, reason: '$lang에만 있는 문구');
      final mismatched = [
        for (final k in keys)
          if (!_sameSet(_placeholders(t[k] as String), _placeholders(en[k] as String))) k,
      ];
      expect(mismatched, isEmpty, reason: '$lang에서 자리표시자가 다른 문구');
    });
  }
}

bool _sameSet(Set<String> a, Set<String> b) => a.length == b.length && a.containsAll(b);

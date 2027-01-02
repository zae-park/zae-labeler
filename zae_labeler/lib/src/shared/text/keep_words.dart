// lib/src/shared/text/keep_words.dart
//
// 한글 줄바꿈을 글자가 아니라 단어(띄어쓰기) 단위로.
// Flutter는 한글을 글자마다 줄바꿈할 수 있는 것으로 보기 때문에 "가져|오세요"처럼 단어 중간에서 끊깁니다.
// 단어 안 글자 사이에 보이지 않는 WORD JOINER(U+2060)를 넣어 그 자리에서는 끊기지 않게 합니다.

const _wj = 0x2060;

bool _isHangul(int c) => (c >= 0xAC00 && c <= 0xD7A3) || (c >= 0x1100 && c <= 0x11FF) || (c >= 0x3130 && c <= 0x318F);

bool _isSpace(int c) => c == 0x20 || c == 0x0A || c == 0x09 || c == 0x0D || c == 0x3000;

/// 뒤에서 줄바꿈해도 자연스러운 글자(가운뎃점·슬래시·쉼표·대시)
const _breakAfter = {0x00B7, 0x002F, 0x002C, 0x2014, 0x2013, 0x30FB, 0x2192};

final _hangul = RegExp('[\u1100-\u11FF\u3130-\u318F\uAC00-\uD7A3]');

/// 한글이 붙은 단어 안에서는 줄을 바꾸지 않게 합니다. 한글이 없으면 그대로 돌려줍니다.
/// 이미 처리한 값이 끼어 있어도(번역 문장에 번역된 이름을 넣은 경우) 나머지 부분을 마저 처리하고, 같은 자리에 두 번 넣지 않습니다.
String keepWords(String s) {
  if (!_hangul.hasMatch(s)) return s;
  final b = StringBuffer();
  int? prev;
  for (final c in s.runes) {
    if (prev != null &&
        prev != _wj &&
        c != _wj &&
        !_isSpace(prev) &&
        !_isSpace(c) &&
        (_isHangul(prev) || _isHangul(c)) &&
        !_breakAfter.contains(prev) &&
        c != 0x28) {
      b.writeCharCode(_wj);
    }
    b.writeCharCode(c);
    prev = c;
  }
  return b.toString();
}

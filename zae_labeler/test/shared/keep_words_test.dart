// test/shared/keep_words_test.dart
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/shared/text/keep_words.dart';
import 'package:zae_labeler/src/shared/text/keep_words_l10n.dart';

const wj = '\u2060';

void main() {
  group('keepWords', () {
    test('한글 단어 안에만 WORD JOINER를 넣고 띄어쓰기는 그대로', () {
      expect(keepWords('가져오세요 지금'), '가$wj져$wj오$wj세$wj요 지$wj금');
      expect(keepWords('가져오세요 지금').replaceAll(wj, ''), '가져오세요 지금', reason: '보이는 글자는 같음');
    });

    test('한글이 없으면 그대로, 이미 처리된 문자열도 그대로', () {
      expect(keepWords('COCO JSON'), 'COCO JSON');
      final once = keepWords('라벨 내보내기');
      expect(keepWords(once), once);
      // 번역된 이름(이미 처리됨)을 넣은 문장도 나머지를 마저 처리
      final mixed = '${keepWords('항목 분류')} 라벨링이 처음이라면 사용법';
      expect(keepWords(mixed), keepWords('항목 분류 라벨링이 처음이라면 사용법'));
    });

    test('한글과 붙은 영문·숫자·문장부호도 한 단어로', () {
      expect(keepWords('ZIP을'), 'ZIP$wj을', reason: '영문끼리는 원래 안 끊기므로 한글 경계에만');
      expect(keepWords('3개.'), '3$wj개$wj.');
    });

    test('가운뎃점·슬래시·쉼표 뒤와 여는 괄호 앞에서는 끊을 수 있다', () {
      expect(keepWords('이미지·시계열'), '이$wj미$wj지$wj·시$wj계$wj열');
      expect(keepWords('파일(이미지)'), '파$wj일($wj이$wj미$wj지$wj)', reason: '괄호 앞에서만 끊김');
    });
  });

  group('KeepWordsLocalizations.delegate', () {
    test('한국어만 감싸고 영어는 원래 문자열', () async {
      final ko = await KeepWordsLocalizations.delegate.load(const Locale('ko'));
      final en = await KeepWordsLocalizations.delegate.load(const Locale('en'));
      expect(ko.export_title.contains(wj), isTrue);
      expect(ko.export_title.replaceAll(wj, ''), '라벨 내보내기');
      expect(en.export_title, 'Export labels');
      expect(ko.export_previewMoreFiles(3).replaceAll(wj, ''), '외 3개 파일', reason: '자리표시자 메서드도 감쌈');
    });
  });
}

// test/shared/ui/country_flag_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/features/locale/locale.dart';
import 'package:zae_labeler/src/shared/ui/widgets/country_flag.dart';
import 'package:zae_labeler/src/shared/ui/widgets/font_warmup.dart';

void main() {
  testWidgets('국기: 지원 언어의 나라 국기를 3:2로 예외 없이 그리고, 모르는 코드는 코드 글자로', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Wrap(children: [for (final l in appLanguages) CountryFlag(l.countryCode, width: 30), const CountryFlag('FR', width: 30)])),
      ),
    );
    for (final l in appLanguages) {
      final f = find.byKey(ValueKey('flag-${l.countryCode}'));
      expect(f, findsOneWidget);
      expect(tester.getSize(f), const Size(30, 20));
    }
    expect(find.text('FR'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('언어 목록: 코드가 겹치지 않고, 모르는 코드는 영어로', () {
    expect({for (final l in appLanguages) l.code}.length, appLanguages.length);
    expect(appLanguageOf('ja').nativeName, '日本語');
    expect(appLanguageOf('xx').code, 'en');
  });

  testWidgets('글꼴 미리 받기: 화면에는 아무것도 보이지 않고 아래 화면은 그대로', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: FontWarmup(enabled: true, child: Scaffold(body: Text('본문'))),
      ),
    );
    expect(find.text('본문'), findsOneWidget);
    expect(find.text(FontWarmup.sample, skipOffstage: false), findsNWidgets(2));
    expect(find.text(FontWarmup.sample), findsNothing);
  });
}

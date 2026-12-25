// test/shared/app_guides_test.dart
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/models/label/label_taxonomy.dart';
import 'package:zae_labeler/src/features/cloud/presentation/collab_guide.dart';
import 'package:zae_labeler/src/features/label/presentation/widgets/guide/labeling_guide.dart';
import 'package:zae_labeler/src/features/project/presentation/widgets/project_guide.dart';
import 'package:zae_labeler/src/features/review/presentation/review_guide.dart';
import 'package:zae_labeler/src/shared/ui/guide/guide_dialog.dart';

typedef _Steps = List<GuideStep> Function(AppLocalizations l);

Future<void> _pump(WidgetTester tester, _Steps steps, {required bool touch, required Locale locale, Size size = const Size(1000, 800)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => GuideDialog(steps: steps(AppLocalizations.of(context)!), touch: touch),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  final guides = <String, _Steps>{'project': projectGuideSteps, 'review': reviewGuideSteps, 'collab': collabGuideSteps};

  for (final MapEntry(key: name, value: steps) in guides.entries) {
    for (final touch in [true, false]) {
      testWidgets('$name 안내: 모든 단계를 넘기며 그림이 예외 없이 그려진다 (${touch ? '터치·휴대폰' : '마우스·데스크톱'})', (tester) async {
        final locale = touch ? const Locale('ko') : const Locale('en');
        await _pump(tester, steps, touch: touch, locale: locale, size: touch ? const Size(360, 740) : const Size(1000, 800));
        final l = await AppLocalizations.delegate.load(locale);
        final list = steps(l);
        for (var i = 0; i < list.length; i++) {
          expect(find.text(list[i].title), findsOneWidget, reason: '$name ${i + 1}');
          final body = !touch && list[i].bodyDesktop != null ? list[i].bodyDesktop! : list[i].body;
          expect(find.text(body), findsOneWidget);
          for (var k = 0; k < 8; k++) {
            await tester.pump(const Duration(milliseconds: 400));
          }
          if (i < list.length - 1) {
            await tester.tap(find.byKey(const Key('guide-next')));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
          }
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  // 새로 넣은 언어: 글이 길거나(스페인어·힌디어) 글꼴이 달라도(일본어·중국어) 안내 창이 넘치지 않는지.
  final all = <String, _Steps>{...guides, 'box': (l) => guideStepsFor(LabelKind.box, l), 'mask': (l) => guideStepsFor(LabelKind.mask, l)};
  for (final lang in const ['ja', 'zh', 'es', 'hi']) {
    for (final touch in [true, false]) {
      testWidgets('$lang: 모든 안내가 ${touch ? '휴대폰' : '데스크톱'}에서 넘치지 않는다', (tester) async {
        final locale = Locale(lang);
        final l = await AppLocalizations.delegate.load(locale);
        for (final MapEntry(key: name, value: steps) in all.entries) {
          await _pump(tester, steps, touch: touch, locale: locale, size: touch ? const Size(360, 640) : const Size(1000, 800));
          final list = steps(l);
          for (var i = 0; i < list.length; i++) {
            expect(find.text(list[i].title), findsOneWidget, reason: '$lang $name ${i + 1}');
            await tester.pump(const Duration(milliseconds: 600));
            if (i < list.length - 1) {
              await tester.tap(find.byKey(const Key('guide-next')));
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 400));
            }
          }
          expect(tester.takeException(), isNull, reason: '$lang $name');
        }
      });
    }
  }
}

// test/features/label/labeling_guide_test.dart
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/models/label/label_taxonomy.dart';
import 'package:zae_labeler/src/features/label/presentation/widgets/guide/labeling_guide.dart';
import 'package:zae_labeler/src/shared/ui/guide/guide_dialog.dart';

Future<void> _pump(WidgetTester tester, LabelKind kind, {required bool touch, Size size = const Size(1000, 800)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ko'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => GuideDialog(steps: guideStepsFor(kind, AppLocalizations.of(context)!), touch: touch),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('모든 종류: 단계를 끝까지 넘기며 그림이 예외 없이 그려진다(휴대폰 폭, 터치)', (tester) async {
    for (final kind in LabelKind.values) {
      await _pump(tester, kind, touch: true, size: const Size(360, 740));
      final l = await AppLocalizations.delegate.load(const Locale('ko'));
      final steps = guideStepsFor(kind, l);
      for (var i = 0; i < steps.length; i++) {
        expect(find.text(steps[i].title), findsOneWidget, reason: '$kind ${i + 1}');
        // 애니메이션을 한 바퀴 돌려 모든 순간을 그려 봅니다.
        for (var k = 0; k < 8; k++) {
          await tester.pump(const Duration(milliseconds: 400));
        }
        if (i < steps.length - 1) {
          await tester.tap(find.byKey(const Key('guide-next')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
        }
      }
      expect(find.text('시작하기'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('마우스 환경: 단축키를 함께 보여 주고, 터치에서는 숨긴다', (tester) async {
    await _pump(tester, LabelKind.box, touch: false);
    expect(find.text('1–9'), findsOneWidget);
    await _pump(tester, LabelKind.box, touch: true);
    expect(find.text('1–9'), findsNothing);
  });

  testWidgets('확대 단계 설명은 입력 환경에 맞게', (tester) async {
    final l = await AppLocalizations.delegate.load(const Locale('ko'));
    final zoom = guideStepsFor(LabelKind.box, l).firstWhere((s) => s.id == 'zoom');
    expect(zoom.body, l.guide_zoom_bTouch);
    expect(zoom.bodyDesktop, l.guide_zoom_bDesktop);
  });
}

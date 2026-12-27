// test/shared/global_alert_report_test.dart
//
// 오류 알림의 "알리기" 버튼: 앱이 연결해 두면 보이고, 누르면 알림 문장을 넘깁니다.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/widgets/global_alert.dart';

void main() {
  tearDown(() => GlobalAlertManager.reportProblem = null);

  testWidgets('오류 알림에만 알리기 버튼이 있고, 누르면 문장을 넘긴다', (tester) async {
    final reported = <String>[];
    GlobalAlertManager.reportProblem = (_, m) => reported.add(m);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                TextButton(onPressed: () => GlobalAlertManager.show(context, 'Saved'), child: const Text('info')),
                TextButton(
                  onPressed: () => GlobalAlertManager.show(context, 'Could not save', type: AlertType.error),
                  child: const Text('error'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('info'));
    await tester.pump();
    expect(find.byKey(const Key('alert-report')), findsNothing);
    await tester.pump(const Duration(seconds: 3));

    await tester.tap(find.text('error'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(find.byKey(const Key('alert-report')), findsOneWidget, reason: '알리기 버튼이 있으면 더 오래 보임');
    await tester.tap(find.byKey(const Key('alert-report')));
    await tester.pump();
    expect(reported, ['Could not save']);
    expect(find.text('Could not save'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/widgets/empty_state.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

Future<void> _open(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => AppDialog(
                iconData: LucideIcons.trash2,
                tone: DialogTone.danger,
                title: const Text('Delete?'),
                subtitle: const Text('project A'),
                content: const Text('Cannot be undone.'),
                actions: [TextButton(onPressed: () {}, child: const Text('Cancel'))],
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('넓은 화면은 가운데 창, 머리에 색 원 아이콘·제목·보조 설명', (tester) async {
    await _open(tester, const Size(1200, 800));
    final dialog = tester.widget<Dialog>(find.byType(Dialog));
    expect(dialog.alignment, isNull);
    expect(find.byIcon(LucideIcons.trash2), findsOneWidget);
    expect(find.text('project A'), findsOneWidget);
    final rect = tester.getRect(find.byType(Dialog));
    expect(rect.center.dy, closeTo(400, 2));
  });

  testWidgets('휴대폰은 아래에 붙은 시트 모양', (tester) async {
    await _open(tester, const Size(390, 800));
    final dialog = tester.widget<Dialog>(find.byType(Dialog));
    expect(dialog.alignment, Alignment.bottomCenter);
    final material = tester.getRect(find.descendant(of: find.byType(Dialog), matching: find.byType(Material)).first);
    expect(material.bottom, 800);
    expect(material.width, 390);
  });

  testWidgets('빈 화면: 아이콘·제목·설명·버튼', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: EmptyState(
            icon: LucideIcons.inbox,
            title: 'Nothing yet',
            message: 'Add data',
            action: FilledButton(onPressed: () {}, child: const Text('Add')),
          ),
        ),
      ),
    );
    expect(find.text('Nothing yet'), findsOneWidget);
    expect(find.text('Add data'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    expect(AppTones.of(tester.element(find.byType(EmptyState))).success, AppTones.light.success);
  });
}

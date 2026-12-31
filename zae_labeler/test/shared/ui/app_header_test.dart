import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_header.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

void main() {
  group('AppHeader Widget', () {
    testWidgets('renders title correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(appBar: AppHeader(title: 'Test Title')),
        ),
      );

      expect(find.text('Test Title'), findsOneWidget);
    });

    testWidgets('renders leading widget', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            appBar: AppHeader(title: 'Leading Test', leading: Icon(LucideIcons.menu)),
          ),
        ),
      );

      expect(find.byIcon(LucideIcons.menu), findsOneWidget);
    });

    testWidgets('renders action widgets', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppHeader(
              title: 'Actions Test',
              actions: [IconButton(icon: const Icon(LucideIcons.search), onPressed: () {})],
            ),
          ),
        ),
      );

      expect(find.byIcon(LucideIcons.search), findsOneWidget);
    });

    test('has correct preferred size', () {
      const header = AppHeader(title: 'Size Test');
      expect(header.preferredSize.height, equals(kToolbarHeight));
    });
  });
}

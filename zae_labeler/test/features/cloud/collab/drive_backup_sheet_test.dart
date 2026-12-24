// test/features/cloud/collab/drive_backup_sheet_test.dart
//
// 개인 프로젝트 Google Drive 보관: 연결 → 올리기 → 다른 기기에서 받기.
import 'dart:typed_data';

import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/cloud/presentation/drive_backup_sheet.dart';

import '../../../support/collab_device.dart';
import '../../../support/memory_shared_remote.dart';

void main() {
  const project = Project(
    id: 'p1',
    name: 'Pets',
    mode: LabelingMode.singleClassification,
    classes: ['cat', 'dog'],
    dataInfos: [
      DataInfo(id: 'd0', fileName: 'a.png', mimeType: 'image/png'),
      DataInfo(id: 'd1', fileName: 'b.png', mimeType: 'image/png'),
      DataInfo(id: 'd2', fileName: 'c.png', filePath: 'https://x.com/c.png'),
    ],
  );

  Widget app(ProviderContainer c, Widget child) => UncontrolledProviderScope(
    container: c,
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('연결하면 상태를 보여 주고, 올린 뒤 다른 기기에서 받는다', (tester) async {
    final backend = MemorySharedBackend();
    final laptop = Device('me', 'Me', backend, projects: [project]);
    final phone = Device('me', 'Me', backend, projects: [project]);
    await tester.runAsync(() async {
      await laptop.files.put('d0', Uint8List.fromList([1, 2]));
      await laptop.files.put('d1', Uint8List.fromList([3]));
    });

    await laptop.session((c) async {
      await tester.pumpWidget(app(c, const DriveBackupSheet(project: project)));
      await tester.tap(find.byKey(const Key('drive-backup-connect')));
      await settle(tester);
      expect(find.text('This device 3 · Drive 0 · total 3'), findsOneWidget);
      expect(find.text('me@example.com'), findsOneWidget);
      await tester.tap(find.byKey(const Key('drive-backup-upload')));
      await settle(tester);
      expect(find.text('This device 3 · Drive 2 · total 3'), findsOneWidget);
      expect(find.byKey(const Key('drive-backup-synced')), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpWidget(const SizedBox());
    });

    await phone.session((c) async {
      await tester.pumpWidget(app(c, const DriveBackupSheet(project: project)));
      await tester.tap(find.byKey(const Key('drive-backup-connect')));
      await settle(tester);
      expect(find.text('This device 1 · Drive 2 · total 3'), findsOneWidget);
      expect(find.byKey(const Key('drive-backup-upload')), findsNothing);
      await tester.tap(find.byKey(const Key('drive-backup-download')));
      await settle(tester);
      expect(find.byKey(const Key('drive-backup-synced')), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpWidget(const SizedBox());
    });
    expect(await tester.runAsync(() => phone.files.get('d0')), [1, 2]);
  });

  testWidgets('Drive를 쓸 수 없는 기기에서는 웹 안내만 보여 준다', (tester) async {
    final d = Device('me', 'Me', MemorySharedBackend(), projects: [project], driveAvailable: false);
    await d.session((c) async {
      await tester.pumpWidget(app(c, const DriveBackupSheet(project: project)));
      expect(find.byKey(const Key('drive-backup-web-only')), findsOneWidget);
      expect(find.byKey(const Key('drive-backup-connect')), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });
}

// test/features/cloud/collab/collab_setup_sheet_test.dart
//
// 받은 공동 작업 프로젝트의 시작 준비 화면: 단계 표시 → 모두 받기 → 완료.
import 'dart:typed_data';

import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/cloud/application/app_features.dart';
import 'package:zae_labeler/src/features/cloud/application/collab_data.dart';
import 'package:zae_labeler/src/features/cloud/application/collab_providers.dart';
import 'package:zae_labeler/src/features/cloud/domain/shared_project.dart';
import 'package:zae_labeler/src/features/cloud/presentation/collab_setup_sheet.dart';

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
      DataInfo(id: 'd2', fileName: 'c.png'),
    ],
  );

  testWidgets('받을 수 있는 데이터·아직 없는 데이터를 보여 주고, 모두 받으면 준비 수가 늘어난다', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final backend = MemorySharedBackend();
    final alice = Device('alice', 'Alice', backend, projects: [project]);
    final bob = Device('bob', 'Bob', backend);
    await tester.runAsync(() async {
      await alice.files.put('d0', Uint8List.fromList([1, 2, 3]));
      await alice.files.put('d1', Uint8List.fromList([4, 5]));
      final code = await alice.session((c) async {
        await c.read(collabControllerProvider).share(project);
        final ctl = c.read(collabDataProvider);
        await ctl.uploadAll(project, await ctl.scan(project));
        return parseInviteCode(await c.read(collabControllerProvider).createInviteLink('p1', 'Pets', SharedRole.editor))!;
      });
      await bob.session((c) async {
        await c.read(collabControllerProvider).join((await c.read(collabControllerProvider).lookupInvite(code))!);
      });
    });

    await bob.session((c) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: CollabSetupSheet(projectId: 'p1')),
          ),
        ),
      );
      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await settle();
      expect(find.text('Project received'), findsOneWidget);
      expect(find.text('No labels yet'), findsOneWidget);
      expect(find.text('0 of 3 ready'), findsOneWidget);
      expect(find.text('Ready to download 2'), findsOneWidget);
      expect(find.text('Not shared yet 1'), findsOneWidget);
      expect(find.byKey(const Key('collab-upload')), findsNothing, reason: '이 기기에 올릴 데이터 없음');

      await tester.tap(find.byKey(const Key('collab-download')));
      await settle();
      expect(find.text('2 of 3 ready'), findsOneWidget);
      expect(find.text('On this device 2'), findsOneWidget);
      expect(find.byKey(const Key('collab-download')), findsNothing);
      expect(c.read(collabSetupProvider), {'p1'});

      await tester.tap(find.byKey(const Key('collab-setup-done')));
      await settle();
      expect(c.read(collabSetupProvider), isEmpty);
      await tester.pump(const Duration(seconds: 4)); // 알림 닫힘
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('데이터 파일 공유가 꺼져 있으면 올리기·받기 대신 요청 안내를 보여 주고, 요청을 남긴다', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final backend = MemorySharedBackend();
    final alice = Device('alice', 'Alice', backend, projects: [project], features: AppFeatures.off);
    final bob = Device('bob', 'Bob', backend, features: AppFeatures.off);
    await tester.runAsync(() async {
      final code = await alice.session((c) async {
        await c.read(collabControllerProvider).share(project);
        return parseInviteCode(await c.read(collabControllerProvider).createInviteLink('p1', 'Pets', SharedRole.editor))!;
      });
      await bob.session((c) async {
        await c.read(collabControllerProvider).join((await c.read(collabControllerProvider).lookupInvite(code))!);
      });
    });

    await bob.session((c) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: CollabSetupSheet(projectId: 'p1')),
          ),
        ),
      );
      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await settle();
      expect(find.text('Not shared yet 3'), findsOneWidget);
      expect(find.byKey(const Key('collab-download')), findsNothing);
      expect(find.byKey(const Key('collab-upload')), findsNothing);
      expect(find.byKey(const Key('collab-data-soon')), findsOneWidget);
      expect(find.byKey(const Key('collab-link-files')), findsOneWidget, reason: '같은 파일 연결은 그대로');

      await tester.tap(find.byKey(const Key('collab-request')));
      await settle();
      expect(bob.requests.items.keys, ['collab_data_bob']);
      expect(bob.requests.items.values.single.projectName, 'Pets');
      expect(find.byKey(const Key('collab-requested')), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpWidget(const SizedBox());
    });
  });
}

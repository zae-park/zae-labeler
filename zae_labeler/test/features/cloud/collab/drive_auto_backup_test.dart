// test/features/cloud/collab/drive_auto_backup_test.dart
//
// Drive 자동 보관: 켜면 올리고, 파일이 늘면 연결돼 있을 때 바로 올리고, 다른 기기에서는 받으라고 안내한다.
import 'dart:typed_data';

import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/cloud/application/collab_providers.dart';
import 'package:zae_labeler/src/features/cloud/application/drive_auto_backup.dart';
import 'package:zae_labeler/src/features/cloud/presentation/drive_backup_sheet.dart';
import 'package:zae_labeler/src/features/cloud/presentation/drive_sync_banner.dart';
import 'package:zae_labeler/src/features/project/application/project_providers.dart';
import 'package:zae_labeler/src/features/review/presentation/review_page.dart';

import '../../../support/collab_device.dart';
import '../../../support/memory_shared_remote.dart';

const _project = Project(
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

Future<void> _idle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

Future<Project> _current(ProviderContainer c) async => (await c.read(projectListProvider.future)).firstWhere((p) => p.id == 'p1');

void main() {
  test('자동 보관 설정은 프로젝트 JSON에 남는다(클라우드 동기화로 다른 기기에 전달)', () {
    expect(_project.toJson().containsKey('drive_backup'), isFalse);
    final on = _project.copyWith(driveBackup: true);
    expect(on.toJson()['drive_backup'], isTrue);
    expect(Project.fromJson(on.toJson()).driveBackup, isTrue);
  });

  test('켜면 올리고, 항목이 늘면 연결된 동안 바로 올린다', () async {
    final backend = MemorySharedBackend();
    final laptop = Device('me', 'Me', backend, projects: [_project]);
    await laptop.files.put('d0', Uint8List.fromList([1]));
    await laptop.files.put('d1', Uint8List.fromList([2]));

    await laptop.session((c) async {
      c.read(driveAutoBackupProvider);
      await c.read(projectListProvider.future);
      await c.read(driveAutoBackupProvider.notifier).setEnabled(await _current(c), true);
      expect((await _current(c)).driveBackup, isTrue);
      expect(backend.drive.files, hasLength(2));
      final s = c.read(driveAutoBackupProvider)['p1']!;
      expect((s.connected, s.toUpload, s.toDownload, s.lastUploaded), (true, 0, 0, 2));

      // 새 파일을 추가하면 뒤에서 올림
      await laptop.files.put('d3', Uint8List.fromList([3]));
      final p = await _current(c);
      await c
          .read(projectListProvider.notifier)
          .upsert(
            p.copyWith(
              dataInfos: [
                ...p.dataInfos,
                const DataInfo(id: 'd3', fileName: 'd.png'),
              ],
            ),
          );
      await _idle();
      expect(backend.drive.files, hasLength(3));
      expect(c.read(driveAutoBackupProvider)['p1']!.toUpload, 0);
    });
  });

  test('연결이 없으면 올릴 개수만 세고, 버튼으로 연결해 올린다', () async {
    final backend = MemorySharedBackend();
    final laptop = Device('me', 'Me', backend, projects: [_project.copyWith(driveBackup: true)]);
    await laptop.files.put('d0', Uint8List.fromList([1]));
    await laptop.files.put('d1', Uint8List.fromList([2]));

    await laptop.session((c) async {
      c.read(driveAutoBackupProvider);
      final n = c.read(driveAutoBackupProvider.notifier);
      await n.refresh(await _current(c));
      var s = c.read(driveAutoBackupProvider)['p1']!;
      expect((s.connected, s.toUpload, s.toDownload), (false, 2, 0));
      expect(laptop.lastDrive!.connects, 0, reason: '팝업은 버튼으로만');

      await n.connectAndSync(await _current(c));
      s = c.read(driveAutoBackupProvider)['p1']!;
      expect((s.connected, s.toUpload), (true, 0));
      expect(backend.drive.files, hasLength(2));
    });
    // 다음에 열 때(연결 전): Drive에 있다고 적어 둔 것은 다시 세지 않음
    await laptop.session((c) async {
      await c.read(driveAutoBackupProvider.notifier).refresh(await _current(c));
      expect(c.read(driveAutoBackupProvider)['p1']!.toUpload, 0);
    });
  });

  test('다른 기기: 없는 파일 수를 알리고, 보고 있는 항목부터 받는다', () async {
    final backend = MemorySharedBackend();
    final laptop = Device('me', 'Me', backend, projects: [_project.copyWith(driveBackup: true)]);
    await laptop.files.put('d0', Uint8List.fromList([1]));
    await laptop.files.put('d1', Uint8List.fromList([2]));
    await laptop.session((c) => c.read(driveAutoBackupProvider.notifier).connectAndSync(_project.copyWith(driveBackup: true)));

    final phone = Device('me', 'Me', backend, projects: [_project.copyWith(driveBackup: true)]);
    await phone.session((c) async {
      final n = c.read(driveAutoBackupProvider.notifier);
      final p = await _current(c);
      await n.refresh(p);
      expect(c.read(driveAutoBackupProvider)['p1']!.toDownload, 2);
      expect(await n.download(p, first: 'd1'), 2);
      final s = c.read(driveAutoBackupProvider)['p1']!;
      expect((s.toDownload, s.lastDownloaded, s.busy), (0, 2, false));
    });
    expect(await phone.files.get('d1'), [2]);
  });

  test('공동 작업 프로젝트나 꺼 둔 프로젝트는 건드리지 않는다', () async {
    final backend = MemorySharedBackend();
    final d = Device('me', 'Me', backend, projects: [_project]);
    await d.files.put('d0', Uint8List.fromList([1]));
    await d.session((c) async {
      final n = c.read(driveAutoBackupProvider.notifier);
      await n.refresh(await _current(c));
      expect(c.read(driveAutoBackupProvider), isEmpty);
      expect(backend.drive.files, isEmpty);
    });
    final owner = Device('me', 'Me', backend, projects: [_project.copyWith(driveBackup: true)]);
    await owner.session((c) async {
      final p = await _current(c);
      await c.read(collabControllerProvider).share(p);
      expect(c.read(driveAutoBackupProvider.notifier).supports(p), isFalse);
    });
  });

  group('화면', () {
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
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('보관 시트의 자동 보관 스위치를 켜면 올리고 프로젝트에 저장한다', (tester) async {
      final backend = MemorySharedBackend();
      final laptop = Device('me', 'Me', backend, projects: [_project]);
      await tester.runAsync(() => laptop.files.put('d0', Uint8List.fromList([1])));
      await laptop.session((c) async {
        await tester.pumpWidget(app(c, const DriveBackupSheet(project: _project)));
        await settle(tester);
        await tester.tap(find.byKey(const Key('drive-auto-backup')));
        await settle(tester);
        expect(tester.widget<SwitchListTile>(find.byKey(const Key('drive-auto-backup'))).value, isTrue);
        expect(find.text('This device 2 · Drive 1 · total 3'), findsOneWidget);
        expect((await tester.runAsync(() => _current(c)))!.driveBackup, isTrue);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpWidget(const SizedBox());
      });
    });

    testWidgets('라벨링 화면 알림: 없는 파일을 받으면 다시 그린다', (tester) async {
      final backend = MemorySharedBackend();
      final p = _project.copyWith(driveBackup: true);
      final laptop = Device('me', 'Me', backend, projects: [p]);
      await tester.runAsync(() async {
        await laptop.files.put('d0', Uint8List.fromList([1]));
        await laptop.session((c) => c.read(driveAutoBackupProvider.notifier).connectAndSync(p));
      });
      final phone = Device('me', 'Me', backend, projects: [p]);
      var redraws = 0;
      await phone.session((c) async {
        await tester.pumpWidget(app(c, DriveSyncBanner(project: p, currentItemId: () => 'd0', onDownloaded: () async => redraws++)));
        await settle(tester);
        expect(find.text("2 files aren't on this device."), findsOneWidget, reason: '연결 전에는 이 기기에 없는 수(URL 항목 제외)');
        await tester.tap(find.byKey(const Key('drive-sync-download')));
        await settle(tester);
        expect(redraws, 1);
        expect(find.byKey(const Key('drive-sync-banner')), findsNothing, reason: '연결 뒤에는 Drive에 있는 것만 셈(b.png는 Drive에도 없음)');
        await tester.pumpWidget(const SizedBox());
      });
      expect(await tester.runAsync(() => phone.files.get('d0')), [1]);
    });
    testWidgets('검수 화면에도 같은 알림: 다른 기기에서 초벌한 프로젝트의 파일을 받는다', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final backend = MemorySharedBackend();
      final p = _project.copyWith(driveBackup: true);
      final desktop = Device('me', 'Me', backend, projects: [p]);
      await tester.runAsync(() async {
        await desktop.files.put('d0', Uint8List.fromList([1]));
        await desktop.files.put('d1', Uint8List.fromList([2]));
        await desktop.session((c) => c.read(driveAutoBackupProvider.notifier).connectAndSync(p));
      });
      final phone = Device('me', 'Me', backend, projects: [p]);
      await phone.session((c) async {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: c,
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
              supportedLocales: AppLocalizations.supportedLocales,
              home: const ReviewPage(projectId: 'p1'),
            ),
          ),
        );
        await settle(tester);
        expect(find.text("2 files aren't on this device."), findsOneWidget);
        await tester.tap(find.byKey(const Key('drive-sync-download')));
        await settle(tester);
        expect(find.byKey(const Key('drive-sync-banner')), findsNothing, reason: '모두 받으면 알림이 사라짐');
        await tester.pumpWidget(const SizedBox());
      });
      expect(await tester.runAsync(() => phone.files.get('d0')), [1]);
      expect(await tester.runAsync(() => phone.files.get('d1')), [2]);
    });
  });

  test('로그아웃 정리: 적어 둔 Drive 기록을 지운다', () async {
    final backend = MemorySharedBackend();
    final d = Device('me', 'Me', backend, projects: [_project.copyWith(driveBackup: true)]);
    await d.files.put('d0', Uint8List.fromList([1]));
    await d.session((c) async {
      await c.read(driveAutoBackupProvider.notifier).connectAndSync(await _current(c));
      final prefs = c.read(sharedPreferencesProvider);
      expect(prefs.getStringList('drive_known_v1:p1'), ['d0']);
      await c.read(driveAutoBackupProvider.notifier).forgetAll();
      expect(prefs.getStringList('drive_known_v1:p1'), isNull);
      expect(c.read(driveAutoBackupProvider), isEmpty);
    });
  });
}

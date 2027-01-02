// test/features/cloud/collab/collab_sheet_test.dart
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/auth/application/auth_provider.dart';
import 'package:zae_labeler/src/features/project/application/project_providers.dart';
import 'package:zae_labeler/src/features/cloud/application/collab_providers.dart';
import 'package:zae_labeler/src/features/cloud/domain/shared_project.dart';
import 'package:zae_labeler/src/features/cloud/presentation/collab_sheet.dart';
import 'package:zae_labeler/src/features/cloud/application/cloud_sync_provider.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/storage/switchable_storage_helper.dart';

import '../../../support/fake_auth.dart';
import '../../../support/in_memory_storage_helper.dart';
import '../../../support/memory_shared_remote.dart';

void main() {
  const project = Project(id: 'p1', name: 'Pets', mode: LabelingMode.singleClassification, classes: ['cat']);

  Future<(ProviderContainer, MemorySharedBackend)> pump(WidgetTester tester, {String uid = 'alice', String name = 'Alice'}) async {
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final backend = MemorySharedBackend();
    final local = InMemoryStorageHelper()..projects = [project];
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        switchableStorageProvider.overrideWithValue(SwitchableStorageHelper(local)),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        authProvider.overrideWith(() => FakeAuth(FakeUser(uid: uid, displayName: name))),
        cloudSyncRemoteProvider.overrideWithValue(null),
        sharedRemoteProvider.overrideWith((ref) => MemorySharedRemote(backend, uid: uid, userName: name)),
      ],
    );
    addTearDown(c.dispose);
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: CollabSheet(project: project)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (c, backend);
  }

  testWidgets('사용법(?) 버튼이 공동 작업 안내를 연다', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('guide-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('guide-dialog')), findsOneWidget);
    expect(find.byKey(const ValueKey('guide-scene-collab-overview')), findsOneWidget);
    await tester.tap(find.byKey(const Key('guide-next')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Send an invite link'), findsOneWidget);
  });

  testWidgets('시작 → 멤버 목록 → 초대 링크 만들기(보기 권한)', (tester) async {
    final (c, backend) = await pump(tester);
    expect(find.text('Start collaborating'), findsOneWidget);
    await tester.tap(find.byKey(const Key('collab-start')));
    await tester.pumpAndSettle();
    expect(backend.docs.keys, ['p1']);
    expect(find.text('Alice (you)'), findsOneWidget);
    expect(find.text('1 members'), findsOneWidget);

    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('collab-create-link')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('collab-link')), findsOneWidget);
    expect(backend.invites.values.single['role'], 'viewer');
    expect(find.byKey(const Key('collab-end')), findsOneWidget);

    // 소유자: 블라인드 이중 라벨링 비율
    await tester.ensureVisible(find.byKey(const ValueKey('collab-double-check-20')));
    await tester.tap(find.byKey(const ValueKey('collab-double-check-20')));
    await tester.pumpAndSettle();
    expect(c.read(projectListProvider).value!.single.doubleCheck, 20);
    expect(((backend.docs['p1']!['project'] as Map)['qa'] as Map)['double_check'], 20, reason: '공동 작업 저장소로 올라감');
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('소유자는 멤버 권한을 바꾸고, 멤버에게는 나가기만 보인다', (tester) async {
    final (c, backend) = await pump(tester);
    backend.docs['p1'] = {
      'owner': 'alice',
      'roles': {'alice': 'owner', 'bob': 'editor'},
      'names': {'alice': 'Alice', 'bob': 'Bob'},
      'project': project.toJson(includeLabels: false),
      'label_buckets': 1,
    };
    await c.read(sharedRegistryProvider.notifier).put(SharedProjectMeta.fromDoc('p1', backend.docs['p1']!)!);
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const ValueKey('collab-member-bob')), matching: find.text('Bob')), findsOneWidget);
    expect(find.text('Edit, 0 labels'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('collab-member-menu-bob')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View').last);
    await tester.pumpAndSettle();
    expect((backend.docs['p1']!['roles'] as Map)['bob'], 'viewer');
    expect(find.text('View, 0 labels'), findsOneWidget);

    // 검수자: 의견 불일치를 확정할 수 있는 권한
    await tester.tap(find.byKey(const ValueKey('collab-member-menu-bob')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reviewer').last);
    await tester.pumpAndSettle();
    expect((backend.docs['p1']!['roles'] as Map)['bob'], 'reviewer');
    expect(find.text('Reviewer, 0 labels'), findsOneWidget);
    expect(SharedRole.reviewer.canResolve && SharedRole.owner.canResolve && !SharedRole.editor.canResolve, isTrue);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('소유자는 항목을 나눠 맡길 멤버를 고르고, 보기 권한이 되면 배정에서 빠진다', (tester) async {
    final (c, backend) = await pump(tester);
    backend.docs['p1'] = {
      'owner': 'alice',
      'roles': {'alice': 'owner', 'bob': 'editor'},
      'names': {'alice': 'Alice', 'bob': 'Bob'},
      'project': project.toJson(includeLabels: false),
      'label_buckets': 1,
    };
    await c.read(sharedRegistryProvider.notifier).put(SharedProjectMeta.fromDoc('p1', backend.docs['p1']!)!);
    await tester.pumpAndSettle();

    for (final uid in ['bob', 'alice']) {
      await tester.ensureVisible(find.byKey(ValueKey('collab-assign-$uid')));
      await tester.tap(find.byKey(ValueKey('collab-assign-$uid')));
      await tester.pumpAndSettle();
    }
    expect(c.read(projectListProvider).value!.single.assignees, ['alice', 'bob'], reason: '고른 순서가 아니라 멤버 순서');
    expect(((backend.docs['p1']!['project'] as Map)['qa'] as Map)['assign'], ['alice', 'bob'], reason: '공동 작업 저장소로 올라감');
    expect(find.text('Edit, 0 labels, 0 assigned'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('collab-member-menu-bob')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View').last);
    await tester.pumpAndSettle();
    expect(c.read(projectListProvider).value!.single.assignees, ['alice']);
    expect(find.byKey(const ValueKey('collab-assign-bob')), findsNothing, reason: '보기 권한은 배정 대상이 아님');
    await tester.pump(const Duration(seconds: 4));
  });
}

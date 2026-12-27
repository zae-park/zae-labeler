// test/features/agent/agent_proposal_host_test.dart
//
// PC 에이전트 제안 카드: 어느 화면에서든 보이고, 실행을 눌러야 저장하며, 닫으면 남은 제안은 안 함으로 처리.
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/agent/application/agent_proposals.dart';
import 'package:zae_labeler/src/features/agent/presentation/agent_proposal_host.dart';
import 'package:zae_labeler/src/features/project/application/project_providers.dart';
import 'package:zae_labeler/src/features/review/domain/ai_action.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';

import '../../support/in_memory_storage_helper.dart';

final _project = Project(
  id: 'p',
  name: 'Pets',
  mode: LabelingMode.singleClassification,
  classes: const ['cat', 'dog'],
  dataInfos: [for (var i = 0; i < 2; i++) DataInfo(id: 'd$i', fileName: 'img_$i.png')],
);

void main() {
  testWidgets('제안 카드를 띄우고, 실행하면 저장하고, 닫으면 남은 제안은 안 함', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final key = GlobalKey<NavigatorState>();
    final c = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(InMemoryStorageHelper()..projects = [_project]),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(sp),
      ],
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          locale: const Locale('en'),
          navigatorKey: key,
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => AgentProposalHost(navigatorKey: key, child: child!),
          home: const Scaffold(body: Text('home')),
        ),
      ),
    );
    await tester.runAsync(() => c.read(projectListProvider.future));
    expect(find.byKey(const Key('agent-proposals')), findsNothing);

    final n = c.read(agentProposalsProvider.notifier);
    AgentProposal make(AiAction a) => AgentProposal(action: a, projectId: 'p', projectName: 'Pets', agent: 'Claude', at: DateTime(2026));
    n.add(make(const AiAction(id: 1, kind: AiActionKind.clearMark, itemIds: ['d0'], itemNames: ['img_0.png'], reason: 'Redo')));
    n.add(make(const AiAction(id: 2, kind: AiActionKind.needsFix, itemIds: ['d1'], itemNames: ['img_1.png'], note: 'ears', reason: 'Fox')));
    await tester.pumpAndSettle();
    expect(find.text('Agent suggestions (2 waiting)'), findsOneWidget);
    expect(find.text('Claude · Pets'), findsNWidgets(2));
    expect(find.text('Send 1 items back as needs fix'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('ask-ai-action-run-2')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect((await tester.runAsync(() => c.read(projectListProvider.future)))!.single.review['d1']?.note, 'ears');
    expect(find.text('Agent suggestions (1 waiting)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('agent-proposals-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('agent-proposals')), findsNothing);
    expect(c.read(agentProposalsProvider), isEmpty);
  });
}

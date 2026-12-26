// test/features/agent/agent_connect_page_test.dart
//
// 에이전트 연결 화면: 열면 바로 연결을 켜고, 고른 앱에 맞는 방법 하나만 보여 준다.
import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';
import 'package:zae_labeler/src/features/agent/data/agent_bridge_transport.dart';
import 'package:zae_labeler/src/features/agent/domain/agent_install.dart';
import 'package:zae_labeler/src/features/agent/application/agent_bridge_provider.dart';
import 'package:zae_labeler/src/features/agent/data/agent_setup.dart';
import 'package:zae_labeler/src/features/agent/presentation/agent_connect_page.dart';
import 'package:zae_labeler/src/infra/files/local_file_store.dart';

import '../../support/in_memory_storage_helper.dart';

class _Transport implements AgentBridgeTransport {
  BridgeHello? hello;
  StreamController<BridgeEvent>? events;

  @override
  bool get supported => true;
  @override
  Future<BridgeHello?> probe() async => hello;
  @override
  Stream<BridgeEvent> listen(int port) => (events = StreamController<BridgeEvent>()).stream;
  @override
  Future<void> respond(int port, String id, Map<String, dynamic> result) async {}

  int setups = 0;
  Map<String, dynamic>? setupReply;
  @override
  Future<String?> localNetworkPermission() async => permission;
  String? permission;

  @override
  Future<Map<String, dynamic>?> setupOtherApps(int port) async {
    setups++;
    return setupReply;
  }

  int removes = 0;
  Map<String, dynamic>? removeReply;
  @override
  Future<Map<String, dynamic>?> removeFromApps(int port) async {
    removes++;
    return removeReply;
  }

  @override
  void close() => events?.close();
  @override
  String assetUrl(String path) => 'https://example.test/$path';
  @override
  Future<(Uint8List, String)> downscaleImage(Uint8List bytes, String mimeType, {int maxSide = 1568}) async => (bytes, mimeType);
}

class _Setup implements AgentSetup {
  bool node = true;
  int runs = 0;
  String? opened;
  String? skill;
  @override
  Future<bool> hasNode() async => node;
  @override
  Future<List<AgentSetupResult>> run({required String packageUrl, required String skillMarkdown}) async {
    runs++;
    skill = skillMarkdown;
    return const [
      AgentSetupResult(id: 'claude-desktop', name: 'Claude', status: AgentSetupStatus.added),
      AgentSetupResult(id: 'cursor', name: 'Cursor', status: AgentSetupStatus.updated),
      AgentSetupResult(id: 'vscode', name: 'VS Code (GitHub Copilot)', status: AgentSetupStatus.notFound),
    ];
  }

  int removes = 0;
  @override
  Future<List<AgentSetupResult>> remove() async {
    removes++;
    return const [
      AgentSetupResult(id: 'claude-desktop', name: 'Claude', status: AgentSetupStatus.extension),
      AgentSetupResult(id: 'cursor', name: 'Cursor', status: AgentSetupStatus.removed),
      AgentSetupResult(id: 'codex', name: 'Codex', status: AgentSetupStatus.notRegistered),
      AgentSetupResult(id: 'vscode', name: 'VS Code (GitHub Copilot)', status: AgentSetupStatus.notFound),
    ];
  }

  @override
  Future<bool> openClaudeExtension(String mcpbUrl) async {
    opened = mcpbUrl;
    return true;
  }
}

void main() {
  setUp(() => AgentBridgeController.retryInterval = const Duration(milliseconds: 10));

  Future<(ProviderContainer, _Transport)> pump(WidgetTester tester, {Map<String, Object> prefs = const {}, AgentSetup? setup, String? permission}) async {
    SharedPreferences.setMockInitialValues(prefs);
    final sp = await SharedPreferences.getInstance();
    final transport = _Transport()..permission = permission;
    final c = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(InMemoryStorageHelper()),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(sp),
        agentBridgeTransportProvider.overrideWithValue(transport),
        agentSetupProvider.overrideWithValue(setup),
      ],
    );
    addTearDown(c.dispose);
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: AgentConnectView()),
        ),
      ),
    );
    await settle(tester);
    return (c, transport);
  }

  testWidgets('처음 열면 연결을 켜고 기다리다가, 브릿지가 뜨면 연결됨으로 바뀐다', (tester) async {
    final (c, transport) = await pump(tester);
    expect(c.read(agentBridgeProvider).enabled, isTrue);
    expect(find.text('Waiting for the agent app…'), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-step-add-active')), findsOneWidget, reason: '지금 단계: 앱에 추가');
    expect(find.text('0/3'), findsOneWidget, reason: '권한을 알 수 없는 브라우저는 3단계');

    transport.hello = const BridgeHello(port: 47821, version: '1', client: 'Claude Code');
    await settle(tester);
    expect(find.text('Connected to Claude Code'), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-step-add-done')), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-step-connect-done')), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-step-ask-active')), findsOneWidget);
    expect(find.text('2/3'), findsOneWidget);

    await c.read(agentBridgeProvider.notifier).setEnabled(false);
    await settle(tester);
    expect(find.byKey(const ValueKey('agent-turn-on')), findsOneWidget);
  });

  testWidgets('직접 끈 적이 있으면 열어도 켜지 않는다', (tester) async {
    final (c, _) = await pump(tester, prefs: {AgentBridgeController.prefKey: false});
    expect(c.read(agentBridgeProvider).enabled, isFalse);
    expect(find.byKey(const ValueKey('agent-turn-on')), findsOneWidget);
  });

  testWidgets('앱별 추가 버튼이 먼저 보이고, 터미널 명령은 펼쳐야 보인다', (tester) async {
    await pump(tester, prefs: {AgentBridgeController.prefKey: false});
    const install = AgentInstall(packageUrl: 'https://example.test/agent/zae-labeler-agent.tgz', mcpbUrl: '');
    for (final id in ['claude', 'cursor', 'copilot']) {
      expect(find.byKey(ValueKey('agent-add-$id')), findsOneWidget);
    }
    expect(find.text('Add to Claude'), findsOneWidget);
    expect(find.text(install.setupCommand), findsNothing, reason: '명령어는 고급 옵션');

    await tester.ensureVisible(find.byKey(const ValueKey('agent-manual')));
    await tester.tap(find.byKey(const ValueKey('agent-manual')));
    await settle(tester);
    expect(find.text(install.setupCommand), findsOneWidget);
    expect(install.setupCommand, 'npx -y https://example.test/agent/zae-labeler-agent.tgz --setup https://example.test/agent/zae-labeler-agent.tgz');
    expect(find.text(install.claudeCodeFullCommand), findsOneWidget);
    expect(find.text(install.codexCommand), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('agent-with-skill')));
    await tester.tap(find.byKey(const ValueKey('agent-with-skill')));
    await settle(tester);
    expect(find.text(install.claudeCodeCommand), findsOneWidget);
  });

  testWidgets('웹: 연결 전에는 자동 연결 버튼이 없다', (tester) async {
    await pump(tester, prefs: {AgentBridgeController.prefKey: false});
    expect(find.byKey(const ValueKey('agent-desktop-setup')), findsNothing);
    expect(find.byKey(const ValueKey('agent-no-agent')), findsOneWidget, reason: 'API 키 자동 라벨링 안내');
  });

  testWidgets('웹: 한 앱이 연결되면 부탁하기를 먼저 보여 주고, 다른 앱은 브릿지가 버튼 하나로 등록한다', (tester) async {
    final (c, transport) = await pump(tester);
    transport.hello = const BridgeHello(port: 47821, version: '1.4.0', client: 'claude-ai', features: ['relay', 'setup']);
    await settle(tester);
    expect(find.text('Connected to Claude'), findsOneWidget, reason: '앱 이름을 사람이 아는 이름으로');
    final prompt = tester.getTopLeft(find.byKey(const ValueKey('agent-prompt'))).dy;
    final other = tester.getTopLeft(find.byKey(const ValueKey('agent-desktop-setup'))).dy;
    expect(prompt, lessThan(other), reason: '연결되면 부탁하기가 먼저');
    expect(find.byKey(const ValueKey('agent-question')), findsOneWidget, reason: '프로젝트에 대해 묻는 예시도');
    expect(find.byKey(const ValueKey('agent-add-cursor')), findsNothing, reason: '앱별 추가는 접어 둠');

    transport.setupReply = {
      'node': true,
      'results': [
        {'id': 'claude-desktop', 'name': 'Claude (desktop app)', 'status': 'extension'},
        {'id': 'cursor', 'name': 'Cursor', 'status': 'added'},
        {'id': 'vscode', 'name': 'VS Code (GitHub Copilot)', 'status': 'skipped'},
      ],
    };
    await tester.tap(find.byKey(const ValueKey('agent-desktop-setup')));
    await settle(tester);
    expect(transport.setups, 1);
    expect(find.text('Connected through the Claude extension'), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-result-cursor')), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-result-vscode')), findsNothing);
    expect(find.text('Quit and reopen Cursor to finish connecting.'), findsOneWidget, reason: '확장으로 이미 연결된 Claude는 빼고 안내');
    expect(find.byKey(const ValueKey('agent-no-agent')), findsNothing, reason: '연결되면 API 키 안내는 숨김');
  });

  testWidgets('첫 부탁이 오면 모든 단계를 마친다', (tester) async {
    final (c, transport) = await pump(tester);
    transport.hello = const BridgeHello(port: 47821, version: '1', client: 'cursor');
    await settle(tester);
    transport.events!.add(const BridgeCall(id: 'c1', tool: 'list_projects', args: {}, client: 'cursor'));
    await settle(tester);
    expect(find.byKey(const ValueKey('agent-step-ask-done')), findsOneWidget);
    expect(find.text('3/3'), findsOneWidget);
    expect(find.text('All set'), findsOneWidget);
  });

  testWidgets('크롬: 브라우저 권한을 첫 단계로 보여 주고, 막혀 있으면 고치는 방법을 안내한다', (tester) async {
    AgentConnectView.permissionPoll = const Duration(milliseconds: 20);
    addTearDown(() => AgentConnectView.permissionPoll = const Duration(seconds: 2));
    final (_, transport) = await pump(tester, permission: 'denied');
    expect(find.text('0/4'), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-step-permission-error')), findsOneWidget);
    expect(find.textContaining('Site settings'), findsOneWidget);

    transport.permission = 'granted';
    await settle(tester);
    expect(find.byKey(const ValueKey('agent-step-permission-done')), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-step-add-active')), findsOneWidget);
  });

  testWidgets('크롬: 아직 묻기 전이면 앱 추가를 막지 않고, 물으면 허용하라고만 알려 준다', (tester) async {
    await pump(tester, permission: 'prompt');
    expect(find.byKey(const ValueKey('agent-step-add-active')), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-step-permission-todo')), findsOneWidget);
    expect(find.text('Press Allow when the browser asks'), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-add-claude')), findsOneWidget);
  });

  testWidgets('앱 버튼을 누르면 앱에서 확인하기를 기다린다고 알려 준다', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('agent-add-cursor')));
    await settle(tester);
    expect(find.text('Waiting for you to confirm in the app'), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-waiting')), findsOneWidget);
  });

  testWidgets('오래 기다리면 도움말이 저절로 펼쳐진다', (tester) async {
    AgentConnectView.helpAfter = const Duration(milliseconds: 50);
    addTearDown(() => AgentConnectView.helpAfter = const Duration(seconds: 20));
    await pump(tester);
    await settle(tester);
    expect(find.textContaining('Settings → Extensions'), findsOneWidget);
  });

  testWidgets('연결이 안 될 때 도움말은 접어 두었다가 누르면 펼친다', (tester) async {
    await pump(tester);
    expect(find.textContaining('Settings → Extensions'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('agent-trouble')));
    await settle(tester);
    expect(find.textContaining('Settings → Extensions'), findsOneWidget);
  });

  testWidgets('웹: 예전 도우미(1.3)와 연결되면 다른 앱 버튼을 보여 주지 않는다', (tester) async {
    final (_, transport) = await pump(tester);
    transport.hello = const BridgeHello(port: 47821, version: '1.3.0', client: 'cursor');
    await settle(tester);
    expect(find.text('Connected to Cursor'), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-desktop-setup')), findsNothing);
  });

  testWidgets('데스크톱: 버튼 한 번으로 찾은 앱에 등록하고 결과를 보여 준다', (tester) async {
    final setup = _Setup();
    await pump(tester, prefs: {AgentBridgeController.prefKey: false}, setup: setup);
    await tester.tap(find.byKey(const ValueKey('agent-desktop-setup')));
    await settle(tester);
    expect(setup.runs, 1);
    expect(setup.skill, contains('name: zae-labeler'));
    expect(find.byKey(const ValueKey('agent-result-claude-desktop')), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-result-cursor')), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-result-vscode')), findsNothing, reason: '설치 안 된 앱은 숨김');
    expect(find.text('Quit and reopen Claude, Cursor to finish connecting.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('agent-add-claude')));
    await settle(tester);
    expect(setup.opened, 'https://example.test/agent/zae-labeler.mcpb', reason: '앱이 직접 받아서 연다');
  }, skip: kIsWeb); // 데스크톱 전용(지침 파일을 앱 자산에서 읽음)

  testWidgets('데스크톱: Node.js가 없으면 등록하지 않고 안내한다', (tester) async {
    final setup = _Setup()..node = false;
    await pump(tester, prefs: {AgentBridgeController.prefKey: false}, setup: setup);
    await tester.tap(find.byKey(const ValueKey('agent-desktop-setup')));
    await settle(tester);
    expect(setup.runs, 0);
    expect(find.byKey(const ValueKey('agent-desktop-no-node')), findsOneWidget);
  });

  Future<void> confirmDisconnect(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const ValueKey('agent-disconnect')));
    await tester.tap(find.byKey(const ValueKey('agent-disconnect')));
    await settle(tester);
    expect(find.text('Disconnect your agents?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('agent-disconnect-confirm')));
    await settle(tester);
  }

  testWidgets('데스크톱 연결 해제: 확인하면 앱에서 등록을 빼고 연결을 끄며, Claude 확장은 직접 지우라고 알린다', (tester) async {
    final setup = _Setup();
    final (c, transport) = await pump(tester, setup: setup);
    transport.hello = const BridgeHello(port: 47821, version: '1.6.0', client: 'cursor');
    await settle(tester);

    // 취소하면 아무것도 하지 않음
    await tester.ensureVisible(find.byKey(const ValueKey('agent-disconnect')));
    await tester.tap(find.byKey(const ValueKey('agent-disconnect')));
    await settle(tester);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(setup.removes, 0);
    expect(c.read(agentBridgeProvider).enabled, isTrue);

    await confirmDisconnect(tester);
    expect(setup.removes, 1);
    expect(c.read(agentBridgeProvider).enabled, isFalse, reason: '이 앱의 연결도 끔');
    expect(find.byKey(const ValueKey('agent-remove-cursor')), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-remove-codex')), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-remove-vscode')), findsNothing, reason: '설치 안 된 앱은 숨김');
    expect(find.text('Remove it in Claude: Settings → Extensions → zae-labeler'), findsOneWidget);
    expect(find.text('Quit and reopen Cursor to finish disconnecting.'), findsOneWidget);
  });

  testWidgets('웹 연결 해제: 새 도우미(1.6)는 버튼으로, 연결 전이나 예전 도우미는 터미널 명령으로', (tester) async {
    const install = AgentInstall(packageUrl: 'https://example.test/agent/zae-labeler-agent.tgz', mcpbUrl: '');
    final (c, transport) = await pump(tester);
    expect(find.byKey(const ValueKey('agent-disconnect')), findsNothing);
    expect(find.text(install.removeCommand), findsOneWidget);
    expect(install.removeCommand, 'npx -y https://example.test/agent/zae-labeler-agent.tgz --remove');

    transport.hello = const BridgeHello(port: 47821, version: '1.5.0', client: 'cursor', features: ['relay', 'setup']);
    await settle(tester);
    expect(find.byKey(const ValueKey('agent-disconnect')), findsNothing, reason: '예전 도우미는 /remove가 없음');

    transport.hello = const BridgeHello(port: 47821, version: '1.6.0', client: 'cursor', features: ['relay', 'setup', 'remove']);
    c.read(agentBridgeProvider.notifier).reconnect();
    await settle(tester);
    transport.removeReply = {
      'results': [
        {'id': 'cursor', 'name': 'Cursor', 'status': 'removed'},
        {'id': 'vscode', 'name': 'VS Code', 'status': 'skipped'},
      ],
    };
    await confirmDisconnect(tester);
    expect(transport.removes, 1);
    expect(c.read(agentBridgeProvider).enabled, isFalse);
    expect(find.byKey(const ValueKey('agent-remove-cursor')), findsOneWidget);
    expect(find.text('Disconnected'), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-remove-command')), findsNothing, reason: '방금 해제했으면 명령 안내는 띄우지 않음');
  });

  testWidgets('웹 연결 해제: 아무 앱에도 연결돼 있지 않았으면 그렇게 알린다', (tester) async {
    final (_, transport) = await pump(tester);
    transport.hello = const BridgeHello(port: 47821, version: '1.6.0', client: 'cursor', features: ['relay', 'setup', 'remove']);
    await settle(tester);
    transport.removeReply = {
      'results': [
        {'id': 'cursor', 'name': 'Cursor', 'status': 'absent'},
      ],
    };
    await confirmDisconnect(tester);
    expect(find.byKey(const ValueKey('agent-disconnect-none')), findsOneWidget);
    expect(find.byKey(const ValueKey('agent-remove-cursor')), findsNothing);
  });

  testWidgets('앱 바 버튼은 창으로 열고 닫는다', (tester) async {
    SharedPreferences.setMockInitialValues({AgentBridgeController.prefKey: false});
    final sp = await SharedPreferences.getInstance();
    final transport = _Transport();
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageHelperProvider.overrideWithValue(InMemoryStorageHelper()),
          localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
          sharedPreferencesProvider.overrideWithValue(sp),
          agentBridgeTransportProvider.overrideWithValue(transport),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(appBar: AppBar(actions: const [AgentConnectButton()])),
        ),
      ),
    );
    await tester.tap(find.byType(AgentConnectButton));
    await settle(tester);
    expect(find.byKey(const ValueKey('agent-dialog')), findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('agent-close')));
    await settle(tester);
    expect(find.byKey(const ValueKey('agent-dialog')), findsNothing);
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

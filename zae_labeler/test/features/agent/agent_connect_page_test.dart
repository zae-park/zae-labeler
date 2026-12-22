// test/features/agent/agent_connect_page_test.dart
//
// 에이전트 연결 화면: 열면 바로 연결을 켜고, 고른 앱에 맞는 방법 하나만 보여 준다.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/di/providers.dart';
import 'package:zae_labeler/src/features/agent/bridge/agent_bridge_transport.dart';
import 'package:zae_labeler/src/features/agent/logic/agent_install.dart';
import 'package:zae_labeler/src/features/agent/providers/agent_bridge_provider.dart';
import 'package:zae_labeler/src/features/agent/ui/agent_connect_page.dart';
import 'package:zae_labeler/src/platform_helpers/files/local_file_store.dart';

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
  @override
  void close() => events?.close();
  @override
  String assetUrl(String path) => 'https://example.test/$path';
  @override
  Future<(Uint8List, String)> downscaleImage(Uint8List bytes, String mimeType, {int maxSide = 1568}) async => (bytes, mimeType);
}

void main() {
  setUp(() => AgentBridgeController.retryInterval = const Duration(milliseconds: 10));

  Future<(ProviderContainer, _Transport)> pump(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
    SharedPreferences.setMockInitialValues(prefs);
    final sp = await SharedPreferences.getInstance();
    final transport = _Transport();
    final c = ProviderContainer(
      overrides: [
        storageHelperProvider.overrideWithValue(InMemoryStorageHelper()),
        localFileStoreProvider.overrideWithValue(MemoryLocalFileStore()),
        sharedPreferencesProvider.overrideWithValue(sp),
        agentBridgeTransportProvider.overrideWithValue(transport),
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
    expect(find.text('Waiting for your agent app'), findsOneWidget);

    transport.hello = const BridgeHello(port: 47821, version: '1', client: 'Claude Code');
    await settle(tester);
    expect(find.text('Connected to Claude Code'), findsOneWidget);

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
    await tester.pumpAndSettle();
    expect(find.text(install.setupCommand), findsOneWidget);
    expect(install.setupCommand, 'npx -y https://example.test/agent/zae-labeler-agent.tgz --setup https://example.test/agent/zae-labeler-agent.tgz');
    expect(find.text(install.claudeCodeFullCommand), findsOneWidget);
    expect(find.text(install.codexCommand), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('agent-with-skill')));
    await tester.tap(find.byKey(const ValueKey('agent-with-skill')));
    await tester.pumpAndSettle();
    expect(find.text(install.claudeCodeCommand), findsOneWidget);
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

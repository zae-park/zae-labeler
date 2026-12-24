@TestOn('vm')
library;

// test/features/agent/agent_setup_io_test.dart
//
// 데스크톱 자동 등록: 설치된 앱만 고치고, 다른 설정은 그대로 두며, 원본을 .bak으로 남긴다.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/features/agent/setup/agent_setup.dart';
import 'package:zae_labeler/src/features/agent/setup/agent_setup_io.dart';

void main() {
  late Directory home;
  setUp(() => home = Directory.systemTemp.createTempSync('agent-setup-'));
  tearDown(() => home.deleteSync(recursive: true));

  File f(String rel) => File('${home.path}/$rel');

  test('찾은 앱마다 등록하고, 없는 앱은 건드리지 않는다', () async {
    f('.config/Claude/claude_desktop_config.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"mcpServers":{"other":{"command":"x"}},"theme":"dark"}');
    Directory('${home.path}/.claude').createSync();
    f('.cursor/mcp.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"mcpServers":{"zae-labeler":{"command":"old"}}}');
    f('.codex/config.toml')
      ..createSync(recursive: true)
      ..writeAsStringSync('model = "o3"\n\n[mcp_servers.zae-labeler]\ncommand = "old"\n\n[other]\nk = 1\n');

    final setup = IoAgentSetup(home: home.path, platform: 'linux', xdgConfig: '${home.path}/.config');
    final r = {for (final x in await setup.run(packageUrl: 'https://e.test/a.tgz', skillMarkdown: 'SKILL')) x.id: x.status};

    expect(r, {
      'claude-desktop': AgentSetupStatus.added,
      'claude-code': AgentSetupStatus.added,
      'cursor': AgentSetupStatus.updated,
      'vscode': AgentSetupStatus.notFound,
      'codex': AgentSetupStatus.updated,
    });
    final claude = jsonDecode(f('.config/Claude/claude_desktop_config.json').readAsStringSync());
    expect(claude['theme'], 'dark');
    expect(claude['mcpServers']['other'], {'command': 'x'});
    expect(claude['mcpServers']['zae-labeler'], {
      'command': 'npx',
      'args': ['-y', 'https://e.test/a.tgz'],
    });
    expect(f('.config/Claude/claude_desktop_config.json.bak').existsSync(), isTrue);
    expect(jsonDecode(f('.claude.json').readAsStringSync())['mcpServers']['zae-labeler']['command'], 'npx');
    expect(f('.claude/skills/zae-labeler/SKILL.md').readAsStringSync(), 'SKILL');
    expect(Directory('${home.path}/.config/Code').existsSync(), isFalse);
    final toml = f('.codex/config.toml').readAsStringSync();
    expect(toml, contains('model = "o3"'));
    expect(toml, contains('[other]\nk = 1'));
    expect(toml, contains('args = ["-y", "https://e.test/a.tgz"]'));
    expect(toml, isNot(contains('"old"')));
  });

  test('Claude 확장이 있으면 설정 파일에 넣지 않고 예전 항목을 지운다', () async {
    Directory('${home.path}/.config/Claude/Claude Extensions/local.mcpb.zae-park.zae-labeler').createSync(recursive: true);
    f('.config/Claude/claude_desktop_config.json').writeAsStringSync('{"mcpServers":{"zae-labeler":{"command":"npx"},"other":{"command":"x"}}}');
    final r = await IoAgentSetup(home: home.path, platform: 'linux', xdgConfig: '${home.path}/.config').run(packageUrl: 'u', skillMarkdown: '');
    expect(r.firstWhere((x) => x.id == 'claude-desktop').status, AgentSetupStatus.extension);
    expect(jsonDecode(f('.config/Claude/claude_desktop_config.json').readAsStringSync())['mcpServers'], {
      'other': {'command': 'x'},
    });
  });

  test('VS Code는 servers + type stdio', () async {
    Directory('${home.path}/.config/Code/User').createSync(recursive: true);
    await IoAgentSetup(home: home.path, platform: 'linux', xdgConfig: '${home.path}/.config').run(packageUrl: 'u', skillMarkdown: '');
    final j = jsonDecode(f('.config/Code/User/mcp.json').readAsStringSync());
    expect(j['servers']['zae-labeler'], {
      'type': 'stdio',
      'command': 'npx',
      'args': ['-y', 'u'],
    });
  });

  test('깨진 JSON은 고치지 않고 실패로 알린다', () async {
    f('.cursor/mcp.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{oops');
    final r = await IoAgentSetup(home: home.path, platform: 'linux', xdgConfig: '${home.path}/.config').run(packageUrl: 'u', skillMarkdown: '');
    expect(r.firstWhere((x) => x.id == 'cursor').status, AgentSetupStatus.failed);
    expect(f('.cursor/mcp.json').readAsStringSync(), '{oops');
  });

  test('Codex 설정 파일이 비었으면 블록만 쓴다', () {
    expect(upsertCodexToml('', ['-y', 'u']), '[mcp_servers.zae-labeler]\ncommand = "npx"\nargs = ["-y", "u"]\n');
  });

  test('연결 해제: zae-labeler 등록과 스킬만 빼고 다른 설정은 그대로 둔다', () async {
    f('.config/Claude/claude_desktop_config.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"mcpServers":{"other":{"command":"x"}},"theme":"dark"}');
    Directory('${home.path}/.claude').createSync();
    f('.cursor/mcp.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"mcpServers":{"other":{"command":"y"}}}');
    f('.codex/config.toml')
      ..createSync(recursive: true)
      ..writeAsStringSync('model = "o3"\n\n[other]\nk = 1\n');
    final setup = IoAgentSetup(home: home.path, platform: 'linux', xdgConfig: '${home.path}/.config');
    await setup.run(packageUrl: 'https://e.test/a.tgz', skillMarkdown: 'SKILL');

    final r = {for (final x in await setup.remove()) x.id: x.status};
    expect(r, {
      'claude-desktop': AgentSetupStatus.removed,
      'claude-code': AgentSetupStatus.removed,
      'cursor': AgentSetupStatus.removed,
      'vscode': AgentSetupStatus.notFound,
      'codex': AgentSetupStatus.removed,
    });
    expect(jsonDecode(f('.config/Claude/claude_desktop_config.json').readAsStringSync()), {
      'mcpServers': {
        'other': {'command': 'x'},
      },
      'theme': 'dark',
    });
    expect(jsonDecode(f('.cursor/mcp.json').readAsStringSync())['mcpServers'], {
      'other': {'command': 'y'},
    });
    expect(jsonDecode(f('.claude.json').readAsStringSync())['mcpServers'], isEmpty);
    expect(Directory('${home.path}/.claude/skills/zae-labeler').existsSync(), isFalse);
    expect(f('.codex/config.toml').readAsStringSync(), 'model = "o3"\n\n[other]\nk = 1\n');

    // 다시 하면 등록돼 있지 않음, Claude 확장은 직접 지우라고 알림
    Directory('${home.path}/.config/Claude/Claude Extensions/local.mcpb.zae-park.zae-labeler').createSync(recursive: true);
    final again = {for (final x in await setup.remove()) x.id: x.status};
    expect(again['cursor'], AgentSetupStatus.notRegistered);
    expect(again['claude-desktop'], AgentSetupStatus.extension);
  });

  test('Codex 블록 빼기: 앞뒤 표는 그대로, 블록만 있으면 빈 파일', () {
    expect(removeCodexToml('a = 1\n'), isNull);
    expect(removeCodexToml('[mcp_servers.zae-labeler]\ncommand = "npx"\n'), '');
    expect(removeCodexToml('a = 1\n\n[mcp_servers."zae-labeler"]\ncommand = "npx"\n\n[b]\nx = 2\n'), 'a = 1\n\n[b]\nx = 2\n');
  });
}

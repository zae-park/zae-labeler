// lib/src/features/agent/setup/agent_setup_io.dart
import 'dart:convert';
import 'dart:io';

import 'agent_setup.dart';

AgentSetup? createAgentSetup() => (Platform.isWindows || Platform.isMacOS || Platform.isLinux) ? IoAgentSetup() : null;

const String agentSetupServerName = 'zae-labeler';

class _Target {
  final String id, name;
  final String dir, file;

  /// 'mcpServers' | 'servers'(VS Code) | 'toml'(Codex)
  final String kind;
  final bool skill;
  const _Target(this.id, this.name, this.dir, this.file, this.kind, {this.skill = false});
}

class IoAgentSetup implements AgentSetup {
  /// 테스트용: 홈 폴더·운영체제·앱 데이터 폴더를 바꿀 수 있습니다.
  final String home;
  final String platform;
  final String? appData;
  final String? xdgConfig;

  IoAgentSetup({String? home, String? platform, String? appData, String? xdgConfig})
    : home = home ?? (Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'] ?? ''),
      platform = platform ?? Platform.operatingSystem,
      appData = appData ?? Platform.environment['APPDATA'],
      xdgConfig = xdgConfig ?? Platform.environment['XDG_CONFIG_HOME'];

  String _join(List<String> parts) => parts.join(Platform.pathSeparator);

  String get _data => switch (platform) {
    'macos' => _join([home, 'Library', 'Application Support']),
    'windows' => appData ?? _join([home, 'AppData', 'Roaming']),
    _ => xdgConfig ?? _join([home, '.config']),
  };

  List<_Target> get _targets => [
    _Target('claude-desktop', 'Claude', _join([_data, 'Claude']), _join([_data, 'Claude', 'claude_desktop_config.json']), 'mcpServers'),
    _Target('claude-code', 'Claude Code', _join([home, '.claude']), _join([home, '.claude.json']), 'mcpServers', skill: true),
    _Target('cursor', 'Cursor', _join([home, '.cursor']), _join([home, '.cursor', 'mcp.json']), 'mcpServers'),
    _Target('vscode', 'VS Code (GitHub Copilot)', _join([_data, 'Code', 'User']), _join([_data, 'Code', 'User', 'mcp.json']), 'servers'),
    _Target('codex', 'Codex', _join([home, '.codex']), _join([home, '.codex', 'config.toml']), 'toml'),
  ];

  bool get _hasClaudeExtension {
    try {
      return Directory(_join([_data, 'Claude', 'Claude Extensions'])).listSync().any((e) => e.path.toLowerCase().contains('zae-labeler'));
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> hasNode() async {
    try {
      final r = await Process.run('npx', ['--version'], runInShell: true).timeout(const Duration(seconds: 10));
      return r.exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<AgentSetupResult>> run({required String packageUrl, required String skillMarkdown}) async {
    final args = ['-y', packageUrl];
    final out = <AgentSetupResult>[];
    for (final t in _targets) {
      if (!Directory(t.dir).existsSync() && !File(t.file).existsSync()) {
        out.add(AgentSetupResult(id: t.id, name: t.name, status: AgentSetupStatus.notFound));
        continue;
      }
      try {
        final file = File(t.file);
        // Claude 확장으로 이미 연결돼 있으면 설정 파일에 또 넣지 않고, 예전 항목은 지웁니다(같은 도구가 두 번 뜸).
        if (t.id == 'claude-desktop' && _hasClaudeExtension) {
          if (file.existsSync()) {
            final text = file.readAsStringSync().trim();
            final j = text.isEmpty ? null : jsonDecode(text);
            final servers = j is Map<String, dynamic> ? j['mcpServers'] : null;
            if (servers is Map<String, dynamic> && servers.remove(agentSetupServerName) != null) {
              _write(file, '${const JsonEncoder.withIndent('  ').convert(j)}\n');
            }
          }
          out.add(AgentSetupResult(id: t.id, name: t.name, status: AgentSetupStatus.extension));
          continue;
        }
        final bool existed;
        if (t.kind == 'toml') {
          final text = file.existsSync() ? file.readAsStringSync() : '';
          existed = _tomlHeader.hasMatch(text);
          _write(file, upsertCodexToml(text, args));
        } else {
          final text = file.existsSync() ? file.readAsStringSync().trim() : '';
          final decoded = text.isEmpty ? <String, dynamic>{} : jsonDecode(text);
          if (decoded is! Map<String, dynamic>) throw const FormatException('not a JSON object');
          final raw = decoded[t.kind];
          final servers = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
          existed = servers.containsKey(agentSetupServerName);
          servers[agentSetupServerName] = t.kind == 'servers' ? {'type': 'stdio', 'command': 'npx', 'args': args} : {'command': 'npx', 'args': args};
          decoded[t.kind] = servers;
          _write(file, '${const JsonEncoder.withIndent('  ').convert(decoded)}\n');
        }
        if (t.skill) {
          final dir = Directory(_join([home, '.claude', 'skills', agentSetupServerName]))..createSync(recursive: true);
          File(_join([dir.path, 'SKILL.md'])).writeAsStringSync(skillMarkdown);
        }
        out.add(AgentSetupResult(id: t.id, name: t.name, status: existed ? AgentSetupStatus.updated : AgentSetupStatus.added));
      } catch (e) {
        out.add(AgentSetupResult(id: t.id, name: t.name, status: AgentSetupStatus.failed, error: '$e'));
      }
    }
    return out;
  }

  @override
  Future<List<AgentSetupResult>> remove() async {
    final out = <AgentSetupResult>[];
    for (final t in _targets) {
      if (!Directory(t.dir).existsSync() && !File(t.file).existsSync()) {
        out.add(AgentSetupResult(id: t.id, name: t.name, status: AgentSetupStatus.notFound));
        continue;
      }
      try {
        final file = File(t.file);
        var removed = false;
        if (file.existsSync()) {
          final text = file.readAsStringSync();
          if (t.kind == 'toml') {
            final next = removeCodexToml(text);
            if (next != null) {
              _write(file, next);
              removed = true;
            }
          } else if (text.trim().isNotEmpty) {
            final decoded = jsonDecode(text);
            if (decoded is! Map<String, dynamic>) throw const FormatException('not a JSON object');
            final servers = decoded[t.kind];
            if (servers is Map<String, dynamic> && servers.remove(agentSetupServerName) != null) {
              _write(file, '${const JsonEncoder.withIndent('  ').convert(decoded)}\n');
              removed = true;
            }
          }
        }
        if (t.skill) {
          final dir = Directory(_join([home, '.claude', 'skills', agentSetupServerName]));
          if (dir.existsSync()) {
            dir.deleteSync(recursive: true);
            removed = true;
          }
        }
        final status = t.id == 'claude-desktop' && _hasClaudeExtension
            ? AgentSetupStatus.extension
            : (removed ? AgentSetupStatus.removed : AgentSetupStatus.notRegistered);
        out.add(AgentSetupResult(id: t.id, name: t.name, status: status));
      } catch (e) {
        out.add(AgentSetupResult(id: t.id, name: t.name, status: AgentSetupStatus.failed, error: '$e'));
      }
    }
    return out;
  }

  @override
  Future<bool> openClaudeExtension(String mcpbUrl) async {
    final client = HttpClient();
    try {
      final req = await client.getUrl(Uri.parse(mcpbUrl));
      final resp = await req.close();
      if (resp.statusCode != 200) return false;
      final dir = await Directory.systemTemp.createTemp('zae-labeler-');
      final file = File(_join([dir.path, 'zae-labeler.mcpb']));
      await resp.pipe(file.openWrite());
      final r = switch (platform) {
        'windows' => await Process.run('cmd', ['/c', 'start', '', file.path]),
        'macos' => await Process.run('open', [file.path]),
        _ => await Process.run('xdg-open', [file.path]),
      };
      return r.exitCode == 0;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  void _write(File file, String text) {
    file.parent.createSync(recursive: true);
    if (file.existsSync()) file.copySync('${file.path}.bak');
    file.writeAsStringSync(text);
  }
}

final _tomlHeader = RegExp('^\\[mcp_servers\\.(?:$agentSetupServerName|"$agentSetupServerName")\\]\\s*\$', multiLine: true);

String _tomlString(String s) => '"${s.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';

/// Codex config.toml에 [mcp_servers.zae-labeler] 블록을 넣거나 바꿉니다(다른 표는 그대로).
String upsertCodexToml(String text, List<String> args) {
  final block = '[mcp_servers.$agentSetupServerName]\ncommand = "npx"\nargs = [${args.map(_tomlString).join(', ')}]\n';
  final m = _tomlHeader.firstMatch(text);
  if (m == null) {
    final sep = text.isEmpty ? '' : (text.endsWith('\n') ? '\n' : '\n\n');
    return '$text$sep$block';
  }
  final rest = text.substring(m.end);
  final next = RegExp(r'^\[', multiLine: true).firstMatch(rest);
  final end = next == null ? text.length : m.end + next.start;
  return '${text.substring(0, m.start)}$block${next == null ? '' : '\n'}${text.substring(end)}';
}

/// Codex config.toml에서 [mcp_servers.zae-labeler] 블록을 뺍니다(다른 표는 그대로). 없으면 null.
String? removeCodexToml(String text) {
  final m = _tomlHeader.firstMatch(text);
  if (m == null) return null;
  final rest = text.substring(m.end);
  final next = RegExp(r'^\[', multiLine: true).firstMatch(rest);
  final end = next == null ? text.length : m.end + next.start;
  final out = '${text.substring(0, m.start)}${text.substring(end)}'.replaceAll(RegExp(r'\n{3,}'), '\n\n');
  return out.trim().isEmpty ? '' : '${out.trimRight()}\n';
}

// lib/src/features/agent/domain/agent_app_names.dart

/// MCP clientInfo.name을 사람이 아는 앱 이름으로(모르는 이름은 그대로).
String agentAppName(String client) {
  final c = client.toLowerCase();
  if (c.contains('claude-code') || c.contains('claude code')) return 'Claude Code';
  if (c.startsWith('claude')) return 'Claude';
  if (c.contains('cursor')) return 'Cursor';
  if (c.contains('visual studio code') || c.contains('vscode') || c.contains('copilot')) return 'VS Code';
  if (c.contains('codex')) return 'Codex';
  return client;
}

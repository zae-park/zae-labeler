// lib/src/features/agent/domain/agent_install.dart
//
// 에이전트 앱마다 브릿지(zae-labeler-agent)를 등록하는 방법.
// 브릿지 패키지는 이 사이트의 `agent/` 아래에 함께 배포됩니다(npm 레지스트리에 올리지 않음).
import 'dart:convert';

const String agentServerName = 'zae-labeler';
const String agentPackagePath = 'agent/zae-labeler-agent.tgz';
const String agentMcpbPath = 'agent/zae-labeler.mcpb';

class AgentInstall {
  /// 브릿지 패키지 주소(npx로 실행)
  final String packageUrl;

  /// Claude Desktop 확장 파일 주소
  final String mcpbUrl;

  const AgentInstall({required this.packageUrl, required this.mcpbUrl});

  factory AgentInstall.fromAssetUrl(String Function(String path) assetUrl) =>
      AgentInstall(packageUrl: assetUrl(agentPackagePath), mcpbUrl: assetUrl(agentMcpbPath));

  List<String> get args => ['-y', packageUrl];

  /// 대부분의 앱이 쓰는 `mcpServers` 설정 조각
  String get jsonConfig => const JsonEncoder.withIndent('  ').convert({
    'mcpServers': {
      agentServerName: {'command': 'npx', 'args': args},
    },
  });

  String get claudeCodeCommand => 'claude mcp add --transport stdio $agentServerName -- npx -y $packageUrl';

  /// 라벨링 지침을 Claude Code 스킬(~/.claude/skills/zae-labeler/SKILL.md)로 설치
  String get claudeCodeSkillCommand => 'npx -y $packageUrl --install-skill';

  /// MCP 등록 + 작업 지침(스킬) 설치를 한 줄로
  String get claudeCodeFullCommand => '$claudeCodeCommand && $claudeCodeSkillCommand';

  /// 이 PC의 에이전트 앱(Claude 데스크톱·Claude Code·Cursor·VS Code·Codex)을 찾아 한 번에 등록
  String get setupCommand => 'npx -y $packageUrl --setup $packageUrl';

  /// 연결 해제: 이 PC의 에이전트 앱에서 등록을 모두 뺌
  String get removeCommand => 'npx -y $packageUrl --remove';

  String get codexCommand => 'codex mcp add $agentServerName -- npx -y $packageUrl';

  /// Cursor 설치 딥링크
  Uri get cursorDeepLink => Uri.parse(
    'cursor://anysphere.cursor-deeplink/mcp/install?name=$agentServerName'
    '&config=${Uri.encodeQueryComponent(base64Encode(utf8.encode(jsonEncode({'command': 'npx', 'args': args}))))}',
  );

  /// VS Code 설치 딥링크
  Uri get vscodeDeepLink => Uri.parse('vscode:mcp/install?${Uri.encodeComponent(jsonEncode({'name': agentServerName, 'command': 'npx', 'args': args}))}');
}

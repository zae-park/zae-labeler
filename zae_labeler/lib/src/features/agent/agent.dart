// lib/src/features/agent/agent.dart
//
// agent 기능의 공개 진입점: PC 에이전트(MCP) 연결.
// 다른 기능은 이 파일만 불러옵니다(내부 파일을 직접 부르면 check_layers가 실패). 밖에 새 이름이 필요하면 여기에 추가하세요.
export 'application/agent_bridge_provider.dart'
    show AgentBridgeStatus, agentBridgeProvider, agentBridgeTransportProvider, agentToolHandlerProvider, howToIndexProvider;
export 'domain/how_to.dart' show HowToIndex, HowToDoc;
export 'presentation/agent_connect_page.dart' show AgentConnectButton, AgentRailItem, showAgentConnectDialog;
export 'presentation/agent_proposal_host.dart' show AgentProposalHost;

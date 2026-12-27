// lib/src/features/autolabel/application/ask_ai_provider.dart
//
// "AI에게 묻기" 대화 상태(프로젝트마다). 대화는 앱을 연 동안 메모리에만 두고, 로그아웃하면 지웁니다.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../agent/agent.dart';
import '../../project/project.dart';
import '../data/claude_chat.dart';
import '../data/claude_labeler.dart' show ClaudeError, ClaudeErrorKind;
import 'auto_label_provider.dart';

@immutable
class AskAiMessage {
  final bool fromUser;
  final String text;

  /// 답하면서 쓴 도구(사람이 읽는 이름으로 보여 줌)
  final List<String> tools;
  final bool truncated;

  const AskAiMessage.user(this.text) : fromUser = true, tools = const [], truncated = false;
  const AskAiMessage.assistant(this.text, {this.tools = const [], this.truncated = false}) : fromUser = false;
}

@immutable
class AskAiState {
  final List<AskAiMessage> messages;
  final bool busy;

  /// 지금 쓰는 도구(진행 표시)
  final String? tool;
  final ClaudeError? error;

  /// 실패한 질문(다시 시도용)
  final String? failedQuestion;

  const AskAiState({this.messages = const [], this.busy = false, this.tool, this.error, this.failedQuestion});
}

/// Claude가 쓸 수 있는 도구(읽기만)
const askAiReadOnlyTools = {'project_status', 'get_project', 'get_quality', 'recent_activity', 'list_items', 'how_to'};

/// 대화 객체를 만드는 곳(테스트에서 바꿈)
typedef CreateChat = Future<ClaudeChat> Function(Ref ref, {required String projectId, required String language});

final askAiChatFactoryProvider = Provider<CreateChat>((ref) => _createChat);

Future<ClaudeChat> _createChat(Ref ref, {required String projectId, required String language}) async {
  final settings = ref.read(autoLabelSettingsProvider);
  final project = (await ref.read(projectListProvider.future)).where((p) => p.id == projectId).firstOrNull;
  if (project == null) throw const ClaudeError(ClaudeErrorKind.other, 'The project is not open.');
  final handler = ref.read(agentToolHandlerProvider);
  return ClaudeChat(
    client: ref.read(autoLabelHttpClientProvider),
    apiKey: settings.apiKey,
    model: settings.model,
    project: project,
    language: language,
    runTool: (name, input) async {
      if (!askAiReadOnlyTools.contains(name)) throw ClaudeToolFailure('Unknown tool "$name".');
      // how_to는 프로젝트와 상관없고, 앱 언어 글을 먼저 찾습니다.
      final args = name == 'how_to' ? {'lang': language, ...input} : {...input, 'project_id': projectId};
      final r = await handler.call(name, args);
      final text = [
        for (final c in (r['content'] as List? ?? const []))
          if (c is Map && c['type'] == 'text') c['text'],
      ].join('\n');
      if (r['isError'] == true) throw ClaudeToolFailure(text);
      return text;
    },
  );
}

class AskAiController extends Notifier<AskAiState> {
  AskAiController(this.projectId);
  final String projectId;

  ClaudeChat? _chat;
  String? _chatFor; // 키·모델·언어가 바뀌면 새 대화

  @override
  AskAiState build() {
    // 키·모델이 바뀌면 이어서 묻지 않고 대화를 새로 시작합니다(키를 지우면 대화도 지움).
    ref.listen(autoLabelSettingsProvider, (prev, next) {
      if (prev?.apiKey != next.apiKey || prev?.model != next.model) _chat = null;
      if (!next.hasKey) state = const AskAiState();
    });
    return const AskAiState();
  }

  Future<void> ask(String question, {required String language}) async {
    final q = question.trim();
    if (q.isEmpty || state.busy) return;
    final settings = ref.read(autoLabelSettingsProvider);
    final key = '${settings.apiKey.hashCode}/${settings.model}/$language';
    final history = [...state.messages, AskAiMessage.user(q)];
    state = AskAiState(messages: history, busy: true);
    try {
      if (_chat == null || _chatFor != key) {
        _chat = await ref.read(askAiChatFactoryProvider)(ref, projectId: projectId, language: language);
        _chatFor = key;
        // 새 대화 객체는 앞의 대화를 모르므로, 화면에 남은 대화는 지웁니다.
        if (state.messages.length > 1) state = AskAiState(messages: [AskAiMessage.user(q)], busy: true);
      }
      final reply = await _chat!.ask(
        q,
        onTool: (t) => state = AskAiState(messages: state.messages, busy: true, tool: t),
      );
      state = AskAiState(
        messages: [
          ...state.messages,
          AskAiMessage.assistant(reply.text, tools: reply.tools, truncated: reply.truncated),
        ],
      );
    } on ClaudeError catch (e) {
      state = AskAiState(messages: state.messages.sublist(0, state.messages.length - 1), error: e, failedQuestion: q);
    } catch (e) {
      state = AskAiState(messages: state.messages.sublist(0, state.messages.length - 1), error: ClaudeError(ClaudeErrorKind.other, '$e'), failedQuestion: q);
    }
  }

  void reset() {
    _chat = null;
    state = const AskAiState();
  }
}

final askAiProvider = NotifierProvider.family<AskAiController, AskAiState, String>(AskAiController.new);

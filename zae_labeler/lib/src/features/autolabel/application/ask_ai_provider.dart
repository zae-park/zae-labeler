// lib/src/features/autolabel/application/ask_ai_provider.dart
//
// "AI에게 묻기" 대화 상태(프로젝트마다). 대화는 앱을 연 동안 메모리에만 두고, 로그아웃하면 지웁니다.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../agent/agent.dart';
import '../../project/project.dart';
import '../data/claude_chat.dart';
import '../data/claude_labeler.dart' show ClaudeError, ClaudeErrorKind, autoLabelSupportsMode;
import '../../label/label.dart';
import '../../review/review.dart';
import 'ask_ai_actions.dart';
import 'auto_label_provider.dart';

@immutable
class AskAiMessage {
  final bool fromUser;
  final String text;

  /// 답하면서 쓴 도구(사람이 읽는 이름으로 보여 줌)
  final List<String> tools;
  final bool truncated;

  /// 확인하면 실행할 제안(AI 4단계)
  final List<AiAction> actions;

  const AskAiMessage.user(this.text) : fromUser = true, tools = const [], truncated = false, actions = const [];
  const AskAiMessage.assistant(this.text, {this.tools = const [], this.truncated = false, this.actions = const []}) : fromUser = false;

  AskAiMessage withAction(AiAction a) =>
      AskAiMessage.assistant(text, tools: tools, truncated: truncated, actions: [for (final x in actions) x.id == a.id ? a : x]);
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

/// Claude가 쓸 수 있는 도구(읽기만). 그 밖에 propose_action은 제안 카드만 만듭니다.
const askAiReadOnlyTools = {'project_status', 'get_project', 'get_quality', 'recent_activity', 'list_items', 'how_to'};

/// 제안을 받아 카드로 만들고 Claude에게 돌려줄 결과 글을 돌려줍니다.
typedef ProposeAction = Future<String> Function(Map<String, dynamic> input);

/// 대화 객체를 만드는 곳(테스트에서 바꿈)
typedef CreateChat = Future<ClaudeChat> Function(Ref ref, {required String projectId, required String language, ProposeAction? propose});

final askAiChatFactoryProvider = Provider<CreateChat>((ref) => _createChat);

Future<ClaudeChat> _createChat(Ref ref, {required String projectId, required String language, ProposeAction? propose}) async {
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
      if (name == 'propose_action' && propose != null) return propose(input);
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

  /// 지금 답에서 받은 제안
  final _proposed = <AiAction>[];
  var _nextActionId = 0;

  Future<String> _propose(Map<String, dynamic> input) async {
    if (_proposed.length >= aiActionMaxPerReply) throw const ClaudeToolFailure('At most $aiActionMaxPerReply proposals per answer.');
    final project = (await ref.read(projectListProvider.future)).where((p) => p.id == projectId).firstOrNull;
    if (project == null) throw const ClaudeToolFailure('The project is not open.');
    final stats = computeProjectStats(project, await ref.read(labelUseCasesProvider).loadAll(project.id));
    try {
      final a = parseAiAction(_nextActionId++, input, project, stats, canAutoLabel: autoLabelSupportsMode(project.mode));
      _proposed.add(a);
      return jsonEncode({
        'shown_to_user': true,
        'done': false,
        if (a.itemIds.isNotEmpty) 'items': a.itemIds.length,
        if (a.skipped > 0) 'skipped': a.skipped,
        'note': 'The user sees a card with a confirm button. Nothing has changed yet.',
      });
    } on AiActionError catch (e) {
      throw ClaudeToolFailure(e.message);
    }
  }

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
        _chat = await ref.read(askAiChatFactoryProvider)(ref, projectId: projectId, language: language, propose: _propose);
        _chatFor = key;
        // 새 대화 객체는 앞의 대화를 모르므로, 화면에 남은 대화는 지웁니다.
        if (state.messages.length > 1) state = AskAiState(messages: [AskAiMessage.user(q)], busy: true);
      }
      _proposed.clear();
      final reply = await _chat!.ask(
        q,
        onTool: (t) => state = AskAiState(messages: state.messages, busy: true, tool: t),
      );
      state = AskAiState(
        messages: [
          ...state.messages,
          AskAiMessage.assistant(reply.text, tools: reply.tools, truncated: reply.truncated, actions: List.unmodifiable(_proposed)),
        ],
      );
      _proposed.clear();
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

  AiAction? _find(int actionId) {
    for (final m in state.messages) {
      for (final a in m.actions) {
        if (a.id == actionId) return a;
      }
    }
    return null;
  }

  void _update(AiAction a) {
    state = AskAiState(
      messages: [for (final m in state.messages) m.actions.any((x) => x.id == a.id) ? m.withAction(a) : m],
      busy: state.busy,
      tool: state.tool,
      error: state.error,
      failedQuestion: state.failedQuestion,
    );
  }

  /// 사용자가 확인을 눌렀을 때. 검수 표시는 여기서 저장하고, 화면을 여는 동작은 화면이 연 뒤 [markDone]을 부릅니다.
  Future<bool> confirm(int actionId) async {
    final a = _find(actionId);
    if (a == null || a.state != AiActionState.pending) return false;
    if (!a.isReview) {
      _update(a.withState(AiActionState.done));
      return true;
    }
    try {
      await ref.read(projectListProvider.notifier).setReviewMarks(projectId, a.marks);
      ref.invalidate(reviewLabelsProvider(projectId));
      _update(a.withState(AiActionState.done));
      return true;
    } catch (e) {
      debugPrint('⚠️ [AskAi] action failed: $e');
      _update(a.withState(AiActionState.failed));
      return false;
    }
  }

  void dismiss(int actionId) {
    final a = _find(actionId);
    if (a != null && a.state == AiActionState.pending) _update(a.withState(AiActionState.dismissed));
  }
}

final askAiProvider = NotifierProvider.family<AskAiController, AskAiState, String>(AskAiController.new);

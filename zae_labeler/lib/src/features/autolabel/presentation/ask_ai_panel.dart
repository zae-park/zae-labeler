// lib/src/features/autolabel/presentation/ask_ai_panel.dart
//
// "AI에게 묻기" 패널: 넓은 화면은 오른쪽 옆 패널, 좁은 화면은 아래에서 올라오는 시트.
// 키가 없으면 키 입력부터, 대화가 비어 있으면 질문 예시를 보여 줍니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../core/models/project/project_model.dart';
import '../../label/label.dart';
import '../../review/review.dart';
import '../application/ask_ai_actions.dart';
import '../application/ask_ai_provider.dart';
import '../application/auto_label_provider.dart';
import '../data/claude_labeler.dart';
import '../../cloud/cloud.dart' show FeedbackTopic, showFeedbackDialog;
import 'auto_label_dialog.dart' show showAutoLabelDialog;

class AskAiButton extends StatelessWidget {
  final Project project;
  const AskAiButton({super.key, required this.project});

  @override
  Widget build(BuildContext context) => IconButton(
    key: const ValueKey('ask-ai'),
    icon: const Icon(Icons.forum_outlined),
    tooltip: context.l10n.askAi_title,
    onPressed: () => showAskAiPanel(context, project),
  );
}

/// 넓은 화면(가로 900 이상)은 오른쪽 옆 패널로, 그 밖은 아래 시트로 엽니다.
Future<void> showAskAiPanel(BuildContext context, Project project) {
  if (MediaQuery.sizeOf(context).width >= 900) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: context.l10n.common_close,
      barrierColor: Colors.black26,
      pageBuilder: (context, _, _) => Align(
        alignment: Alignment.centerRight,
        child: Material(
          elevation: 8,
          child: SizedBox(
            width: 440,
            height: double.infinity,
            child: SafeArea(child: AskAiPanel(project: project)),
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: AskAiPanel(project: project),
    ),
  );
}

class AskAiPanel extends ConsumerStatefulWidget {
  final Project project;
  const AskAiPanel({super.key, required this.project});

  @override
  ConsumerState<AskAiPanel> createState() => _AskAiPanelState();
}

class _AskAiPanelState extends ConsumerState<AskAiPanel> {
  final _input = TextEditingController();
  final _key = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _key.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _ask(String q) async {
    if (q.trim().isEmpty) return;
    _input.clear();
    final lang = Localizations.localeOf(context).languageCode;
    _scrollToEnd();
    await ref.read(askAiProvider(widget.project.id).notifier).ask(q, language: lang);
    _scrollToEnd();
  }

  /// 제안 카드의 실행 버튼: 검수 표시는 저장하고, 화면을 여는 동작은 패널을 닫고 엽니다.
  Future<void> _run(AiAction a) async {
    final l = context.l10n;
    final n = ref.read(askAiProvider(widget.project.id).notifier);
    final project = ref.read(projectByIdProvider(widget.project.id)) ?? widget.project;
    switch (a.kind) {
      case AiActionKind.openItem:
        final index = reviewUnitsOf(project).indexWhere((u) => u.$1 == a.itemIds.first);
        if (index < 0 || !await n.confirm(a.id) || !mounted) return;
        final nav = Navigator.of(context);
        nav.pop(); // 패널 닫기
        await nav.push(
          MaterialPageRoute<void>(
            builder: (_) => LabelingPage(project: project, initialIndex: index),
          ),
        );
      case AiActionKind.autoLabel:
        if (!await n.confirm(a.id) || !mounted) return;
        await showAutoLabelDialog(context, project);
      case AiActionKind.requestFeature:
        if (!await n.confirm(a.id) || !mounted) return;
        await showFeedbackDialog(context, topic: FeedbackTopic.ai, initialText: a.note);
      case AiActionKind.approve || AiActionKind.needsFix || AiActionKind.clearMark:
        final ok = await n.confirm(a.id);
        if (!mounted) return;
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(ok ? l.askAi_actDone : l.askAi_actFailed)));
    }
  }

  void _scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
  });

  String _toolName(AppLocalizations l, String tool) => switch (tool) {
    'project_status' => l.askAi_toolStatus,
    'get_project' => l.askAi_toolProject,
    'get_quality' => l.askAi_toolQuality,
    'recent_activity' => l.askAi_toolActivity,
    'list_items' => l.askAi_toolItems,
    'how_to' => l.askAi_toolHowTo,
    'propose_action' => l.askAi_toolPropose,
    _ => tool,
  };

  String _errorText(AppLocalizations l, ClaudeError e) => switch (e.kind) {
    ClaudeErrorKind.auth => l.askAi_errorAuth,
    ClaudeErrorKind.network => l.askAi_errorNetwork,
    ClaudeErrorKind.rateLimit || ClaudeErrorKind.overloaded => l.askAi_errorBusy,
    ClaudeErrorKind.refusal => l.askAi_errorRefusal,
    ClaudeErrorKind.other => l.askAi_error(e.message),
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final settings = ref.watch(autoLabelSettingsProvider);
    final state = ref.watch(askAiProvider(widget.project.id));

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
      child: Row(
        children: [
          Icon(Icons.forum_outlined, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.askAi_title, style: theme.textTheme.titleMedium),
                Text('${widget.project.name} · ${autoLabelModelName(settings.model)}', style: muted, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (state.messages.isNotEmpty)
            IconButton(
              key: const ValueKey('ask-ai-new'),
              tooltip: l.askAi_new,
              icon: const Icon(Icons.add_comment_outlined),
              onPressed: state.busy ? null : () => ref.read(askAiProvider(widget.project.id).notifier).reset(),
            ),
          IconButton(tooltip: l.common_close, icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.of(context).maybePop()),
        ],
      ),
    );

    if (!settings.hasKey) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.askAi_keyNeeded, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('ask-ai-key'),
                  controller: _key,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(labelText: l.ai_keyLabel, hintText: 'sk-ant-…'),
                  onSubmitted: (_) => _saveKey(),
                ),
                const SizedBox(height: 6),
                Text(l.ai_keyHelp, style: muted),
                const SizedBox(height: 12),
                FilledButton(key: const ValueKey('ask-ai-save-key'), onPressed: _saveKey, child: Text(l.askAi_saveKey)),
              ],
            ),
          ),
        ],
      );
    }

    final suggestions = [l.askAi_q1, l.askAi_q2, l.askAi_q3, l.askAi_q4, l.askAi_q5];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const Divider(height: 1),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            children: [
              if (state.messages.isEmpty) ...[
                Text(l.askAi_intro, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 8),
                // 무엇이 보내지는지 질문 예시보다 먼저 보이게
                Text(l.askAi_privacy, style: muted),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (i, q) in suggestions.indexed)
                      ActionChip(key: ValueKey('ask-ai-suggest-$i'), label: Text(q), onPressed: state.busy ? null : () => _ask(q)),
                  ],
                ),
              ],
              for (final m in state.messages) ...[
                _Bubble(message: m, toolsLabel: m.tools.isEmpty ? null : l.askAi_usedTools(_tools(l, m.tools))),
                for (final a in m.actions)
                  _ActionCard(action: a, onRun: () => _run(a), onDismiss: () => ref.read(askAiProvider(widget.project.id).notifier).dismiss(a.id)),
              ],
              if (state.busy)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          state.tool == null ? l.askAi_thinking : l.askAi_usingTool(_toolName(l, state.tool!)),
                          key: const ValueKey('ask-ai-busy'),
                          style: muted,
                        ),
                      ),
                    ],
                  ),
                ),
              if (state.error case final e?)
                Card(
                  key: const ValueKey('ask-ai-error'),
                  color: theme.colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_errorText(l, e), style: TextStyle(color: theme.colorScheme.onErrorContainer)),
                        if (state.failedQuestion case final q?)
                          TextButton(key: const ValueKey('ask-ai-retry'), onPressed: () => _ask(q), child: Text(l.common_retry)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('ask-ai-input'),
                  controller: _input,
                  enabled: !state.busy,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  decoration: InputDecoration(hintText: l.askAi_hint),
                  onSubmitted: _ask,
                ),
              ),
              const SizedBox(width: 4),
              IconButton.filled(
                key: const ValueKey('ask-ai-send'),
                tooltip: l.askAi_send,
                icon: const Icon(Icons.send_rounded),
                onPressed: state.busy ? null : () => _ask(_input.text),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _tools(AppLocalizations l, List<String> tools) => {for (final t in tools) _toolName(l, t)}.join(', ');

  Future<void> _saveKey() async {
    final key = _key.text.trim();
    if (key.isEmpty) return;
    final settings = ref.read(autoLabelSettingsProvider);
    await ref.read(autoLabelSettingsProvider.notifier).save(apiKey: key, model: settings.model);
    _key.clear();
  }
}

class _Bubble extends StatelessWidget {
  final AskAiMessage message;
  final String? toolsLabel;
  const _Bubble({required this.message, this.toolsLabel});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = message.fromUser;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: user ? theme.colorScheme.primaryContainer : theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(message.text, key: ValueKey(user ? 'ask-ai-q' : 'ask-ai-a')),
              if (message.truncated) Text(context.l10n.askAi_truncated, style: muted),
              if (toolsLabel != null) ...[const SizedBox(height: 6), Text(toolsLabel!, style: muted)],
            ],
          ),
        ),
      ),
    );
  }
}

/// AI 제안 카드: 무엇을 할지 보여 주고, 사용자가 눌러야 실행합니다.
class _ActionCard extends StatelessWidget {
  final AiAction action;
  final VoidCallback onRun;
  final VoidCallback onDismiss;
  const _ActionCard({required this.action, required this.onRun, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final a = action;
    final n = a.itemIds.length;
    final (icon, title) = switch (a.kind) {
      AiActionKind.approve => (Icons.verified_rounded, l.askAi_actApprove(n)),
      AiActionKind.needsFix => (Icons.flag_rounded, l.askAi_actNeedsFix(n)),
      AiActionKind.clearMark => (Icons.backspace_outlined, l.askAi_actClear(n)),
      AiActionKind.openItem => (Icons.open_in_new_rounded, l.askAi_actOpen(a.itemNames.isEmpty ? '' : a.itemNames.first)),
      AiActionKind.autoLabel => (Icons.auto_awesome, l.askAi_actAutoLabel),
      AiActionKind.requestFeature => (Icons.lightbulb_outline_rounded, l.askAi_actRequest),
    };
    final preview = a.kind == AiActionKind.openItem || a.itemNames.isEmpty ? null : [...a.itemNames.take(3), if (n > 3) l.askAi_actMore(n - 3)].join(', ');
    final opens = a.kind == AiActionKind.openItem || a.kind == AiActionKind.autoLabel || a.kind == AiActionKind.requestFeature;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Card.outlined(
          key: ValueKey('ask-ai-action-${a.id}'),
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
                  ],
                ),
                if (a.reason.isNotEmpty) ...[const SizedBox(height: 4), Text(a.reason)],
                if (a.note.isNotEmpty && a.kind != AiActionKind.requestFeature) Text(l.askAi_actNote(a.note), style: muted),
                if (a.kind == AiActionKind.requestFeature)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
                    child: Text(a.note, maxLines: 6, overflow: TextOverflow.ellipsis),
                  ),
                if (preview != null) Text(preview, style: muted, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (a.skipped > 0) Text(l.askAi_actSkipped(a.skipped), style: muted),
                const SizedBox(height: 4),
                switch (a.state) {
                  AiActionState.pending => Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(key: ValueKey('ask-ai-action-dismiss-${a.id}'), onPressed: onDismiss, child: Text(l.askAi_actDismiss)),
                      const SizedBox(width: 4),
                      FilledButton(key: ValueKey('ask-ai-action-run-${a.id}'), onPressed: onRun, child: Text(opens ? l.askAi_actOpenButton : l.askAi_actRun)),
                    ],
                  ),
                  AiActionState.done => _StateLine(Icons.check_circle_outline_rounded, l.askAi_actDone),
                  AiActionState.dismissed => _StateLine(Icons.remove_circle_outline_rounded, l.askAi_actDismissed),
                  AiActionState.failed => _StateLine(Icons.error_outline_rounded, l.askAi_actFailed),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StateLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _StateLine(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Text(text, style: muted),
        ],
      ),
    );
  }
}

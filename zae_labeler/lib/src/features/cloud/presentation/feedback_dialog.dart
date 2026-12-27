// lib/src/features/cloud/presentation/feedback_dialog.dart
//
// 의견·기능 요청 보내기. 로그인한 사용자가 보내고, 운영자가 운영자 화면에서 읽습니다.
// 로그인하지 않았으면 로그인을 권하고, 원하면 GitHub 이슈(공개)로 남길 수 있게 합니다.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/widgets/global_alert.dart';

import '../../auth/auth.dart';
import '../application/feedback.dart';

const _githubIssues = 'https://github.com/zae-park/zae-labeler/issues/new/choose';

/// [topic]과 [initialText]는 화면에서 미리 채울 때(예: 데스크톱 Drive 요청).
Future<void> showFeedbackDialog(BuildContext context, {FeedbackKind kind = FeedbackKind.feature, String topic = '', String initialText = ''}) =>
    showDialog<void>(
      context: context,
      builder: (_) => FeedbackDialog(kind: kind, topic: topic, initialText: initialText),
    );

class FeedbackDialog extends ConsumerStatefulWidget {
  final FeedbackKind kind;
  final String topic;
  final String initialText;
  const FeedbackDialog({super.key, this.kind = FeedbackKind.feature, this.topic = '', this.initialText = ''});

  @override
  ConsumerState<FeedbackDialog> createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends ConsumerState<FeedbackDialog> {
  late FeedbackKind _kind = widget.kind;
  late final _text = TextEditingController(text: widget.initialText);
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l = context.l10n;
    final auth = ref.read(authProvider);
    final uid = auth.user?.uid;
    final text = _text.text.trim();
    if (uid == null || text.isEmpty) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(feedbackServiceProvider)
          .send(
            FeedbackEntry(
              uid: uid,
              email: auth.userEmail,
              kind: _kind,
              text: text.length > FeedbackEntry.maxText ? text.substring(0, FeedbackEntry.maxText) : text,
              topic: widget.topic,
              platform: feedbackPlatform(),
              lang: Localizations.localeOf(context).languageCode,
            ),
          );
      if (!mounted) return;
      Navigator.pop(context);
      GlobalAlertManager.show(context, l.feedback_sent, type: AlertType.success);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      GlobalAlertManager.show(context, l.feedback_failed, type: AlertType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final signedIn = ref.watch(authProvider).isSignedIn;
    final github = TextButton.icon(
      key: const Key('feedback-github'),
      icon: const Icon(Icons.open_in_new_rounded, size: 18),
      label: Text(l.feedback_github),
      onPressed: () => launchUrl(Uri.parse(_githubIssues), webOnlyWindowName: '_blank'),
    );
    return AlertDialog(
      title: Text(l.feedback_title),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.feedback_intro),
              const SizedBox(height: 12),
              if (!signedIn) ...[
                Text(l.feedback_signInNeeded, key: const Key('feedback-sign-in-needed')),
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerLeft, child: github),
                Text(l.feedback_githubPublic, style: muted),
              ] else ...[
                SegmentedButton<FeedbackKind>(
                  segments: [
                    ButtonSegment(value: FeedbackKind.feature, label: Text(l.feedback_kindFeature)),
                    ButtonSegment(value: FeedbackKind.problem, label: Text(l.feedback_kindProblem)),
                    ButtonSegment(value: FeedbackKind.other, label: Text(l.feedback_kindOther)),
                  ],
                  selected: {_kind},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _kind = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('feedback-text'),
                  controller: _text,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: FeedbackEntry.maxText,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  autofocus: true,
                  decoration: InputDecoration(hintText: l.feedback_hint, border: const OutlineInputBorder()),
                  onChanged: (_) => setState(() {}),
                ),
                Text(l.feedback_privacy, style: muted),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(signedIn ? l.common_cancel : l.common_close)),
        if (!signedIn)
          FilledButton(
            key: const Key('feedback-sign-in'),
            onPressed: () {
              Navigator.pop(context);
              showSignInDialog(context, ref);
            },
            child: Text(l.account_signIn),
          )
        else
          FilledButton(key: const Key('feedback-send'), onPressed: _busy || _text.text.trim().isEmpty ? null : _send, child: Text(l.feedback_send)),
      ],
    );
  }
}

/// 운영자 화면: 받은 의견 목록
class FeedbackList extends ConsumerWidget {
  const FeedbackList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final loc = MaterialLocalizations.of(context);
    return ref
        .watch(feedbackListProvider)
        .when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text('$e'),
          data: (list) => list.isEmpty
              ? Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(l.feedback_none))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final e in list)
                      ListTile(
                        key: ValueKey('feedback-${e.id}'),
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(switch (e.kind) {
                          FeedbackKind.feature => Icons.lightbulb_outline_rounded,
                          FeedbackKind.problem => Icons.report_problem_outlined,
                          FeedbackKind.other => Icons.chat_bubble_outline_rounded,
                        }),
                        title: Text(e.text),
                        subtitle: Text(
                          [
                            switch (e.kind) {
                              FeedbackKind.feature => l.feedback_kindFeature,
                              FeedbackKind.problem => l.feedback_kindProblem,
                              FeedbackKind.other => l.feedback_kindOther,
                            },
                            if (e.topic.isNotEmpty) e.topic,
                            if (e.email.isNotEmpty) e.email,
                            [e.platform, e.lang].where((s) => s.isNotEmpty).join('/'),
                            if (e.createdAt != null) loc.formatShortDate(e.createdAt!),
                          ].where((s) => s.isNotEmpty).join(' · '),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (e.email.isNotEmpty)
                              IconButton(
                                tooltip: l.featureRequest_copyEmail,
                                icon: const Icon(Icons.copy_rounded),
                                onPressed: () => Clipboard.setData(ClipboardData(text: e.email)),
                              ),
                            IconButton(
                              key: ValueKey('feedback-done-${e.id}'),
                              tooltip: l.featureRequest_dismiss,
                              icon: const Icon(Icons.done_rounded),
                              onPressed: () async {
                                await ref.read(feedbackServiceProvider).dismiss(e);
                                ref.invalidate(feedbackListProvider);
                              },
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        );
  }
}

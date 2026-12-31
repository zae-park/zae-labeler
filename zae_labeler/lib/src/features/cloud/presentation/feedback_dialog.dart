// lib/src/features/cloud/presentation/feedback_dialog.dart
//
// 의견·기능 요청 보내기. 로그인한 사용자가 보내고, 운영자가 운영자 화면에서 읽습니다.
// 로그인하지 않았으면 로그인을 권하고, 원하면 GitHub 이슈(공개)로 남길 수 있게 합니다.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/widgets/global_alert.dart';

import '../../auth/auth.dart';
import '../application/app_features.dart';
import '../application/feedback.dart';

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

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

  /// 운영자가 익명 의견을 켰는지
  bool get _guestAllowed => ref.watch(appFeaturesProvider).value?.anonymousFeedback ?? false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// 익명은 1분에 한 건(규칙과 같음). 그 전에 다시 누르면 기다리라고 알립니다.
  static DateTime? _lastGuestSend;

  Future<void> _send() async {
    final l = context.l10n;
    final auth = ref.read(authProvider);
    final uid = auth.user?.uid;
    final guest = uid == null;
    final text = _text.text.trim();
    if (text.isEmpty || (guest && !(ref.read(appFeaturesProvider).value?.anonymousFeedback ?? false))) return;
    if (guest && _lastGuestSend != null && DateTime.now().difference(_lastGuestSend!) < const Duration(minutes: 1)) {
      GlobalAlertManager.show(context, l.feedback_wait, type: AlertType.info);
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await ref
          .read(feedbackServiceProvider)
          .send(
            anonymous: guest,
            FeedbackEntry(
              uid: uid ?? '',
              email: guest ? '' : auth.userEmail,
              kind: _kind,
              text: text.length > FeedbackEntry.maxText ? text.substring(0, FeedbackEntry.maxText) : text,
              topic: widget.topic,
              platform: feedbackPlatform(),
              lang: Localizations.localeOf(context).languageCode,
            ),
          );
      if (guest && result == FeedbackSendResult.sent) _lastGuestSend = DateTime.now();
      ref.invalidate(myFeedbackProvider);
      if (!mounted) return;
      Navigator.pop(context);
      GlobalAlertManager.show(context, result == FeedbackSendResult.duplicate ? l.feedback_duplicate : l.feedback_sent, type: AlertType.success);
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
    final guest = !signedIn && _guestAllowed;
    final github = TextButton.icon(
      key: const Key('feedback-github'),
      icon: const Icon(LucideIcons.externalLink, size: 18),
      label: Text(l.feedback_github),
      onPressed: () => launchUrl(Uri.parse(_githubIssues), webOnlyWindowName: '_blank'),
    );
    return AppDialog(
      iconData: LucideIcons.messageCircle,
      tone: DialogTone.primary,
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
              if (guest) ...[Text(l.feedback_guestNote, key: const Key('feedback-guest-note'), style: muted), const SizedBox(height: 8)],
              if (!signedIn && !guest) ...[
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
        TextButton(onPressed: () => Navigator.pop(context), child: Text(signedIn || guest ? l.common_cancel : l.common_close)),
        if (!signedIn && !guest)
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
                          FeedbackKind.feature => LucideIcons.lightbulb,
                          FeedbackKind.problem => LucideIcons.triangleAlert,
                          FeedbackKind.other => LucideIcons.messageCircle,
                        }),
                        title: Text(e.text),
                        subtitle: Text(
                          [
                            feedbackStatusLabel(l, e.status),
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
                                icon: const Icon(LucideIcons.copy),
                                onPressed: () => Clipboard.setData(ClipboardData(text: e.email)),
                              ),
                            IconButton(
                              key: ValueKey('feedback-respond-${e.id}'),
                              tooltip: l.feedback_respond,
                              icon: Badge(isLabelVisible: e.isNew, smallSize: 8, child: const Icon(LucideIcons.reply)),
                              onPressed: () => showDialog<void>(
                                context: context,
                                builder: (_) => _RespondDialog(entry: e),
                              ),
                            ),
                            IconButton(
                              key: ValueKey('feedback-done-${e.id}'),
                              tooltip: l.feedback_delete,
                              icon: const Icon(LucideIcons.trash2),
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

String feedbackStatusLabel(AppLocalizations l, FeedbackStatus s) => switch (s) {
  FeedbackStatus.received => l.feedback_statusReceived,
  FeedbackStatus.reviewing => l.feedback_statusReviewing,
  FeedbackStatus.planned => l.feedback_statusPlanned,
  FeedbackStatus.done => l.feedback_statusDone,
  FeedbackStatus.declined => l.feedback_statusDeclined,
};

/// 운영자: 상태와 한 줄 답(보낸 사람의 마이페이지에 보임)
class _RespondDialog extends ConsumerStatefulWidget {
  final FeedbackEntry entry;
  const _RespondDialog({required this.entry});

  @override
  ConsumerState<_RespondDialog> createState() => _RespondDialogState();
}

class _RespondDialogState extends ConsumerState<_RespondDialog> {
  late FeedbackStatus _status = widget.entry.isNew ? FeedbackStatus.reviewing : widget.entry.status;
  late final _reply = TextEditingController(text: widget.entry.reply);
  bool _busy = false;

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l10n;
    setState(() => _busy = true);
    try {
      await ref.read(feedbackServiceProvider).respond(widget.entry, status: _status, reply: _reply.text.trim());
      ref.invalidate(feedbackListProvider);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      GlobalAlertManager.show(context, l.feedback_failed, type: AlertType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return AppDialog(
      iconData: LucideIcons.reply,
      tone: DialogTone.primary,
      title: Text(l.feedback_respond),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.entry.text, maxLines: 6, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in FeedbackStatus.values)
                    ChoiceChip(
                      key: ValueKey('feedback-status-${s.name}'),
                      label: Text(feedbackStatusLabel(l, s)),
                      selected: _status == s,
                      onSelected: (_) => setState(() => _status = s),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('feedback-reply'),
                controller: _reply,
                minLines: 2,
                maxLines: 4,
                maxLength: FeedbackEntry.maxReply,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                decoration: InputDecoration(hintText: l.feedback_replyHint, border: const OutlineInputBorder()),
              ),
              Text(l.feedback_replyVisible, style: muted),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.common_cancel)),
        FilledButton(key: const Key('feedback-reply-save'), onPressed: _busy ? null : _save, child: Text(l.feedback_replySave)),
      ],
    );
  }
}

/// 불편한 자리에 두는 작은 "이게 필요해요" 버튼: 주제와 첫 문장을 채워 의견 창을 엽니다.
class FeedbackRequestLink extends StatelessWidget {
  final String topic;
  final String initialText;

  /// 버튼 글(없으면 "이게 필요해요")
  final String? label;
  final FeedbackKind kind;
  const FeedbackRequestLink({super.key, required this.topic, required this.initialText, this.label, this.kind = FeedbackKind.feature});

  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: ValueKey('feedback-request-$topic'),
    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
    icon: const Icon(LucideIcons.lightbulb, size: 18),
    label: Text(label ?? context.l10n.feedback_requestThis),
    onPressed: () => showFeedbackDialog(context, kind: kind, topic: topic, initialText: initialText),
  );
}

/// 마이페이지: 내가 보낸 의견과 처리 상태·답
class MyFeedbackCard extends ConsumerWidget {
  const MyFeedbackCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final loc = MaterialLocalizations.of(context);
    // 로그인하지 않았으면 이 기기에서 익명으로 보낸 의견(있을 때만)
    final list = ref.watch(myFeedbackProvider).value ?? const <FeedbackEntry>[];
    return Card(
      key: const Key('my-feedback'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(LucideIcons.messageSquareText, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(l.feedback_mineTitle, style: theme.textTheme.titleMedium)),
                FilledButton.tonalIcon(
                  key: const Key('my-feedback-send'),
                  icon: const Icon(LucideIcons.messageSquarePlus, size: 18),
                  label: Text(l.feedback_mineSend),
                  onPressed: () async {
                    await showFeedbackDialog(context);
                    ref.invalidate(myFeedbackProvider);
                  },
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(list.isEmpty ? l.feedback_mineEmpty : l.feedback_mineIntro, style: muted),
            for (final e in list) ...[
              const Divider(height: 20),
              Row(
                children: [
                  _StatusChip(e.status),
                  const SizedBox(width: 8),
                  Expanded(child: Text(e.text, maxLines: 2, overflow: TextOverflow.ellipsis)),
                  if (e.createdAt != null) Text(loc.formatShortDate(e.createdAt!), style: muted),
                ],
              ),
              if (e.reply.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(LucideIcons.cornerDownRight, size: 16, color: theme.colorScheme.primary),
                      const SizedBox(width: 4),
                      Expanded(child: Text(l.feedback_mineReply(e.reply), key: ValueKey('my-feedback-reply-${e.id}'))),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final FeedbackStatus status;
  const _StatusChip(this.status);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = switch (status) {
      FeedbackStatus.done => (scheme.primaryContainer, scheme.onPrimaryContainer),
      FeedbackStatus.planned => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      FeedbackStatus.declined => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
      _ => (scheme.secondaryContainer, scheme.onSecondaryContainer),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppTheme.radiusXs)),
      child: Text(feedbackStatusLabel(context.l10n, status), style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg)),
    );
  }
}

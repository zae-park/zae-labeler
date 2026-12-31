// lib/src/features/cloud/presentation/feature_requests_dialog.dart
//
// 운영자용: 사용자가 보낸 기능 요청 목록. 운영자 화면에 들어가고, 단독 창으로도 열 수 있습니다.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../application/app_features.dart';

import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

Future<void> showFeatureRequestsDialog(BuildContext context) => showDialog<void>(context: context, builder: (_) => const FeatureRequestsDialog());

class FeatureRequestsDialog extends StatelessWidget {
  const FeatureRequestsDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = MaterialLocalizations.of(context);
    return AppDialog(
      iconData: LucideIcons.lightbulb,
      tone: DialogTone.primary,
      title: Text(context.l10n.featureRequest_title),
      content: const SizedBox(width: 480, child: SingleChildScrollView(child: FeatureRequestList())),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(loc.closeButtonLabel))],
    );
  }
}

/// 기능 요청 목록(스크롤은 바깥에서)
class FeatureRequestList extends ConsumerWidget {
  const FeatureRequestList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final loc = MaterialLocalizations.of(context);
    return ref
        .watch(featureRequestsProvider)
        .when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text('$e'),
          data: (list) => list.isEmpty
              ? Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(l.featureRequest_none))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l.featureRequest_howTo, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    for (final r in list)
                      ListTile(
                        key: ValueKey('feature-request-${r.uid}'),
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(LucideIcons.megaphone),
                        title: Text(r.name.isEmpty ? r.email : r.name),
                        subtitle: Text(
                          [
                            l.featureRequest_collabData,
                            if (r.email.isNotEmpty) r.email,
                            if (r.projectName.isNotEmpty) r.projectName,
                            if (r.requestedAt != null) loc.formatShortDate(r.requestedAt!),
                            if (r.note.isNotEmpty) '"${r.note}"',
                          ].join(' · '),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (r.email.isNotEmpty)
                              IconButton(
                                tooltip: l.featureRequest_copyEmail,
                                icon: const Icon(LucideIcons.copy),
                                onPressed: () => Clipboard.setData(ClipboardData(text: r.email)),
                              ),
                            IconButton(
                              key: ValueKey('feature-request-done-${r.uid}'),
                              tooltip: l.featureRequest_dismiss,
                              icon: const Icon(LucideIcons.check),
                              onPressed: () async {
                                await ref.read(featureRequestServiceProvider).dismiss(r);
                                ref.invalidate(featureRequestsProvider);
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

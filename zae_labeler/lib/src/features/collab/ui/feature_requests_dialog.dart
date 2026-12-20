// lib/src/features/collab/ui/feature_requests_dialog.dart
//
// 운영자용: 사용자가 보낸 기능 요청 목록(계정 메뉴 → 기능 요청).
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/common/i18n.dart';

import '../app_features.dart';

Future<void> showFeatureRequestsDialog(BuildContext context) => showDialog<void>(context: context, builder: (_) => const FeatureRequestsDialog());

class FeatureRequestsDialog extends ConsumerWidget {
  const FeatureRequestsDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final requests = ref.watch(featureRequestsProvider);
    final loc = MaterialLocalizations.of(context);
    return AlertDialog(
      title: Text(l.featureRequest_title),
      content: SizedBox(
        width: 480,
        child: requests.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text('$e'),
          data: (list) => list.isEmpty
              ? Text(l.featureRequest_none)
              : ListView(
                  shrinkWrap: true,
                  children: [
                    Text(l.featureRequest_howTo, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    for (final r in list)
                      ListTile(
                        key: ValueKey('feature-request-${r.uid}'),
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.campaign_outlined),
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
                                icon: const Icon(Icons.copy_rounded),
                                onPressed: () => Clipboard.setData(ClipboardData(text: r.email)),
                              ),
                            IconButton(
                              tooltip: l.featureRequest_dismiss,
                              icon: const Icon(Icons.done_rounded),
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
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(loc.closeButtonLabel))],
    );
  }
}

// lib/src/features/admin/presentation/admin_page.dart
//
// 운영자 화면(계정 메뉴 → 운영자 화면). 운영자(app_config/features.admins)에게만 보입니다.
// - 요약: 기능 요청·공유 프로젝트·유효한 초대 개수(가입자 수는 콘솔·일일 알림)
// - 기능 스위치 상태(읽기 전용, 콘솔에서 수정)
// - 기능 요청 목록
// - 콘솔·GitHub 바로 가기
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../cloud/cloud.dart';
import '../application/admin_stats.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

Future<void> openAdminPage(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute(
    settings: const RouteSettings(name: '/admin'),
    builder: (_) => const AdminPage(),
  ),
);

class AdminPage extends ConsumerWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final features = ref.watch(appFeaturesProvider).value ?? AppFeatures.off;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.admin_title),
        actions: [
          IconButton(
            key: const Key('admin-refresh'),
            tooltip: l.admin_refresh,
            icon: const Icon(LucideIcons.refreshCw),
            onPressed: () {
              ref.invalidate(appFeaturesProvider);
              ref.invalidate(featureRequestsProvider);
              ref.invalidate(adminStatsProvider);
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(featureRequestsProvider);
              ref.invalidate(adminStatsProvider);
              await ref.read(adminStatsProvider.future).catchError((_) => null);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _Section(l.admin_summary),
                const _Summary(),
                _Section(l.admin_switches),
                Card.outlined(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        key: const Key('admin-switch-collab'),
                        leading: Icon(features.collabData ? LucideIcons.toggleRight : LucideIcons.toggleLeft),
                        title: Text(l.admin_switchCollab),
                        subtitle: Text('${features.collabData ? l.admin_on : l.admin_off} · ${l.admin_admins(features.admins.length)}'),
                        trailing: TextButton(onPressed: () => _open(AdminLinks.features), child: Text(l.admin_edit)),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Align(alignment: Alignment.centerLeft, child: _Hint(l.admin_switchesHint)),
                      ),
                    ],
                  ),
                ),
                _Section(l.feedback_adminSection),
                const FeedbackList(),
                _Section(l.admin_requests),
                const FeatureRequestList(),
                _Section(l.admin_links),
                Card.outlined(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _Link(LucideIcons.users, l.admin_linkUsers, AdminLinks.users, 'users'),
                      _Link(LucideIcons.database, l.admin_linkFirestore, AdminLinks.firestore, 'firestore'),
                      _Link(LucideIcons.plug, l.admin_linkApis, AdminLinks.apis, 'apis'),
                      _Link(LucideIcons.keyRound, l.admin_linkOauth, AdminLinks.credentials, 'credentials'),
                      _Link(LucideIcons.chartNoAxesCombined, l.admin_linkUsage, AdminLinks.usage, 'usage'),
                      _Link(LucideIcons.bellRing, l.admin_linkDigest, AdminLinks.digest, 'digest'),
                      _Link(LucideIcons.circlePlay, l.admin_linkActions, AdminLinks.actions, 'actions'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _open(String url) => launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');

class _Summary extends ConsumerWidget {
  const _Summary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final requests = ref.watch(featureRequestsProvider);
    final stats = ref.watch(adminStatsProvider);
    String n(AsyncValue<int?> v) => v.hasError ? '–' : (v.isLoading ? '…' : (v.value == null ? '–' : '${v.value}'));
    final s = stats.value;
    final tiles = [
      _Stat(key: const Key('admin-stat-requests'), icon: LucideIcons.megaphone, label: l.admin_requests, value: n(requests.whenData((r) => r.length))),
      _Stat(
        key: const Key('admin-stat-shared'),
        icon: LucideIcons.gitFork,
        label: l.admin_shared,
        value: n(stats.whenData((s) => s?.sharedProjects)),
        sub: s == null ? null : l.admin_sharedActive(s.sharedActive7d),
      ),
      _Stat(key: const Key('admin-stat-invites'), icon: LucideIcons.link, label: l.admin_invites, value: n(stats.whenData((s) => s?.activeInvites))),
      _Stat(
        key: const Key('admin-stat-users'),
        icon: LucideIcons.userPlus,
        label: l.admin_users,
        value: '↗',
        sub: l.admin_usersHint,
        onTap: () => _open(AdminLinks.users),
      ),
    ];
    final error = stats.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 560 ? 4 : 2;
            final w = (c.maxWidth - 8 * (cols - 1)) / cols;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final t in tiles) SizedBox(width: w, child: t)],
            );
          },
        ),
        if (error != null)
          Padding(
            key: const Key('admin-stats-error'),
            padding: const EdgeInsets.only(top: 8),
            child: _Hint(error is AdminStatsDenied ? l.admin_statsDenied : l.admin_statsFailed('$error'), warn: true),
          ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? sub;
  final VoidCallback? onTap;
  const _Stat({super.key, required this.icon, required this.label, required this.value, this.sub, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.outlined(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(label, style: theme.textTheme.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(value, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
              Text(
                sub ?? ' ',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  final IconData icon;
  final String title;
  final String url;
  final String id;
  const _Link(this.icon, this.title, this.url, this.id);

  @override
  Widget build(BuildContext context) => ListTile(
    key: Key('admin-link-$id'),
    leading: Icon(icon),
    title: Text(title),
    trailing: const Icon(LucideIcons.externalLink, size: 18),
    onTap: () => _open(url),
  );
}

class _Hint extends StatelessWidget {
  final String text;
  final bool warn;
  const _Hint(this.text, {this.warn = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(text, style: theme.textTheme.bodySmall?.copyWith(color: warn ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant));
  }
}

class _Section extends StatelessWidget {
  final String title;
  const _Section(this.title);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 8),
      child: Text(title, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
    );
  }
}

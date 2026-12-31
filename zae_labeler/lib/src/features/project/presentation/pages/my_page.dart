// lib/src/features/project/presentation/pages/my_page.dart
//
// 마이페이지: 계정, 내 작업량, 내 프로젝트, 이 기기 데이터를 한곳에 모읍니다.
// 작업량은 이 기기에 남은 작업 이력으로 셉니다(서버 읽기 없음). "내 의견"만 열 때 서버에서 최대 50건을 읽습니다.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../../core/models/project/project_model.dart';
import '../../../../infra/web/storage_estimate.dart';
import '../../../auth/auth.dart';
import '../../../cloud/cloud.dart';
import '../../../label/label.dart';
import '../../../settings/settings.dart';
import '../../application/my_page_providers.dart';
import '../../application/project_providers.dart';
import '../widgets/mode_icon.dart';

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

void openMyPage(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute(
    settings: const RouteSettings(name: '/my'),
    builder: (_) => const MyPage(),
  ),
);

class MyPage extends ConsumerWidget {
  const MyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.myPage_title),
        actions: [
          IconButton(
            key: const Key('my-page-settings'),
            tooltip: l.settings_title,
            icon: const Icon(LucideIcons.settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                settings: const RouteSettings(name: '/settings'),
                builder: (_) => const SettingsPage(),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(myWorkProvider);
              ref.invalidate(projectSummaryProvider);
              ref.invalidate(myFeedbackProvider);
              await ref.read(myWorkProvider.future);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: const [
                _AccountCard(),
                SizedBox(height: 12),
                _WorkCard(),
                SizedBox(height: 12),
                _ProjectsCard(),
                SizedBox(height: 12),
                MyFeedbackCard(),
                SizedBox(height: 12),
                _DeviceCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  final IconData icon;
  final String text;
  const _CardTitle(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: theme.textTheme.titleMedium)),
        ],
      ),
    );
  }
}

class _AccountCard extends ConsumerWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final auth = ref.watch(authProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            AccountAvatar(auth: auth, radius: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    auth.isSignedIn ? (auth.userName.isNotEmpty ? auth.userName : auth.userEmail) : l.account_signedOut,
                    key: const Key('my-page-name'),
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    auth.isSignedIn ? auth.userEmail : l.account_localOnly,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  const SyncStatusButton(),
                ],
              ),
            ),
            if (auth.isSignedIn)
              OutlinedButton(onPressed: () => confirmSignOut(context, ref), child: Text(l.account_signOut))
            else
              FilledButton(key: const Key('my-page-sign-in'), onPressed: () => showSignInDialog(context, ref), child: Text(l.account_signIn)),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ],
    );
  }
}

class _WorkCard extends ConsumerWidget {
  const _WorkCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final work = ref.watch(myWorkProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardTitle(LucideIcons.chartColumn, l.myPage_work),
            switch (work) {
              AsyncData(value: final w) when w.isEmpty => Text(l.myPage_noWork, key: const Key('my-page-no-work'), style: theme.textTheme.bodyMedium),
              AsyncData(value: final w) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 32,
                    runSpacing: 12,
                    children: [_Stat('${w.last7}', l.myPage_last7), _Stat('${w.last30}', l.myPage_last30), _Stat('${w.activeDays30}', l.myPage_activeDays)],
                  ),
                  const SizedBox(height: 16),
                  _DailyBars(daily: w.daily),
                  const SizedBox(height: 12),
                  Text(l.myPage_breakdown(w.labels30, w.reviews30, w.ai30), key: const Key('my-page-breakdown'), style: theme.textTheme.bodyMedium),
                  if (w.lastAt != null) ...[
                    const SizedBox(height: 4),
                    Text(l.myPage_lastWork(relativeTime(l, w.lastAt!)), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ],
                  const SizedBox(height: 4),
                  Text(l.myPage_workHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
              AsyncError() => Text(l.myPage_noWork),
              _ => const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
          ],
        ),
      ),
    );
  }
}

/// 최근 14일 막대(오늘이 오른쪽 끝)
class _DailyBars extends StatelessWidget {
  final List<int> daily;
  const _DailyBars({required this.daily});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final top = daily.fold<int>(1, (a, b) => b > a ? b : a);
    final today = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 72,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, n) in daily.indexed)
                Expanded(
                  child: Tooltip(
                    message: '${MaterialLocalizations.of(context).formatShortMonthDay(today.subtract(Duration(days: 13 - i)))} · $n',
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      height: n == 0 ? 3 : 6 + 66 * n / top,
                      decoration: BoxDecoration(
                        color: n == 0 ? theme.colorScheme.surfaceContainerHighest : theme.colorScheme.primary.withValues(alpha: i == 13 ? 1 : 0.7),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Text(l.myPage_twoWeeksAgo, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const Spacer(),
            Text(l.myPage_today, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
      ],
    );
  }
}

class _ProjectsCard extends ConsumerWidget {
  const _ProjectsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final projects = ref.watch(projectListProvider).value ?? const <Project>[];
    final perProject = ref.watch(myWorkProvider).value?.perProject30 ?? const <String, int>{};
    // 최근에 많이 작업한 프로젝트부터
    final sorted = [...projects]..sort((a, b) => (perProject[b.id] ?? 0).compareTo(perProject[a.id] ?? 0));
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardTitle(LucideIcons.folder, l.myPage_projects(projects.length)),
            if (projects.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(l.myPage_noProjects, style: theme.textTheme.bodyMedium),
              ),
            for (final p in sorted) _ProjectRow(project: p, work: perProject[p.id] ?? 0),
          ],
        ),
      ),
    );
  }
}

class _ProjectRow extends ConsumerWidget {
  final Project project;
  final int work;
  const _ProjectRow({required this.project, required this.work});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final summary = ref.watch(projectProgressProvider(project.id)).value;
    final meta = ref.watch(sharedMetaProvider(project.id));
    final role = meta?.roleOf(ref.watch(currentUidProvider));
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return ListTile(
      key: ValueKey('my-page-project-${project.id}'),
      contentPadding: EdgeInsets.zero,
      leading: ModeIconBox(mode: project.mode),
      title: Text(project.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          LinearProgressIndicator(value: summary == null || summary.total == 0 ? 0 : summary.progress, minHeight: 4, borderRadius: BorderRadius.circular(2)),
          const SizedBox(height: 4),
          Text(
            [
              if (summary != null) l.myPage_progress(summary.complete, summary.total),
              meta == null ? l.myPage_personal : (role == null ? l.myPage_shared : roleLabel(l, role)),
              if (work > 0) l.myPage_myWork(work),
            ].join(' · '),
            style: muted,
          ),
        ],
      ),
      trailing: const Icon(LucideIcons.chevronRight),
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            settings: const RouteSettings(name: '/labeling'),
            builder: (_) => LabelingPage(project: project),
          ),
        );
        ref.invalidate(projectSummaryProvider(project.id));
        ref.invalidate(myWorkProvider);
      },
    );
  }
}

class _DeviceCard extends ConsumerWidget {
  const _DeviceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final auth = ref.watch(authProvider);
    final storage = ref.watch(deviceStorageProvider).value;
    final projects = ref.watch(projectListProvider).value ?? const <Project>[];
    final items = projects.fold<int>(0, (n, p) => n + p.dataInfos.length);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardTitle(LucideIcons.monitorSmartphone, l.myPage_device),
            Text(l.myPage_deviceCounts(projects.length, items), key: const Key('my-page-device-counts'), style: theme.textTheme.bodyMedium),
            if (storage != null) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(value: storage.quota == 0 ? 0 : storage.usage / storage.quota, minHeight: 6, borderRadius: BorderRadius.circular(3)),
              const SizedBox(height: 4),
              Text(l.myPage_storage(formatBytes(storage.usage), formatBytes(storage.quota)), style: muted),
              Text(storage.persisted ? l.myPage_persisted : l.myPage_notPersisted, style: muted),
              if (!storage.persisted)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const Key('my-page-persist'),
                    icon: const Icon(LucideIcons.lock, size: 18),
                    label: Text(l.myPage_persist),
                    onPressed: () async {
                      final ok = await requestPersist();
                      ref.invalidate(deviceStorageProvider);
                      if (context.mounted && !ok) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.myPage_persistDenied)));
                      }
                    },
                  ),
                ),
            ],
            const SizedBox(height: 4),
            Text(l.myPage_deviceHint, style: muted),
            if (auth.isSignedIn) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: const Key('my-page-clear-device'),
                  icon: const Icon(LucideIcons.eraser, size: 18),
                  label: Text(l.clearDevice_title),
                  onPressed: ref.watch(canClearOnSignOutProvider)
                      ? () async {
                          await confirmClearDevice(context, ref);
                          ref.invalidate(deviceStorageProvider);
                          ref.invalidate(myWorkProvider);
                        }
                      : null,
                ),
              ),
              Text(ref.watch(canClearOnSignOutProvider) ? l.clearDevice_hint : l.session_clearNeedsSync, style: muted),
              const Divider(height: 24),
              const SessionSettings(),
            ],
          ],
        ),
      ),
    );
  }
}

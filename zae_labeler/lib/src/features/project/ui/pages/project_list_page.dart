import 'dart:convert';
import 'dart:io' as io;

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/common/common_widgets.dart';
import 'package:zae_labeler/common/i18n.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/models/project/project_model.dart';
import '../../../../views/dialogs/onboarding_dialog.dart';
import '../../../agent/ui/agent_connect_page.dart';
import '../../../auth/ui/account_actions.dart';
import '../../../settings/ui/settings_page.dart';
import '../../../sync/cloud_sync_provider.dart';
import '../../../sync/sync_ui.dart';
import '../../../activity/activity_providers.dart';
import '../../../collab/collab_providers.dart';
import '../../../collab/ui/collab_sheet.dart';
import '../../logic/project_search.dart';
import '../../providers/project_providers.dart';
import '../widgets/project_tile.dart';
import 'configuration_page.dart';

enum ProjectSort { original, name }

/// 홈: 프로젝트 목록.
/// - 앱바: 검색, 정렬, 가져오기, 계정 메뉴(로그인·설정·도움말)
/// - 새 프로젝트는 플로팅 버튼, 당겨서 새로고침
/// - 넓은 화면은 여러 열로 배치
class ProjectListPage extends ConsumerStatefulWidget {
  const ProjectListPage({super.key});

  @override
  ConsumerState<ProjectListPage> createState() => _ProjectListPageState();
}

class _ProjectListPageState extends ConsumerState<ProjectListPage> {
  final _search = TextEditingController();
  bool _searching = false;
  ProjectSort _sort = ProjectSort.original;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// 시작 안내(계정 메뉴의 도움말). 처음 사용자는 빈 상태 화면과 라벨링 화면의 팁으로 안내합니다.
  Future<void> _showOnboarding() async {
    if (!mounted) return;
    await showDialog(context: context, barrierDismissible: true, builder: (_) => const OnboardingDialog());
    await ref.read(userPreferenceServiceProvider).setHasSeenOnboarding(true);
  }

  Future<void> _refresh() async {
    // 공동 작업 프로젝트가 있으면 다른 사람의 변경도 받아 옵니다.
    if (ref.read(cloudSyncProvider).visible) await ref.read(cloudSyncProvider.notifier).syncAll();
    await ref.read(projectListProvider.notifier).reload();
    ref.invalidate(projectSummaryProvider);
  }

  void _createProject() => Navigator.push(context, MaterialPageRoute(builder: (_) => const ConfigureProjectPage(project: null)));

  void _openSettings() => Navigator.push(
    context,
    MaterialPageRoute(
      settings: const RouteSettings(name: '/settings'),
      builder: (_) => const SettingsPage(),
    ),
  );

  Future<void> _importProject() async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
      if (result == null) return;
      final file = result.files.single;
      final content = file.bytes != null ? utf8.decode(file.bytes!) : await io.File(file.path!).readAsString();
      final project = Project.fromJson(jsonDecode(content));

      await ref.read(projectListProvider.notifier).upsert(project);
      if (mounted) GlobalAlertManager.show(context, '${context.l10n.message_import_project_success}: ${project.name}', type: AlertType.success);
    } catch (e) {
      if (mounted) GlobalAlertManager.show(context, '${context.l10n.message_import_project_failed}: $e', type: AlertType.error);
    }
  }

  /// 검색어가 있으면 이름·파일 이름·클래스·작업자 이름 중 하나라도 맞는 프로젝트만, 맞은 곳과 함께.
  List<(Project, ProjectMatch)> _visible(List<Project> all) {
    final q = _search.text.trim();
    final list = <(Project, ProjectMatch)>[];
    for (final p in all) {
      // 작업자 이름은 검색할 때만 이력에서 읽습니다.
      final actors = q.isEmpty
          ? const <String>[]
          : {...?ref.watch(projectActorNamesProvider(p.id)).value, ...?ref.watch(sharedMetaProvider(p.id))?.memberNames}.toList();
      final m = matchProject(p, q, actors: actors);
      if (m != null) list.add((p, m));
    }
    if (_sort == ProjectSort.name) list.sort((a, b) => a.$1.name.toLowerCase().compareTo(b.$1.name.toLowerCase()));
    return list;
  }

  Widget _tile((Project, ProjectMatch) e) => ProjectTile(key: ValueKey(e.$1.id), project: e.$1, match: _search.text.trim().isEmpty ? null : e.$2);

  PreferredSizeWidget _appBar(BuildContext context) {
    final l = context.l10n;
    // 좁은 화면: 자주 쓰지 않는 버튼은 더보기(⋮)로 모아 제목이 가려지지 않게 합니다.
    final compact = MediaQuery.sizeOf(context).width < 600;
    return AppBar(
      title: _searching
          ? TextField(
              controller: _search,
              autofocus: true,
              decoration: InputDecoration(hintText: l.projectList_searchHint, border: InputBorder.none),
              onChanged: (_) => setState(() {}),
            )
          : Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset('assets/zaevicon.png', width: 28, height: 28, filterQuality: FilterQuality.medium),
                ),
                const SizedBox(width: 10),
                Flexible(child: Text(l.projectList_title, overflow: TextOverflow.ellipsis)),
              ],
            ),
      actions: [
        IconButton(
          tooltip: l.projectList_search,
          icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
          onPressed: () => setState(() {
            _searching = !_searching;
            if (!_searching) _search.clear();
          }),
        ),
        const SyncStatusButton(),
        if (!compact) ...[
          PopupMenuButton<ProjectSort>(
            tooltip: l.projectList_sort,
            icon: const Icon(Icons.sort_rounded),
            initialValue: _sort,
            onSelected: (s) => setState(() => _sort = s),
            itemBuilder: (_) => [
              PopupMenuItem(value: ProjectSort.original, child: Text(l.sort_default)),
              PopupMenuItem(value: ProjectSort.name, child: Text(l.sort_name)),
            ],
          ),
          const AgentConnectButton(),
          _OverflowMenu(
            sort: _sort,
            onSort: (s) => setState(() => _sort = s),
            onAgent: () => showAgentConnectDialog(context),
            onRefresh: _refresh,
            onImport: _importProject,
            onJoin: () => showJoinDialog(context, ref),
            full: false,
          ),
        ] else
          _OverflowMenu(
            sort: _sort,
            onSort: (s) => setState(() => _sort = s),
            onAgent: () => showAgentConnectDialog(context),
            onRefresh: _refresh,
            onImport: _importProject,
            onJoin: () => showJoinDialog(context, ref),
          ),
        AccountMenuButton(onOpenSettings: _openSettings, onShowHelp: _showOnboarding, compact: compact),
        const SizedBox(width: 8),
      ],
    );
  }

  bool _inviteOpen = false;

  /// 초대 링크로 열었으면(로그인 뒤에도) 참여 창을 띄웁니다.
  void _handleInvite() {
    final code = ref.read(pendingInviteProvider);
    if (code == null || _inviteOpen) return;
    _inviteOpen = true;
    ref.read(pendingInviteProvider.notifier).set(null);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) await showJoinDialog(context, ref, code: code);
      _inviteOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final projects = ref.watch(projectListProvider);
    ref.watch(pendingInviteProvider);
    ref.watch(currentUidProvider);
    _handleInvite();

    return Scaffold(
      appBar: _appBar(context),
      // 빈 화면에는 가운데에 같은 버튼이 있으므로 띄우지 않습니다.
      floatingActionButton: (projects.value?.isEmpty ?? true)
          ? null
          : FloatingActionButton.extended(onPressed: _createProject, icon: const Icon(Icons.add_rounded), label: Text(l.projectList_new)),
      body: projects.when(
        data: (all) {
          if (all.isEmpty) return _EmptyState(onCreate: _createProject, onImport: _importProject);
          final list = _visible(all);
          if (list.isEmpty) return Center(child: Text(l.projectList_noMatch(_search.text.trim())));
          return RefreshIndicator(
            onRefresh: _refresh,
            child: LayoutBuilder(
              builder: (context, constraints) {
                const padding = EdgeInsets.fromLTRB(16, 8, 16, 96);
                if (constraints.maxWidth < 760) {
                  return ListView.separated(
                    padding: padding,
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _tile(list[i]),
                  );
                }
                // 넓은 화면: 한 줄에 여러 카드. 카드 높이는 내용에 맞추고 같은 줄끼리 맞춥니다.
                final columns = ((constraints.maxWidth - 32) / 400).floor().clamp(2, 4);
                final rows = (list.length / columns).ceil();
                return ListView.separated(
                  padding: padding,
                  itemCount: rows,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, r) => IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var c = 0; c < columns; c++) ...[
                          if (c > 0) const SizedBox(width: 12),
                          Expanded(child: r * columns + c < list.length ? _tile(list[r * columns + c]) : const SizedBox.shrink()),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.projectList_loadFailed('$e'), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => ref.read(projectListProvider.notifier).reload(),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l.common_retry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onCreate;
  final VoidCallback onImport;
  const _EmptyState({required this.onCreate, required this.onImport});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.6, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (_, s, c) => Transform.scale(scale: s, child: c),
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [theme.colorScheme.primaryContainer, theme.colorScheme.primaryContainer.withValues(alpha: 0.35)],
                  ),
                ),
                child: Icon(Icons.auto_awesome_mosaic_rounded, size: 44, color: theme.colorScheme.primary),
              ),
            ),
            const SizedBox(height: 20),
            Text(l.projectList_emptyTitle, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              l.projectList_emptyBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(onPressed: onCreate, icon: const Icon(Icons.add_rounded), label: Text(l.projectList_new)),
                OutlinedButton.icon(onPressed: onImport, icon: const Icon(Icons.file_upload_outlined), label: Text(l.appbar_project_import)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _ListAction { sortDefault, sortName, agent, refresh, import, join }

/// 좁은 화면의 더보기 메뉴: 정렬·에이전트 연결·새로고침·프로젝트 가져오기
class _OverflowMenu extends StatelessWidget {
  final ProjectSort sort;
  final ValueChanged<ProjectSort> onSort;
  final VoidCallback onAgent;
  final VoidCallback onRefresh;
  final VoidCallback onImport;
  final VoidCallback onJoin;

  /// false면 넓은 화면용: 정렬·에이전트는 앱 바에 따로 있으므로 빼고 보여 줍니다.
  final bool full;

  const _OverflowMenu({
    required this.sort,
    required this.onSort,
    required this.onAgent,
    required this.onRefresh,
    required this.onImport,
    required this.onJoin,
    this.full = true,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    PopupMenuItem<_ListAction> item(_ListAction v, IconData icon, String text, {bool checked = false}) => PopupMenuItem(
      value: v,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon),
        title: Text(text),
        trailing: checked ? const Icon(Icons.check_rounded, size: 18) : null,
      ),
    );
    return PopupMenuButton<_ListAction>(
      key: const Key('project-list-more'),
      tooltip: l.common_more,
      icon: const Icon(Icons.more_horiz_rounded),
      onSelected: (a) => switch (a) {
        _ListAction.sortDefault => onSort(ProjectSort.original),
        _ListAction.sortName => onSort(ProjectSort.name),
        _ListAction.agent => onAgent(),
        _ListAction.refresh => onRefresh(),
        _ListAction.import => onImport(),
        _ListAction.join => onJoin(),
      },
      itemBuilder: (_) => [
        if (full) ...[
          item(_ListAction.sortDefault, Icons.sort_rounded, l.sort_default, checked: sort == ProjectSort.original),
          item(_ListAction.sortName, Icons.sort_by_alpha_rounded, l.sort_name, checked: sort == ProjectSort.name),
          const PopupMenuDivider(),
        ],
        item(_ListAction.import, Icons.file_upload_outlined, l.appbar_project_import),
        item(_ListAction.join, Icons.group_add_outlined, l.collab_joinMenu),
        if (full) item(_ListAction.agent, Icons.smart_toy_outlined, l.agent_title),
        item(_ListAction.refresh, Icons.refresh_rounded, l.appbar_refresh),
      ],
    );
  }
}

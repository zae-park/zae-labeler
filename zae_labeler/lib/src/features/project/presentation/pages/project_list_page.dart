import 'dart:convert';
import 'dart:io' as io;

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/models/project/project_model.dart';
import '../../../onboarding/onboarding.dart';
import '../../../agent/agent.dart';
import '../../../auth/auth.dart';
import '../../../settings/settings.dart';
import '../../../cloud/cloud.dart';
import '../../../activity/activity.dart';
import '../../domain/project_search.dart';
import '../../application/project_providers.dart';
import '../widgets/project_tile.dart';
import 'configuration_page.dart';
import 'my_page.dart';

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

      final labels = await ref.read(projectListProvider.notifier).importProject(project);
      if (!mounted) return;
      final l = context.l10n;
      GlobalAlertManager.show(
        context,
        labels > 0 ? l.projectImport_withLabels(project.name, labels) : '${l.message_import_project_success}: ${project.name}',
        type: AlertType.success,
      );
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
      title: Row(
        children: [
          const _AppMark(),
          const SizedBox(width: 10),
          Flexible(child: Text(l.projectList_title, overflow: TextOverflow.ellipsis)),
        ],
      ),
      actions: [
        const SyncStatusButton(),
        if (!compact) ...[
          // 넓은 화면은 여백이 넉넉하므로 더보기 메뉴 없이 바로 보이는 버튼으로
          IconButton(key: const Key('project-refresh'), tooltip: context.l10n.appbar_refresh, icon: const Icon(Icons.refresh_rounded), onPressed: _refresh),
          TextButton.icon(
            key: const Key('project-import'),
            onPressed: _importProject,
            icon: const Icon(Icons.file_upload_outlined, size: 18),
            label: Text(context.l10n.appbar_project_import),
          ),
          TextButton.icon(
            key: const Key('project-join'),
            onPressed: () => showJoinDialog(context, ref),
            icon: const Icon(Icons.group_add_outlined, size: 18),
            label: Text(context.l10n.collab_joinMenu),
          ),
          const SizedBox(width: 4),
          const AgentConnectButton(),
        ] else
          _OverflowMenu(
            onAgent: () => showAgentConnectDialog(context),
            onRefresh: _refresh,
            onImport: _importProject,
            onJoin: () => showJoinDialog(context, ref),
          ),
        AccountMenuButton(
          onOpenSettings: _openSettings,
          onShowHelp: _showOnboarding,
          onOpenMyPage: () => openMyPage(context),
          compact: compact,
          railMode: _hasRail(context),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  /// 사이드 메뉴를 둘 만큼 넓은 화면(라벨링 화면에는 두지 않음).
  static const railMinWidth = 1000.0;
  bool _hasRail(BuildContext context) => MediaQuery.sizeOf(context).width >= railMinWidth;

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
      floatingActionButton: (projects.value?.isEmpty ?? true) || MediaQuery.sizeOf(context).width >= 760
          ? null
          : FloatingActionButton.extended(onPressed: _createProject, icon: const Icon(Icons.add_rounded), label: Text(l.projectList_new)),
      body: _withRail(
        context,
        projects.when(
          data: (all) {
            if (all.isEmpty) return _EmptyState(onCreate: _createProject, onImport: _importProject);
            final list = _visible(all);
            return RefreshIndicator(
              onRefresh: _refresh,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 760;
                  final header = _ListHeader(
                    projects: all,
                    search: _search,
                    onSearch: () => setState(() {}),
                    sort: _sort,
                    onSort: (s) => setState(() => _sort = s),
                    onCreate: wide ? _createProject : null,
                  );
                  final noMatch = Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: Text(l.projectList_noMatch(_search.text.trim()))),
                  );
                  const padding = EdgeInsets.fromLTRB(16, 4, 16, 96);
                  if (!wide) {
                    return ListView.separated(
                      padding: padding,
                      itemCount: list.length + 1,
                      separatorBuilder: (_, i) => SizedBox(height: i == 0 ? 4 : 12),
                      itemBuilder: (_, i) => i == 0 ? (list.isEmpty ? Column(children: [header, noMatch]) : header) : _tile(list[i - 1]),
                    );
                  }
                  // 넓은 화면: 한 줄에 여러 카드(같은 줄끼리 높이 맞춤). 맨 끝에 새 프로젝트 카드.
                  final columns = ((constraints.maxWidth - 32) / 380).floor().clamp(2, 4);
                  final cells = <Widget>[for (final e in list) _tile(e), if (_search.text.trim().isEmpty) _NewProjectCard(onTap: _createProject)];
                  final rows = (cells.length / columns).ceil();
                  return ListView.separated(
                    padding: padding,
                    itemCount: rows + 1,
                    separatorBuilder: (_, i) => SizedBox(height: i == 0 ? 4 : 12),
                    itemBuilder: (_, r) {
                      if (r == 0) return list.isEmpty ? Column(children: [header, noMatch]) : header;
                      final row = r - 1;
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var c = 0; c < columns; c++) ...[
                              if (c > 0) const SizedBox(width: 12),
                              Expanded(child: row * columns + c < cells.length ? cells[row * columns + c] : const SizedBox.shrink()),
                            ],
                          ],
                        ),
                      );
                    },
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
      ),
    );
  }

  Widget _withRail(BuildContext context, Widget body) {
    if (!_hasRail(context)) return body;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSideRail(onOpenMyPage: () => openMyPage(context), onShowHelp: _showOnboarding, onOpenSettings: _openSettings),
        const VerticalDivider(width: 1),
        Expanded(child: body),
      ],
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

enum _ListAction { agent, refresh, import, join }

/// 좁은 화면의 더보기 메뉴: 가져오기·초대로 참여·에이전트 연결·새로고침 (정렬은 목록 머리말에)
class _OverflowMenu extends StatelessWidget {
  final VoidCallback onAgent;
  final VoidCallback onRefresh;
  final VoidCallback onImport;
  final VoidCallback onJoin;

  const _OverflowMenu({required this.onAgent, required this.onRefresh, required this.onImport, required this.onJoin});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    PopupMenuItem<_ListAction> item(_ListAction v, IconData icon, String text) => PopupMenuItem(
      value: v,
      child: ListTile(contentPadding: EdgeInsets.zero, leading: Icon(icon), title: Text(text)),
    );
    return PopupMenuButton<_ListAction>(
      key: const Key('project-list-more'),
      tooltip: l.common_more,
      icon: const Icon(Icons.more_horiz_rounded),
      onSelected: (a) => switch (a) {
        _ListAction.agent => onAgent(),
        _ListAction.refresh => onRefresh(),
        _ListAction.import => onImport(),
        _ListAction.join => onJoin(),
      },
      itemBuilder: (_) => [
        item(_ListAction.import, Icons.file_upload_outlined, l.appbar_project_import),
        item(_ListAction.join, Icons.group_add_outlined, l.collab_joinMenu),
        item(_ListAction.agent, Icons.smart_toy_outlined, l.agent_title),
        item(_ListAction.refresh, Icons.refresh_rounded, l.appbar_refresh),
      ],
    );
  }
}

/// 앱바 왼쪽 표시: 브랜드 그라데이션 타일 안의 아이콘.
class _AppMark extends StatelessWidget {
  const _AppMark();

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(9),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF6D5DF6), Color(0xFFE85AAD)]),
    ),
    child: const Icon(Icons.folder_copy_rounded, size: 17, color: Colors.white),
  );
}

/// 목록 머리말: 전체 진행 요약, 검색, 정렬, (넓은 화면) 새 프로젝트.
class _ListHeader extends ConsumerWidget {
  final List<Project> projects;
  final TextEditingController search;
  final VoidCallback onSearch;
  final ProjectSort sort;
  final ValueChanged<ProjectSort> onSort;
  final VoidCallback? onCreate;
  const _ListHeader({required this.projects, required this.search, required this.onSearch, required this.sort, required this.onSort, this.onCreate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    var done = 0, total = 0, active = 0;
    for (final p in projects) {
      final s = ref.watch(projectSummaryProvider(p.id)).value;
      if (s == null) continue;
      done += s.complete;
      total += s.total;
      if (s.complete > 0 && s.complete < s.total) active++;
    }
    final percent = total == 0 ? 0 : (done * 100 / total).floor();
    final note = theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    Widget stat(IconData icon, String value, String label, {Color? color}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color ?? scheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Text(
          value,
          style: theme.textTheme.labelLarge?.copyWith(color: color, fontFeatures: const [FontFeature.tabularFigures()]),
        ),
        const SizedBox(width: 4),
        Text(label, style: note),
      ],
    );

    final searchField = TextField(
      key: const ValueKey('project-search'),
      controller: search,
      onChanged: (_) => onSearch(),
      decoration: InputDecoration(
        hintText: l.projectList_searchHint,
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: search.text.isEmpty
            ? null
            : IconButton(
                tooltip: l.common_clear,
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () {
                  search.clear();
                  onSearch();
                },
              ),
      ),
    );
    final sortButton = PopupMenuButton<ProjectSort>(
      tooltip: l.projectList_sort,
      initialValue: sort,
      onSelected: onSort,
      itemBuilder: (_) => [
        PopupMenuItem(value: ProjectSort.original, child: Text(l.sort_default)),
        PopupMenuItem(value: ProjectSort.name, child: Text(l.sort_name)),
      ],
      child: Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: scheme.surfaceContainer, borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.swap_vert_rounded, size: 18, color: scheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Text(sort == ProjectSort.name ? l.sort_name : l.sort_default, style: theme.textTheme.labelLarge),
          ],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 12),
      child: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 720;
          final stats = Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              stat(Icons.folder_outlined, '${projects.length}', l.projectList_statProjects),
              stat(Icons.pending_actions_rounded, '$active', l.projectList_statActive),
              stat(Icons.check_circle_outline_rounded, '$done/$total', l.projectList_statDone(percent), color: StatusColors.of(context).complete),
            ],
          );
          final tools = Row(
            children: [
              Expanded(child: searchField),
              const SizedBox(width: 8),
              sortButton,
              if (onCreate != null) ...[
                const SizedBox(width: 8),
                FilledButton.icon(
                  key: const ValueKey('project-new'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
                  onPressed: onCreate,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l.projectList_new),
                ),
              ],
            ],
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide)
                Row(
                  children: [
                    Expanded(child: stats),
                    const SizedBox(width: 16),
                    SizedBox(width: 520, child: tools),
                  ],
                )
              else ...[
                tools,
                const SizedBox(height: 12),
                stats,
              ],
            ],
          );
        },
      ),
    );
  }
}

/// 그리드 끝의 새 프로젝트 칸.
class _NewProjectCard extends StatefulWidget {
  final VoidCallback onTap;
  const _NewProjectCard({required this.onTap});

  @override
  State<_NewProjectCard> createState() => _NewProjectCardState();
}

class _NewProjectCardState extends State<_NewProjectCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: 180),
        decoration: BoxDecoration(
          color: _hover ? scheme.primaryContainer.withValues(alpha: 0.35) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _hover ? scheme.primary.withValues(alpha: 0.5) : scheme.outlineVariant, width: 1.5),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const ValueKey('project-new-card'),
            borderRadius: BorderRadius.circular(18),
            onTap: widget.onTap,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedScale(
                    scale: _hover ? 1.08 : 1,
                    duration: const Duration(milliseconds: 160),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.primaryContainer),
                      child: Icon(Icons.add_rounded, color: scheme.primary),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(context.l10n.projectList_new, style: theme.textTheme.titleSmall?.copyWith(color: scheme.primary)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

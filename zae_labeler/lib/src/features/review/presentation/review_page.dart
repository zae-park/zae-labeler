// lib/src/features/review/presentation/review_page.dart
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/core/di/first_steps_provider.dart';
import 'package:zae_labeler/src/shared/ui/widgets/first_use_banner.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';
import '../../label/label.dart';
import '../../project/project.dart';
import '../domain/project_stats.dart';
import '../application/review_providers.dart';
import 'prediction_import_dialog.dart';
import 'quality_card.dart';
import 'review_mark_button.dart' show approvalFor, editNeedsFixNote, flagNeedsFix;
import '../../autolabel/autolabel.dart';
import '../../activity/activity.dart';
import '../../cloud/cloud.dart';
import 'widgets/review_overview.dart';
import 'widgets/class_distribution.dart';
import 'widgets/review_item_tile.dart';
import 'widgets/review_gallery.dart';
import '../../../core/di/providers.dart' show sharedPreferencesProvider;

import 'package:zae_labeler/src/shared/ui/guide/guide_dialog.dart' show GuideButton;

import 'review_guide.dart' show showReviewGuide;

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/widgets/app_dialog.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

const double _kWide = 960;

/// 휴대폰 폭: 이보다 좁으면 요약과 항목을 탭으로 나눕니다.
const double _kPhone = 600;

/// 이보다 넓으면 오른쪽에 고른 항목 미리보기를 둡니다(줄을 누르면 고르기, 열기는 Enter·버튼).
const double _kPreview = 1280;

/// 항목 보기 방식: 목록 · 격자 · 클래스별 격자
enum ReviewView { list, grid, byClass }

const _kViewPref = 'review.view';

/// 검수·통계: 진행·검수 요약, 클래스 분포, 거를 수 있는 항목 목록(눌러서 라벨링 화면으로).
class ReviewPage extends ConsumerStatefulWidget {
  final String projectId;
  const ReviewPage({super.key, required this.projectId});

  @override
  ConsumerState<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends ConsumerState<ReviewPage> with SingleTickerProviderStateMixin {
  StatusFilter _status = StatusFilter.all;
  ReviewFilter _review = ReviewFilter.all;

  /// AI 초벌을 볼 때 확신 낮은 것부터(점수 없는 초벌은 뒤로)
  bool _lowConfidenceFirst = false;

  /// 검수 필터를 직접 바꿨는지(안 바꿨으면 제출된 항목이 있을 때 "제출됨"으로 엽니다)
  bool _reviewTouched = false;

  /// 지금 라벨 그대로 제출된 항목 → 낸 사람(통계·제출 기록이 바뀔 때만 다시 셈)
  Map<String, String> _submitted = const {};
  (ProjectStats, ProjectSubmissions)? _submittedOf;
  String? _class;
  String _query = '';

  /// 거르기가 바뀐 때(목록 첫 화면이 살짝 떠오르며 바뀌게). 스크롤로 새로 그려지는 줄은 움직이지 않습니다.
  Object? _lastFilterKey;
  DateTime _filterChangedAt = DateTime.now();
  final _search = TextEditingController();

  /// 휴대폰 탭: 0 = 항목, 1 = 요약
  late final _tabs = TabController(length: 2, vsync: this);

  /// 키보드로 고른 항목(지금 보이는 목록 안의 id)
  String? _cursor;
  final _rowKeys = <String, GlobalKey>{};
  final _keysFocus = FocusNode(debugLabel: 'review-keys');

  /// 지금 보이는 목록(키보드 이동에 씁니다)
  List<ReviewItem> _shown = const [];

  String get _id => widget.projectId;

  ReviewView _view = ReviewView.list;

  void _setView(ReviewView v) {
    setState(() => _view = v);
    try {
      ref.read(sharedPreferencesProvider).setString(_kViewPref, v.name);
    } catch (_) {
      // 설정 저장소가 없으면(테스트 등) 이번 화면에서만
    }
  }

  @override
  void initState() {
    super.initState();
    try {
      final saved = ref.read(sharedPreferencesProvider).getString(_kViewPref);
      _view = ReviewView.values.where((v) => v.name == saved).firstOrNull ?? ReviewView.list;
    } catch (_) {}
    // 지문 없이 남은 예전 확인에 지금 라벨의 지문을 채웁니다(확인할 수 있는 사람만, 한 번).
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // 첫 걸음: 검수 화면을 열어 봄
      ref.read(firstStepsProvider.notifier).mark(FirstStep.review);
      // 공동 작업: 최근 제출 기록을 받습니다(읽기 1번 × 멤버 수).
      if (ref.read(sharedMetaProvider(_id)) != null) {
        final remote = ref.read(sharedRemoteProvider);
        if (remote != null) unawaited(ref.read(submissionServiceProvider).refresh(remote, _id));
      }
      if (!mounted || !ref.read(canApproveProvider(_id))) return;
      final n = await ref.read(projectListProvider.notifier).fillApprovalFingerprints(_id);
      if (n > 0 && mounted) ref.invalidate(projectSummaryProvider(_id));
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _tabs.dispose();
    _keysFocus.dispose();
    super.dispose();
  }

  /// 휴대폰에서 요약의 숫자를 눌러 거르면 결과가 보이도록 항목 탭으로 옮깁니다.
  void _showItemsTab() {
    if (_tabs.index != 0) _tabs.animateTo(0);
  }

  Future<void> _toggleApprove(Project project, ReviewItem item) async {
    if (!ref.read(canApproveProvider(project.id)) || !ProjectStats.canBeApproved(item)) return;
    final approved = item.mark?.status == ReviewStatus.approved;
    final before = item.mark;
    await ref.read(projectListProvider.notifier).setReviewMark(project.id, item.id, approved ? null : approvalFor(item.label));
    if (!approved && mounted) _showUndo(context.l10n.review_approvedOne(item.name), {item.id: before});
  }

  /// 확인한 뒤 잠깐 "되돌리기"를 보여 줍니다(잘못 누른 확인을 바로 되돌리게).
  void _showUndo(String message, Map<String, ReviewMark?> before) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: const Key('review-undo-snack'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          width: MediaQuery.sizeOf(context).width >= 600 ? 440 : null,
          content: Text(message),
          action: SnackBarAction(
            key: const Key('review-undo'),
            label: context.l10n.common_undo,
            onPressed: () => ref.read(projectListProvider.notifier).setReviewMarks(_id, before),
          ),
        ),
      );
  }

  Future<void> _toggleNeedsFix(Project project, ReviewItem item) async {
    if (!ref.read(canApproveProvider(project.id))) return;
    final notifier = ref.read(projectListProvider.notifier);
    if (item.mark?.status == ReviewStatus.needsFix) {
      await notifier.setReviewMark(project.id, item.id, null);
      return;
    }
    await flagNeedsFix(context, ref, project.id, item.id);
  }

  /// 확인(또는 해제)하고, 확인했으면 다음에 확인할 항목으로 바로 옮깁니다.
  void _approveAndAdvance(Project project, List<ReviewItem> items, int at) {
    final item = items[at];
    final approving = item.mark?.status != ReviewStatus.approved && ProjectStats.canBeApproved(item);
    _toggleApprove(project, item);
    if (approving && ref.read(canApproveProvider(project.id))) {
      final next = items.indexWhere(ProjectStats.awaitsApproval, at + 1);
      if (next >= 0) _moveCursor(items, next);
    }
  }

  /// 목록의 [i]번째로 고른 줄을 옮기고 보이게 스크롤합니다.
  void _moveCursor(List<ReviewItem> items, int i) {
    if (items.isEmpty) return;
    final next = items[i.clamp(0, items.length - 1)];
    setState(() => _cursor = next.id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _rowKeys[next.id]?.currentContext;
      if (c != null && c.mounted) Scrollable.ensureVisible(c, alignment: 0.5, duration: const Duration(milliseconds: 120));
    });
  }

  /// 데스크톱 키보드: ↑↓/J K 이동, Enter 열기, A 확인, F 수정 필요. 글자를 입력하는 중이면 건드리지 않습니다.
  KeyEventResult _onKey(Project project, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused != null && (focused.widget is EditableText || focused.findAncestorWidgetOfExactType<EditableText>() != null)) return KeyEventResult.ignored;
    final kb = HardwareKeyboard.instance;
    if (kb.isControlPressed || kb.isMetaPressed || kb.isAltPressed) return KeyEventResult.ignored;
    final items = _shown;
    if (items.isEmpty) return KeyEventResult.ignored;
    final at = items.indexWhere((i) => i.id == _cursor);
    final key = event.logicalKey;

    void moveTo(int i) => _moveCursor(items, i);

    final grid = _view != ReviewView.list;
    if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.keyJ || (grid && key == LogicalKeyboardKey.arrowRight)) {
      moveTo(at < 0 ? 0 : at + 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.keyK || (grid && key == LogicalKeyboardKey.arrowLeft)) {
      moveTo(at < 0 ? 0 : at - 1);
      return KeyEventResult.handled;
    }
    if (at < 0 || event is KeyRepeatEvent) return KeyEventResult.ignored;
    final item = items[at];
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      _open(project, item);
    } else if (key == LogicalKeyboardKey.keyA) {
      _approveAndAdvance(project, items, at);
    } else if (key == LogicalKeyboardKey.keyF) {
      _toggleNeedsFix(project, item);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  bool get _filtered => _status != StatusFilter.all || _review != ReviewFilter.all || _class != null || _query.isNotEmpty;

  void _clearFilters() => setState(() {
    _status = StatusFilter.all;
    _review = ReviewFilter.all;
    _reviewTouched = true;
    _class = null;
    _query = '';
    _search.clear();
  });

  Future<void> _open(Project project, ReviewItem item) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '/labeling'),
        builder: (_) => LabelingPage(project: project, initialIndex: item.index),
      ),
    );
    // 라벨이 바뀌었을 수 있으니 다시 읽습니다.
    ref.invalidate(reviewLabelsProvider(_id));
    ref.invalidate(projectSummaryProvider(_id));
  }

  /// 목록을 확인 안 한 AI 초벌만 보이게 합니다.
  void _showAiDrafts() {
    _clearFilters();
    setState(() => _review = ReviewFilter.aiSuggested);
  }

  /// 보이는 AI 초벌 가운데 사람이 고치지 않은 것을 버립니다(라벨을 비우고 AI 표시를 지움). 되돌릴 수 있습니다.
  Future<void> _discardShownDrafts(List<ReviewItem> shown) async {
    final l = context.l10n;
    final targets = [
      for (final i in shown)
        if (i.mark?.status == ReviewStatus.aiSuggested && !i.mark!.edited) i,
    ];
    if (targets.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        iconData: LucideIcons.trash2,
        tone: DialogTone.danger,
        title: Text(l.review_discardDrafts),
        content: Text(l.review_discardDraftsConfirm(targets.length)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.common_cancel)),
          FilledButton(key: const Key('review-discard-ok'), onPressed: () => Navigator.pop(context, true), child: Text(l.review_discard)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final project = ref.read(projectByIdProvider(_id));
    if (project == null) return;
    final labels = ref.read(labelUseCasesProvider);
    final notifier = ref.read(projectListProvider.notifier);
    Future<void> put(Map<String, LabelModel> models, Map<String, ReviewMark?> marks) async {
      for (final e in models.entries) {
        await labels.save(projectId: _id, dataId: e.key, model: e.value);
      }
      await notifier.setReviewMarks(_id, marks);
      ref.invalidate(reviewLabelsProvider(_id));
      ref.invalidate(projectSummaryProvider(_id));
    }

    await put({for (final i in targets) i.id: LabelModelFactory.createNew(project.mode, dataId: i.id)}, {for (final i in targets) i.id: null});
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          width: MediaQuery.sizeOf(context).width >= 600 ? 440 : null,
          content: Text(l.review_discarded(targets.length)),
          action: SnackBarAction(
            key: const Key('review-discard-undo'),
            label: l.common_undo,
            onPressed: () => put(
              {
                for (final i in targets)
                  if (i.label case final m?) i.id: m,
              },
              {for (final i in targets) i.id: i.mark},
            ),
          ),
        ),
      );
  }

  Future<void> _approveShown(List<ReviewItem> shown) async {
    final l = context.l10n;
    if (!ref.read(canApproveProvider(_id))) return;
    final targets = [
      for (final i in shown)
        if (ProjectStats.awaitsApproval(i)) i,
    ];
    if (targets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.review_nothingToApprove)));
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        iconData: LucideIcons.checkCheck,
        tone: DialogTone.success,
        title: Text(l.review_approveShown),
        content: Text(l.review_approveShownConfirm(targets.length)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.common_cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.review_approve)),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(projectListProvider.notifier).setReviewMarks(_id, {for (final i in targets) i.id: approvalFor(i.label)});
    if (mounted) _showUndo(l.review_approvedMany(targets.length), {for (final i in targets) i.id: i.mark});
  }

  /// Drive에서 파일을 받은 뒤: 못 불러왔다고 기억한 썸네일을 잊고 목록을 다시 그립니다.
  Future<void> _filesArrived() async {
    ref.invalidate(appThumbnailsProvider);
    if (mounted) setState(_rowKeys.clear);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final project = ref.watch(projectByIdProvider(_id));
    final stats = ref.watch(projectStatsProvider(_id));

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.review_title),
            if (project != null)
              Text(
                project.name,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
          ],
        ),
        // 좁은 화면: 아이콘만. 넓은 화면: AI에게 묻기·내보내기에 이름을 함께 쓰고, 나머지(작업 이력·AI 자동 라벨링·예측 가져오기)는 더보기 메뉴로.
        actions: [
          GuideButton(onPressed: () => showReviewGuide(context)),
          if (project != null && MediaQuery.sizeOf(context).width < 900) ...[
            AskAiButton(project: project),
            IconButton(icon: const Icon(LucideIcons.fileDown), tooltip: l.export_title, onPressed: () => showExportDialog(context, project)),
            _ReviewMoreMenu(project: project, onReviewDrafts: _showAiDrafts),
          ] else if (project != null) ...[
            AskAiButton(project: project, showLabel: true),
            TextButton.icon(
              key: const Key('review-export'),
              icon: const Icon(LucideIcons.fileDown, size: 20),
              label: Text(l.labeling_export),
              onPressed: () => showExportDialog(context, project),
            ),
            _ReviewMoreMenu(project: project, onReviewDrafts: _showAiDrafts),
          ],
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!ref.watch(firstStepsProvider).contains(FirstStep.tipReview))
            FirstUseBanner(
              key: const Key('review-first-tip'),
              message: l.tip_review,
              openLabel: l.guide_open,
              closeTooltip: l.common_close,
              onOpen: () {
                ref.read(firstStepsProvider.notifier).mark(FirstStep.tipReview);
                showReviewGuide(context);
              },
              onClose: () => ref.read(firstStepsProvider.notifier).mark(FirstStep.tipReview),
            ),
          // 다른 기기에서 초벌한 프로젝트: 이 기기에 없는 파일을 Drive에서 받으라고 알림(검수 화면만 열어도 보이게)
          if (project != null) DriveSyncBanner(project: project, onDownloaded: _filesArrived, padding: const EdgeInsets.fromLTRB(12, 8, 12, 4)),
          Expanded(
            child: switch (stats) {
              AsyncData(:final value) when project != null => _body(context, project, value),
              AsyncError(:final error) => Center(child: Text('$error')),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, Project project, ProjectStats stats) {
    final disputes = ref.watch(openDisputesProvider(project.id));
    if (_review == ReviewFilter.disputed && disputes.isEmpty) _review = ReviewFilter.all;
    final subs = ref.watch(projectSubmissionsProvider(project.id));
    if (_submittedOf?.$1 != stats || _submittedOf?.$2 != subs) {
      _submittedOf = (stats, subs);
      _submitted = subs.isEmpty
          ? const {}
          : {
              for (final i in stats.items)
                if (subs.submitterOf(i.id, i.label) case final who?) i.id: who,
            };
    }
    final waiting = {
      for (final i in stats.items)
        if (_submitted.containsKey(i.id) && i.mark?.status != ReviewStatus.approved) i.id,
    };
    if (_review == ReviewFilter.submitted && _submitted.isEmpty) _review = ReviewFilter.all;
    // 검수자가 처음 열면 작업자가 낸 것부터
    if (!_reviewTouched && _review == ReviewFilter.all && waiting.isNotEmpty && ref.watch(canApproveProvider(project.id))) {
      _review = ReviewFilter.submitted;
    }
    final filtered = filterReviewItems(
      stats.items,
      status: _status,
      review: _review,
      classFilter: _class,
      query: _query,
      disputed: disputes.keys.toSet(),
      submitted: _submitted.keys.toSet(),
    );
    final shown = _review == ReviewFilter.aiSuggested && _lowConfidenceFirst ? sortByConfidence(filtered) : filtered;
    _shown = shown;
    final touch = isTouchPlatform(context);

    return Focus(
      focusNode: _keysFocus,
      autofocus: !touch,
      onKeyEvent: (_, e) => _onKey(project, e),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final phone = constraints.maxWidth < _kPhone;
          final wide = constraints.maxWidth >= _kWide;
          final preview = constraints.maxWidth >= _kPreview;
          void pick(VoidCallback f) {
            setState(f);
            if (phone) _showItemsTab();
          }

          final summary = [
            ReviewOverview(
              stats: stats,
              onStatus: (s) => pick(() => _status = _status == s ? StatusFilter.all : s),
              onReview: (r) => pick(() {
                _reviewTouched = true;
                _review = _review == r ? ReviewFilter.all : r;
              }),
              status: _status,
              review: _review,
              disputed: disputes.length,
            ),
            const SizedBox(height: 16),
            ClassDistribution(project: project, stats: stats, selected: _class, onSelect: (c) => pick(() => _class = _class == c ? null : c)),
            const SizedBox(height: 24),
            ActivitySummaryCard(project: project),
            QualityCard(project: project),
          ];
          return _layout(context, project, stats, shown, summary, phone: phone, wide: wide, touch: touch, preview: preview);
        },
      ),
    );
  }

  Widget _layout(
    BuildContext context,
    Project project,
    ProjectStats stats,
    List<ReviewItem> shown,
    List<Widget> summary, {
    required bool phone,
    required bool wide,
    required bool touch,
    required bool preview,
  }) {
    final filters = _filters(context, project, stats, shown, phone: phone, touch: touch);
    _rowKeys.removeWhere((id, _) => !shown.any((i) => i.id == id));
    final filterKey = Object.hash(_status, _review, _class, _query);
    if (filterKey != _lastFilterKey) {
      _lastFilterKey = filterKey;
      _filterChangedAt = DateTime.now();
    }
    final entering =
        DateTime.now().difference(_filterChangedAt) < const Duration(milliseconds: 500) && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    final canApprove = ref.watch(canApproveProvider(project.id));
    if (preview && shown.isNotEmpty && !shown.any((i) => i.id == _cursor)) _cursor = shown.first.id;
    // 미리보기가 있으면 줄을 눌러 고르고, 없으면 바로 라벨링 화면으로
    VoidCallback tapOf(ReviewItem item) => preview ? () => setState(() => _cursor = item.id) : () => _open(project, item);
    Widget gridTile(ReviewItem item, {Key? key}) => ReviewGridTile(
      key: key,
      item: item,
      project: project,
      selected: (!touch || preview) && item.id == _cursor,
      canApprove: canApprove && ProjectStats.canBeApproved(item),
      onTap: tapOf(item),
      onApprove: () => _toggleApprove(project, item),
      onNote: () => editNeedsFixNote(context, ref, project.id, item.id, itemName: item.name),
    );
    const gridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 180, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.74);
    final Widget list;
    if (shown.isEmpty) {
      list = SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(child: Text(context.l10n.review_noMatch)),
        ),
      );
    } else if (_view == ReviewView.grid) {
      list = SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        sliver: SliverGrid.builder(
          gridDelegate: gridDelegate,
          itemCount: shown.length,
          itemBuilder: (context, i) => KeyedSubtree(
            key: _rowKeys.putIfAbsent(shown[i].id, () => GlobalKey(debugLabel: 'review-row')),
            child: gridTile(shown[i]),
          ),
        ),
      );
    } else if (_view == ReviewView.byClass) {
      // 클래스별로 묶어 늘어놓습니다(여러 클래스를 단 항목은 각 묶음에 나옴). 라벨 없는 항목은 맨 끝.
      final groups = <String?, List<ReviewItem>>{for (final c in project.classes) c: []};
      for (final it in shown) {
        if (it.counts.isEmpty) {
          (groups[null] ??= []).add(it);
        } else {
          for (final c in it.counts.keys) {
            (groups[c] ??= []).add(it);
          }
        }
      }
      final nullGroup = groups.remove(null);
      if (nullGroup != null) groups[null] = nullGroup;
      final owner = <String, String?>{};
      for (final MapEntry(key: c, value: items) in groups.entries) {
        for (final it in items) {
          owner.putIfAbsent(it.id, () => c);
        }
      }
      final theme = Theme.of(context);
      list = SliverMainAxisGroup(
        slivers: [
          for (final MapEntry(key: c, value: items) in groups.entries)
            if (items.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  key: ValueKey('review-group-${c ?? ''}'),
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: c == null
                              ? theme.colorScheme.outlineVariant
                              : project.classes.contains(c)
                              ? segmentationColorFor(project.classes.indexOf(c))
                              : context.tones.caution,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(c ?? context.l10n.review_noLabel, style: theme.textTheme.titleSmall),
                      const SizedBox(width: 8),
                      Text('${items.length}', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                sliver: SliverGrid.builder(
                  gridDelegate: gridDelegate,
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final it = items[i];
                    // 같은 항목이 여러 묶음에 나오면 스크롤 위치용 키는 처음 나온 칸에만
                    final key = owner[it.id] == c ? _rowKeys.putIfAbsent(it.id, () => GlobalKey(debugLabel: 'review-row')) : null;
                    return KeyedSubtree(
                      key: key ?? ValueKey('grid-${c ?? ''}-${it.id}'),
                      child: gridTile(it, key: ValueKey('tile-${c ?? ''}-${it.id}')),
                    );
                  },
                ),
              ),
            ],
        ],
      );
    } else {
      list = SliverList.builder(
        itemCount: shown.length,
        itemBuilder: (context, i) {
          final item = shown[i];
          final tile = ReviewItemTile(
            key: _rowKeys.putIfAbsent(item.id, () => GlobalKey(debugLabel: 'review-row')),
            item: item,
            project: project,
            submittedBy: _submitted[item.id],
            highlighted: (!touch || preview) && item.id == _cursor,
            swipeActions: touch || phone,
            onOpen: tapOf(item),
            onApprove: () => _toggleApprove(project, item),
            onNeedsFix: () => _toggleNeedsFix(project, item),
          );
          // 첫 화면 줄만 차례로 떠오릅니다
          return _RowEntrance(key: ValueKey('enter-$filterKey-${item.id}'), animate: entering && i < 12, delay: i, child: tile);
        },
      );
    }
    if (phone) {
      // 휴대폰: 항목 | 요약 탭. 항목 탭은 거르기와 목록만 보여 줍니다.
      return Column(
        children: [
          TabBar(
            controller: _tabs,
            tabs: [
              Tab(key: const Key('review-tab-items'), text: '${context.l10n.review_items} ${shown.length}'),
              Tab(key: const Key('review-tab-summary'), text: context.l10n.review_overview),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                CustomScrollView(
                  key: const PageStorageKey('review-items'),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      sliver: SliverToBoxAdapter(child: filters),
                    ),
                    SliverPadding(padding: const EdgeInsets.fromLTRB(0, 0, 0, 24), sliver: list),
                  ],
                ),
                ListView(key: const PageStorageKey('review-summary'), padding: const EdgeInsets.all(16), children: summary),
              ],
            ),
          ),
        ],
      );
    }
    if (wide) {
      final at = shown.indexWhere((i) => i.id == _cursor);
      final picked = at < 0 ? null : shown[at];
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: preview ? 320 : 380,
            child: Material(
              color: Theme.of(context).brightness == Brightness.light
                  ? Theme.of(context).colorScheme.surfaceContainerLowest
                  : Theme.of(context).colorScheme.surface,
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 24), children: summary),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  sliver: SliverToBoxAdapter(child: filters),
                ),
                SliverPadding(padding: const EdgeInsets.fromLTRB(8, 0, 8, 24), sliver: list),
              ],
            ),
          ),
          if (preview) ...[
            const VerticalDivider(width: 1),
            SizedBox(
              width: 420,
              child: ReviewPreviewPanel(
                item: picked,
                project: project,
                position: at + 1,
                total: shown.length,
                canApprove: picked != null && ref.watch(canApproveProvider(project.id)) && ProjectStats.canBeApproved(picked),
                onApprove: () {
                  if (picked != null) _approveAndAdvance(project, shown, at);
                },
                onNeedsFix: () {
                  if (picked != null) _toggleNeedsFix(project, picked);
                },
                onOpen: () {
                  if (picked != null) _open(project, picked);
                },
                onNote: picked == null ? null : () => editNeedsFixNote(context, ref, project.id, picked.id, itemName: picked.name),
                onPrev: at > 0 ? () => _moveCursor(shown, at - 1) : null,
                onNext: at >= 0 && at < shown.length - 1 ? () => _moveCursor(shown, at + 1) : null,
              ),
            ),
          ],
        ],
      );
    }
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList.list(children: [...summary, const SizedBox(height: 24), filters]),
        ),
        SliverPadding(padding: const EdgeInsets.fromLTRB(8, 0, 8, 24), sliver: list),
      ],
    );
  }

  Widget _filters(BuildContext context, Project project, ProjectStats stats, List<ReviewItem> shown, {required bool phone, required bool touch}) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (!phone) ...[Text(l.review_items, style: theme.textTheme.titleMedium), const SizedBox(width: 8)],
            Expanded(
              child: Text(
                '${shown.length} / ${stats.total}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
            if (_filtered)
              phone
                  ? IconButton(tooltip: l.review_clearFilters, onPressed: _clearFilters, icon: const Icon(LucideIcons.funnelX))
                  : TextButton.icon(onPressed: _clearFilters, icon: const Icon(LucideIcons.funnelX, size: 18), label: Text(l.review_clearFilters)),
            const SizedBox(width: 4),
            // AI 초벌만 보는 중이면 확신 낮은 순으로 보기
            if (_review == ReviewFilter.aiSuggested) ...[
              IconButton(
                key: const Key('review-sort-confidence'),
                tooltip: l.review_sortLowConfidence,
                isSelected: _lowConfidenceFirst,
                onPressed: () => setState(() => _lowConfidenceFirst = !_lowConfidenceFirst),
                icon: const Icon(LucideIcons.arrowUpDown),
                selectedIcon: Icon(LucideIcons.arrowUpDown, color: theme.colorScheme.primary),
              ),
              const SizedBox(width: 4),
            ],
            // AI 초벌만 보는 중이면 한꺼번에 버리기(확인은 옆의 "보이는 항목 모두 승인")
            if (_review == ReviewFilter.aiSuggested && shown.any((i) => i.mark?.status == ReviewStatus.aiSuggested && !i.mark!.edited)) ...[
              // 줄이 좁아지지 않게 아이콘만(이름은 툴팁)
              IconButton(
                key: const Key('review-discard-drafts'),
                tooltip: l.review_discardDrafts,
                onPressed: () => _discardShownDrafts(shown),
                icon: const Icon(LucideIcons.trash2),
              ),
              const SizedBox(width: 4),
            ],
            if (ref.watch(canApproveProvider(_id)))
              OutlinedButton.icon(
                onPressed: shown.any(ProjectStats.awaitsApproval) ? () => _approveShown(shown) : null,
                icon: const Icon(LucideIcons.checkCheck, size: 18),
                label: Text(l.review_approveShown, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: phone ? double.infinity : 240,
              child: TextField(
                controller: _search,
                decoration: InputDecoration(prefixIcon: const Icon(LucideIcons.search, size: 20), hintText: l.review_search),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            MenuChip<StatusFilter>(
              key: const Key('filter-status'),
              neutralValue: StatusFilter.all,
              label: l.review_status,
              value: _status,
              items: {
                StatusFilter.all: l.review_all,
                StatusFilter.complete: l.status_complete,
                StatusFilter.warning: l.status_warning,
                StatusFilter.incomplete: l.status_incomplete,
              },
              onChanged: (v) => setState(() => _status = v),
            ),
            MenuChip<ReviewFilter>(
              key: const Key('filter-review'),
              neutralValue: ReviewFilter.all,
              label: l.review_reviewFilter,
              value: _review,
              items: {
                ReviewFilter.all: l.review_all,
                ReviewFilter.unreviewed: l.review_unreviewed,
                ReviewFilter.approved: l.review_approved,
                ReviewFilter.needsFix: l.review_needsFix,
                ReviewFilter.aiSuggested: l.review_aiSuggested,
                if (stats.aiEditedAll > 0) ReviewFilter.aiEdited: l.review_aiEdited,
                if (ref.watch(openDisputesProvider(_id)).isNotEmpty) ReviewFilter.disputed: l.review_disputed,
                if (_submitted.isNotEmpty) ReviewFilter.submitted: l.review_submitted,
              },
              onChanged: (v) => setState(() {
                _reviewTouched = true;
                _review = v;
              }),
            ),
            MenuChip<String?>(
              key: const Key('filter-class'),
              highlighted: _class != null,
              label: l.review_class,
              value: _class,
              items: {null: l.review_allClasses, for (final c in stats.classes) c.name: c.name},
              onChanged: (v) => setState(() => _class = v),
            ),
            SegmentedButton<ReviewView>(
              key: const Key('review-view'),
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: [
                ButtonSegment(value: ReviewView.list, icon: const Icon(LucideIcons.list, size: 20), tooltip: l.review_viewList),
                ButtonSegment(value: ReviewView.grid, icon: const Icon(LucideIcons.layoutGrid, size: 20), tooltip: l.review_viewGrid),
                ButtonSegment(value: ReviewView.byClass, icon: const Icon(LucideIcons.tags, size: 20), tooltip: l.review_viewByClass),
              ],
              selected: {_view},
              onSelectionChanged: (s) => _setView(s.first),
            ),
          ],
        ),
        // 밀어서 확인은 목록 보기에서만 됩니다
        if (shown.isNotEmpty && (!touch || _view == ReviewView.list))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              touch ? l.review_swipeHint : l.review_keyboardHint,
              key: const Key('review-input-hint'),
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
      ],
    );
  }
}

enum _ReviewAction { activity, autoLabel, undoAutoLabel, importPredictions }

/// 좁은 화면 검수 앱바: 아이콘만으로는 알기 어려운 작업을 이름과 함께 모은 메뉴.
class _ReviewMoreMenu extends ConsumerWidget {
  final Project project;

  /// AI 초벌 뒤 "지금 확인하기": 목록을 AI 초벌만 보이게
  final VoidCallback onReviewDrafts;
  const _ReviewMoreMenu({required this.project, required this.onReviewDrafts});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    PopupMenuItem<_ReviewAction> item(_ReviewAction v, IconData icon, String text) => PopupMenuItem(
      value: v,
      child: ListTile(contentPadding: EdgeInsets.zero, leading: Icon(icon), title: Text(text)),
    );
    // 이 프로젝트에서 방금(앱을 켠 동안) 돌린 AI 초벌이 있으면 되돌리기를 보입니다.
    final lastRun = ref.watch(lastAutoLabelRunProvider.select((m) => m.containsKey(project.id)));
    return PopupMenuButton<_ReviewAction>(
      key: const Key('review-more'),
      tooltip: l.common_more,
      icon: const Icon(LucideIcons.ellipsis),
      onSelected: (a) => switch (a) {
        _ReviewAction.activity => openActivityPage(context, project.id),
        _ReviewAction.autoLabel => showAutoLabelDialog(context, project).then((now) => now ? onReviewDrafts() : null),
        _ReviewAction.undoAutoLabel => _undoAutoLabel(context, ref),
        _ReviewAction.importPredictions => importPredictions(context, ref, project),
      },
      itemBuilder: (_) => [
        item(_ReviewAction.activity, LucideIcons.history, l.activity_title),
        if (canAutoLabel(project)) item(_ReviewAction.autoLabel, LucideIcons.sparkles, l.ai_autoLabel),
        if (lastRun) item(_ReviewAction.undoAutoLabel, LucideIcons.undo2, l.ai_undo),
        if (canImportPredictions(project)) item(_ReviewAction.importPredictions, LucideIcons.inbox, l.predict_import),
      ],
    );
  }

  Future<void> _undoAutoLabel(BuildContext context, WidgetRef ref) async {
    final r = await undoLastAutoLabelRun(ref, project.id);
    if (r != null && context.mounted) GlobalAlertManager.show(context, autoLabelUndoMessage(context, r), type: AlertType.success);
  }
}

/// 목록 줄이 살짝 아래에서 떠오르며 나타납니다([animate]가 아니면 그대로).
class _RowEntrance extends StatelessWidget {
  final bool animate;
  final int delay;
  final Widget child;
  const _RowEntrance({super.key, required this.animate, required this.delay, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!animate) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 180 + delay * 25),
      curve: Interval(delay * 25 / (180 + delay * 25), 1, curve: Curves.easeOutCubic),
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 8 * (1 - v)), child: child),
      ),
      child: child,
    );
  }
}

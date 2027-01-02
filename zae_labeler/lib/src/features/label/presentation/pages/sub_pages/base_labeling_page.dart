// lib/src/features/label/presentation/pages/sub_pages/base_labeling_page.dart
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/src/core/models/label/label_taxonomy.dart' show LabelingModeTaxonomy;
import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/core/models/label/data_compatibility.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart' show LabelStatus;

import '../../../../autolabel/autolabel.dart' show AskAiButton, AutoLabelButton;
import '../../../../cloud/cloud.dart' show SubmitButton, canApproveProvider, needsSubmitProvider;
import '../../../../project/project.dart';
import '../../../../review/review.dart';
import '../../../../settings/settings.dart';
import '../../../../../core/models/project/project_review.dart';
import '../../../application/view_models/labeling_view_model.dart';
import '../../dialogs/export_dialog.dart';
import '../../widgets/item_browser.dart';
import '../../widgets/animated_segment_bar.dart';
import '../../widgets/classification_label_selector.dart' show classColorFor;
import '../../widgets/labeling_status_strip.dart';
import '../../widgets/labeling_film_strip.dart';
import '../../widgets/navigation_buttons.dart';
import '../../widgets/save_state_indicator.dart';
import '../../widgets/quick_menu.dart' show isTouchPlatform;
import '../../widgets/shortcut_help_dialog.dart';
import '../../widgets/slide_switcher.dart';
import '../../widgets/zoom_pan_canvas.dart';
import '../../widgets/viewers/viewer_builder.dart';
import '../../widgets/labeling_page_parts.dart';
import '../../widgets/guide/labeling_guide.dart' show showLabelingGuide;

import 'package:zae_labeler/src/shared/ui/guide/guide_dialog.dart' show GuideButton;
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

export '../../widgets/labeling_page_parts.dart' show aiDraftColor;

/// 넓은 화면 기준 폭: 이 이상이면 뷰어 옆에 패널을 둡니다.
const double kLabelingWideLayout = 900;

/// 휴대폰 폭: 이보다 좁으면 아래쪽 이동 막대를 한 줄로 줄이고 단축키 버튼을 숨깁니다.
const double kLabelingCompactLayout = 600;

/// 라벨링 페이지 공통 골격 (템플릿 메서드).
///
/// ```
/// ┌ 앱바: 프로젝트명 · 위치/파일명 · 저장 상태 · 단축키 · 내보내기(형식 선택) ┐
/// │ 뷰어 (이미지는 확대/이동)            │ 패널 (클래스·도구)       │   ← 좁은 화면에서는 패널이 아래로
/// │ 상태 줄 (번호 칸, 눌러서 이동) + 진행률                          │
/// └ 이전 · 다음 미완료 · 다음                                         ┘
/// ```
///
/// - VM의 생명주기는 Riverpod provider가 소유하므로, 이 위젯은 **구독만** 합니다(dispose하지 않음).
/// - 모드별 페이지는 [buildModeSpecificUI], [handleNumericKeyInput]을 구현하고,
///   필요하면 [buildViewer], [handleExtraKey], [extraShortcuts], [supportsAutoAdvance], [zoomable]을 override합니다.
abstract class BaseLabelingPage<T extends LabelingViewModel> extends StatelessWidget {
  final T viewModel;

  const BaseLabelingPage({super.key, required this.viewModel});

  /// 라벨을 고르면 자동으로 다음 항목으로 넘어가는 설정을 보여줄지.
  bool get supportsAutoAdvance => false;

  /// 이미지 뷰어 확대/이동을 허용할지(그리기 모드는 끕니다).
  bool get zoomable => true;

  /// 항목을 넘길 때 옆으로 밀려 바뀌는 전환을 쓸지(좌우 밀기로 넘기는 분류 화면).
  bool get animatesNavigation => zoomable;

  /// 번호 칸 대신 필름 띠(작은 그림 + 붙은 라벨)를 쓸지. 분류 화면만 켭니다.
  bool get usesFilmStrip => false;

  /// 필름 띠에서 항목 [index] 아래에 보일 라벨.
  @protected
  List<StripLabel> stripLabelsAt(T vm, int index) => const [];

  Widget _filmStrip(T vm, {required bool compact}) => LabelingFilmStrip(
    count: vm.totalCount,
    currentIndex: vm.currentIndex,
    compact: compact,
    thumbnailAt: (context, i) {
      final info = vm.thumbnailInfoAt(i);
      return info == null ? null : ItemThumbnail(key: ValueKey('film-thumb-${info.id}'), info: info, loader: vm.dataManager.thumbnails);
    },
    nameAt: vm.itemNameAt,
    labelsAt: (i) => stripLabelsAt(vm, i),
    statusAt: vm.statusAt,
    stageAt: vm.stageAt,
    onTap: vm.jumpTo,
  );

  /// 뷰어가 그림을 그릴 때 쓰는 이미지 공급자(다음·이전 그림 미리 풀기에 같은 것을 씁니다).
  /// 그리기 화면은 원본 크기 그대로([rawImageProvider])를 씁니다.
  @protected
  ImageProvider? viewerProviderFor(Object source) => viewerImageProvider(source);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      // 라벨링 종료 시 true를 반환 → 호출 측(ProjectTile)이 진행률 요약을 새로고침
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, true);
      },
      child: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) => Consumer(
          builder: (context, ref, _) {
            final vm = viewModel;
            // 검수 표시(AI 초벌·확인)가 바뀌면 번호 칸·진행률·패널을 다시 그립니다.
            ref.watch(projectByIdProvider(vm.project.id).select((p) => p?.review));
            return Scaffold(
              appBar: buildAppBar(context, vm),
              body: Focus(
                autofocus: true,
                onKeyEvent: (_, event) => _handleKeyEvent(context, event, vm),
                child: vm.totalCount == 0 ? Center(child: Text(AppLocalizations.of(context)!.labeling_noData)) : _buildBody(context, vm),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, T vm) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= kLabelingWideLayout;
        final compact = constraints.maxWidth < kLabelingCompactLayout;
        final scheme = Theme.of(context).colorScheme;
        final light = Theme.of(context).brightness == Brightness.light;
        // 뷰어는 옅은 회색 바탕 위에 두어 이미지 가장자리가 드러나게 합니다.
        final incompatible = _isIncompatible(vm);
        final inner = incompatible
            ? LabelingIncompatibleItem(vm: vm)
            : animatesNavigation
            // 그림·그리기 층은 따로 그립니다(저장 표시·패널이 바뀌어도 다시 그리지 않게).
            ? SlideSwitcher(
                index: vm.currentIndex,
                child: RepaintBoundary(child: buildViewer(context, vm)),
              )
            : ClipRect(child: RepaintBoundary(child: buildViewer(context, vm)));
        final showHint = !incompatible && zoomable && vm.currentData.fileType == FileType.image;
        final loc = AppLocalizations.of(context)!;
        // 작업 공간은 틀(머리말·패널·하단 막대)보다 한 단계 어둡게 깔아 영역이 갈리게 합니다.
        final viewer = ColoredBox(
          color: light ? scheme.surfaceContainerHigh : scheme.surfaceContainerLowest,
          child: Stack(
            children: [
              // 좁은 화면: 흰 카드 없이 작업 공간 바탕에 바로 놓아 이미지 위아래 빈 곳이 큰 흰 상자로 보이지 않게 합니다.
              if (compact && !incompatible && vm.currentData.fileType == FileType.image)
                Positioned.fill(child: inner)
              else
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.all(compact ? 6 : 14),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: light ? scheme.surfaceContainerLowest : scheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: light ? 0.06 : 0.3),
                            blurRadius: 18,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(borderRadius: BorderRadius.circular(AppTheme.radiusLg), child: inner),
                    ),
                  ),
                ),
              // 다음·이전 그림을 미리 풀어 두어 넘길 때 비어 보이지 않게
              // (보이지 않는 도우미는 Positioned로: 겹침 영역의 크기를 바꾸지 않게)
              Positioned(
                left: 0,
                top: 0,
                child: NeighborImagePrecache(vm: vm, providerFor: viewerProviderFor),
              ),
              // 마지막 항목까지 끝내면 한 번 알려 줍니다
              Positioned(
                left: 0,
                top: 0,
                child: LabelingCompletionWatcher(
                  vm: vm,
                  onComplete: (ctx) => ScaffoldMessenger.maybeOf(ctx)
                    ?..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        key: const Key('labeling-all-done'),
                        behavior: SnackBarBehavior.floating,
                        width: 360,
                        content: Row(
                          children: [
                            const Icon(LucideIcons.partyPopper, color: Colors.amber),
                            const SizedBox(width: 10),
                            Expanded(child: Text(AppLocalizations.of(ctx)!.labeling_allComplete)),
                          ],
                        ),
                      ),
                    ),
                ),
              ),
              // 방금 고른 라벨을 잠깐 보여 줍니다(자동으로 넘겨도 무엇을 골랐는지 보이게).
              Positioned(
                left: 0,
                right: 0,
                top: compact ? 12 : 26,
                child: IgnorePointer(
                  child: Center(child: LabelPickToast(vm: vm)),
                ),
              ),
              if (showHint)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: compact ? 14 : 24,
                  child: IgnorePointer(
                    child: Center(
                      // 몇 초 보여 준 뒤 사라집니다(계속 그림을 가리지 않게)
                      child: _FadingHint(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(AppTheme.radiusPill)),
                          child: Text(
                            isTouchPlatform(context) ? loc.classify_swipeHint : loc.classify_wheelHint,
                            key: const Key('viewer-input-hint'),
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
        final panelColor = light ? scheme.surfaceContainerLowest : scheme.surfaceContainer;
        final panel = _buildPanel(context, vm, wide: wide);
        return Column(
          children: [
            LabelingFirstUseTip(kind: vm.project.mode.taxonomy.kind),
            Expanded(
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: viewer),
                        const VerticalDivider(width: 1),
                        SizedBox(
                          width: 300,
                          child: Material(
                            color: panelColor,
                            child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 16), child: panel),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        Expanded(child: viewer),
                        const Divider(height: 1),
                        // 좁은 화면: 그림과 클래스 버튼 사이에 필름 띠(앞뒤 항목과 붙은 라벨)
                        if (usesFilmStrip && vm.totalCount > 1)
                          ColoredBox(color: light ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest, child: _filmStrip(vm, compact: true)),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.4, minWidth: double.infinity),
                          child: Material(
                            color: panelColor,
                            child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 4), child: panel),
                          ),
                        ),
                      ],
                    ),
            ),
            // 하단 이동 막대: 위쪽 선 + 위로 번지는 옅은 그림자로 작업 공간과 갈라 놓습니다.
            DecoratedBox(
              decoration: BoxDecoration(
                color: panelColor,
                border: Border(top: BorderSide(color: Theme.of(context).dividerTheme.color ?? scheme.outlineVariant)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: light ? 0.05 : 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: compact
                  ? Material(type: MaterialType.transparency, child: buildNavigator(context, vm, compact: true))
                  : Material(
                      type: MaterialType.transparency,
                      child: Column(
                        children: [
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const SizedBox(width: 8),
                              IconButton(
                                key: const Key('item-browser-button'),
                                visualDensity: VisualDensity.compact,
                                tooltip: '${AppLocalizations.of(context)!.itemBrowser_open} (J)',
                                icon: const Icon(LucideIcons.fileSearch),
                                onPressed: () => showItemBrowserDialog(context, vm),
                              ),
                              Expanded(
                                child: usesFilmStrip
                                    ? _filmStrip(vm, compact: false)
                                    : LabelingStatusStrip(
                                        count: vm.totalCount,
                                        currentIndex: vm.currentIndex,
                                        statusAt: vm.statusAt,
                                        isAiDraft: vm.isAiDraftAt,
                                        classColorAt: (i) {
                                          final c = vm.classIndexAt(i);
                                          return c == null ? null : classColorFor(c);
                                        },
                                        onTap: vm.jumpTo,
                                      ),
                              ),
                            ],
                          ),
                          buildNavigator(context, vm),
                        ],
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPanel(BuildContext context, T vm, {required bool wide}) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: wide ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (vm.isAiDraft(vm.currentItemId) && vm.statusAt(vm.currentIndex) != LabelStatus.incomplete) ...[
          Consumer(
            builder: (context, ref, _) =>
                LabelingAiDraftCard(vm: vm, canConfirm: ref.watch(canApproveProvider(vm.project.id)), onConfirm: () => _confirmAiDraft(context, vm)),
          ),
          SizedBox(height: wide ? 14 : 10),
        ],
        // 검수 결과 알림: 수정 요청(메모, 고쳤는지), 승인한 뒤 바뀜(승인한 내용은 따로 남지 않아 되돌리기는 없음)
        Consumer(
          builder: (context, ref, _) {
            final mark = ref.watch(reviewMarkProvider((vm.project.id, vm.currentItemId)));
            if (vm.totalCount == 0) return const SizedBox.shrink();
            final Widget banner;
            if (mark?.status == ReviewStatus.needsFix) {
              final fixed = vm.reviewOf().isFixedSinceFlag(vm.currentItemId, vm.savedLabelOf(vm.currentItemId));
              banner = LabelingNeedsFixBanner(note: mark!.note, fixed: fixed, submit: ref.watch(needsSubmitProvider(vm.project.id)));
            } else if (vm.stageAt(vm.currentIndex).changed) {
              banner = const LabelingChangedBanner();
            } else {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: EdgeInsets.only(bottom: wide ? 14 : 10),
              child: banner,
            );
          },
        ),
        if (wide) ...[
          LabelingTaskHeader(vm: vm),
          const SizedBox(height: 18),
          Text(panelTitle(loc), style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 10),
        ],
        buildModeSpecificUI(context, vm, wide: wide),
        if (supportsAutoAdvance)
          Consumer(
            builder: (context, ref, _) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(loc.labeling_autoAdvance),
              value: ref.watch(autoAdvanceProvider),
              onChanged: (v) => ref.read(autoAdvanceProvider.notifier).set(v),
            ),
          ),
      ],
    );
  }

  /// 공통 AppBar: 제목·현재 위치, 저장 상태, 단축키 안내, 내보내기.
  PreferredSizeWidget buildAppBar(BuildContext context, T vm) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final position = vm.totalCount == 0 ? '0 / 0' : '${vm.currentIndex + 1} / ${vm.totalCount}';
    final labeledActions = MediaQuery.sizeOf(context).width >= 1100;
    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(vm.project.name, overflow: TextOverflow.ellipsis),
          if (vm.totalCount > 0)
            Row(
              children: [
                // 지금 항목이 완료인지 한눈에(좁은 화면에는 상태를 보여 줄 옆 패널이 없음)
                _CurrentStatus(status: vm.statusAt(vm.currentIndex)),
                Flexible(
                  child: Text(
                    loc.labeling_position(position, vm.currentItemName),
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
        ],
      ),
      // 넓은 화면은 자주 쓰는 버튼(검수·AI에게 묻기·내보내기)에 이름을 함께 씁니다.
      actions: [
        SaveStateIndicator(state: vm.saveState, onRetry: vm.retrySave),
        const SizedBox(width: 8),
        if (vm.totalCount > 0) SubmitButton(project: vm.project, itemId: vm.currentItemId, label: vm.currentLabel, showLabel: labeledActions),
        if (vm.totalCount > 0) ReviewMarkButton(projectId: vm.project.id, itemId: vm.currentItemId, label: vm.currentLabel, showLabel: labeledActions),
        if (vm.totalCount > 0)
          AutoLabelButton(
            project: vm.project,
            onClosed: (now) => _afterAutoLabel(vm, reviewNow: now),
          ),
        AskAiButton(project: vm.project, showLabel: labeledActions),
        if (labeledActions)
          TextButton.icon(
            key: const Key('labeling-export'),
            icon: const Icon(LucideIcons.fileDown, size: 20),
            label: Text(loc.labeling_export),
            onPressed: () => showExportDialog(context, vm.project),
          )
        else
          IconButton(icon: const Icon(LucideIcons.fileDown), tooltip: loc.export_title, onPressed: () => showExportDialog(context, vm.project)),
        GuideButton(onPressed: () => showLabelingGuide(context, vm.project.mode.taxonomy.kind)),
        if (MediaQuery.sizeOf(context).width >= kLabelingCompactLayout)
          IconButton(icon: const Icon(LucideIcons.keyboard), tooltip: loc.labeling_shortcuts, onPressed: () => _showShortcuts(context)),
        const SizedBox(width: 4),
      ],
    );
  }

  /// 라벨링 뷰어. 렌더 소스는 VM이 이동 시점에 미리 준비하므로 여기서는 동기적으로 읽기만 합니다.
  /// 이미지는 확대/이동할 수 있고, 항목을 옮기면 배율이 초기화됩니다.
  Widget buildViewer(BuildContext context, T vm) {
    if (vm.isRenderPending) return const Center(child: CircularProgressIndicator());
    final viewer = ViewerBuilder.fromSource(source: vm.currentRenderable(), data: vm.currentData);
    if (!zoomable || vm.currentData.fileType != FileType.image) return viewer;
    // 휠·두 손가락: 확대, 확대 중 끌기: 이동, 터치로 좌우 밀기: 이전/다음 항목
    return ZoomPanCanvas(
      key: ValueKey('zoom-${vm.currentIndex}'),
      maxScale: 8,
      dragToPan: true,
      showControls: !isTouchPlatform(context),
      onSwipe: (d) => d > 0 ? vm.moveNext() : vm.movePrevious(),
      child: SizedBox.expand(child: viewer),
    );
  }

  /// 하단 이전/다음 + 다음 미완료. [compact]이면 한 줄(가운데: 진행률, 누르면 항목 목록).
  Widget buildNavigator(BuildContext context, T vm, {bool compact = false}) => NavigationButtons(
    onPrevious: vm.movePrevious,
    onNext: vm.moveNext,
    onNextIncomplete: () => _moveToNextIncomplete(context, vm),
    hasPrevious: vm.hasPrevious,
    hasNext: vm.hasNext,
    compact: compact,
    center: compact
        ? LabelingCompactProgress(vm: vm, onTap: () => _showItemSheet(context, vm))
        : ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: buildProgressBar(context, vm)),
  );

  /// 휴대폰: 항목 찾기(검색·필터·썸네일)와 진행률을 아래 시트로 보여 줍니다.
  void _showItemSheet(BuildContext context, T vm) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.8,
          child: ItemBrowser(
            vm: vm,
            onSelect: (i) {
              Navigator.pop(sheetContext);
              vm.jumpTo(i);
            },
            footer: ListenableBuilder(listenable: vm, builder: (c, _) => buildProgressBar(c, vm)),
          ),
        ),
      ),
    );
  }

  /// 진행률 바 + 색 점 범례(완료·경고·미완료)
  Widget buildProgressBar(BuildContext context, T vm) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = StatusColors.of(context);
    final total = vm.totalCount;
    final percent = total == 0 ? 0 : (vm.completeCount * 100 / total).floor();
    final ai = vm.aiDraftCount;
    final human = vm.completeCount - ai;
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    Widget legend(Color color, String label, int n) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text('$label $n', style: muted),
      ],
    );
    // 이동 버튼 사이가 좁으면 범례는 빼고 막대와 %만 보여 줍니다.
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < 140) return const SizedBox.shrink();
        final roomy = box.maxWidth >= 300;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      // 라벨을 달면 막대가 부드럽게 차오릅니다
                      child: AnimatedSegmentBar(
                        key: const Key('labeling-progress-bar'),
                        segments: [
                          (count: human, color: colors.complete),
                          (count: ai, color: aiDraftColor(context)),
                          (count: vm.warningCount, color: colors.warning),
                          (count: total - vm.completeCount - vm.warningCount, color: colors.incomplete),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // 숫자도 함께 올라갑니다
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: percent.toDouble()),
                    duration: const Duration(milliseconds: 400),
                    builder: (context, v, _) =>
                        Text('${v.round()}%', style: theme.textTheme.labelLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                  ),
                ],
              ),
              if (roomy) const SizedBox(height: 6),
              if (roomy)
                Semantics(
                  label: loc.labeling_status_summary(vm.completeCount, vm.warningCount, vm.incompleteCount),
                  child: Wrap(
                    spacing: 14,
                    runSpacing: 4,
                    children: [
                      legend(colors.complete, loc.status_complete, human),
                      if (ai > 0) legend(aiDraftColor(context), loc.status_aiDraft, ai),
                      legend(colors.warning, loc.status_warning, vm.warningCount),
                      legend(colors.incomplete, loc.status_incomplete, vm.incompleteCount),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget buildModeSpecificUI(BuildContext context, T vm, {required bool wide});

  /// 넓은 화면 패널에서 모드별 UI 위에 붙는 제목.
  String panelTitle(AppLocalizations loc) => loc.labeling_classes;

  /// 지금 항목이 이 라벨링 종류에서 열 수 없는 형식인지(예: 키포인트 프로젝트의 .md 파일).
  bool _isIncompatible(T vm) {
    if (vm.isRenderPending || vm.totalCount == 0) return false;
    final mode = vm.project.mode;
    final t = vm.currentData.fileType;
    if (t != FileType.unsupported) return !mode.acceptsFileType(t);
    return !mode.accepts(vm.currentData.dataInfo);
  }

  /// 숫자 키(1~9 → index 0~8) 입력 처리
  void handleNumericKeyInput(T vm, int index);

  /// 모드별 추가 단축키. 처리했으면 true.
  bool handleExtraKey(BuildContext context, KeyDownEvent event, T vm) => false;

  /// 단축키 안내에 덧붙일 모드별 항목.
  List<ShortcutEntry> extraShortcuts(AppLocalizations loc) => const [];

  KeyEventResult _handleKeyEvent(BuildContext context, KeyEvent event, T vm) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (handleExtraKey(context, event, vm)) return KeyEventResult.handled;
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.backspace) {
      vm.movePrevious();
    } else if (key == LogicalKeyboardKey.arrowRight) {
      vm.moveNext();
    } else if (key == LogicalKeyboardKey.home) {
      vm.moveFirst();
    } else if (key == LogicalKeyboardKey.end) {
      vm.moveLast();
    } else if (key == LogicalKeyboardKey.keyN) {
      _moveToNextIncomplete(context, vm);
    } else if (key == LogicalKeyboardKey.keyJ) {
      if (MediaQuery.sizeOf(context).width < kLabelingCompactLayout) {
        _showItemSheet(context, vm);
      } else {
        showItemBrowserDialog(context, vm);
      }
    } else if (key == LogicalKeyboardKey.keyA || key == LogicalKeyboardKey.keyF) {
      if (HardwareKeyboard.instance.isControlPressed || HardwareKeyboard.instance.isMetaPressed) return KeyEventResult.ignored;
      final status = key == LogicalKeyboardKey.keyA ? ReviewStatus.approved : ReviewStatus.needsFix;
      // AI 초벌이면 A는 "확인하고 다음"
      if (status == ReviewStatus.approved && vm.isAiDraft(vm.currentItemId)) {
        _confirmAiDraft(context, vm);
        return KeyEventResult.handled;
      }
      toggleReviewMark(ProviderScope.containerOf(context, listen: false), vm.project.id, vm.currentItemId, status, label: vm.currentLabel);
    } else if (key == LogicalKeyboardKey.slash || key == LogicalKeyboardKey.question || key == LogicalKeyboardKey.f1) {
      _showShortcuts(context);
    } else if (key.keyId >= LogicalKeyboardKey.digit1.keyId && key.keyId <= LogicalKeyboardKey.digit9.keyId) {
      handleNumericKeyInput(vm, key.keyId - LogicalKeyboardKey.digit1.keyId);
    } else if (key.keyId >= LogicalKeyboardKey.numpad1.keyId && key.keyId <= LogicalKeyboardKey.numpad9.keyId) {
      handleNumericKeyInput(vm, key.keyId - LogicalKeyboardKey.numpad1.keyId);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// AI 초벌을 사람이 확인(확정)하고 다음 손볼 항목으로 이동합니다.
  /// 확인 권한이 없는 작업자는 확인 없이 다음으로만 갑니다(확인은 검수자가 함).
  Future<void> _confirmAiDraft(BuildContext context, T vm) async {
    final id = vm.currentItemId;
    if (id.isEmpty) return;
    final container = ProviderScope.containerOf(context, listen: false);
    if (!container.read(canApproveProvider(vm.project.id))) {
      await _moveToNextIncomplete(context, vm);
      return;
    }
    await container.read(projectListProvider.notifier).setReviewMark(vm.project.id, id, approvalFor(vm.currentLabel));
    if (context.mounted) await _moveToNextIncomplete(context, vm);
  }

  /// AI 초벌 대화상자를 닫은 뒤: 바뀐 라벨을 다시 읽고, "지금 확인하기"였으면 첫 AI 초벌로 갑니다.
  Future<void> _afterAutoLabel(T vm, {required bool reviewNow}) async {
    await vm.reloadLabels();
    if (!reviewNow) return;
    final i = vm.firstAiDraftIndex();
    if (i != null) await vm.jumpTo(i);
  }

  Future<void> _moveToNextIncomplete(BuildContext context, T vm) async {
    final moved = await vm.moveToNextIncomplete();
    if (!moved && context.mounted) GlobalAlertManager.show(context, AppLocalizations.of(context)!.labeling_allComplete, type: AlertType.success);
  }

  void _showShortcuts(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    showShortcutHelp(context, [
      (['←', '→'], loc.shortcut_prevNext),
      (['Home', 'End'], loc.shortcut_firstLast),
      (['N'], loc.shortcut_nextIncomplete),
      (['J'], loc.shortcut_itemBrowser),
      (['A'], loc.shortcut_reviewApprove),
      (['F'], loc.shortcut_reviewNeedsFix),
      (['1', '…', '9'], loc.shortcut_selectClass),
      ...extraShortcuts(loc),
      if (zoomable) (['⇕'], loc.shortcut_zoom),
      (['?'], loc.shortcut_help),
    ]);
  }
}

/// 머리말 아래 줄 앞의 상태 표시: 완료·경고는 색 글자, 미완료는 회색 점.
class _CurrentStatus extends StatelessWidget {
  final LabelStatus status;
  const _CurrentStatus({required this.status});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final colors = StatusColors.of(context);
    final (color, text) = switch (status) {
      LabelStatus.complete => (colors.complete, loc.status_complete),
      LabelStatus.warning => (colors.warning, loc.status_warning),
      LabelStatus.incomplete => (colors.incomplete, loc.status_incomplete),
    };
    return Padding(
      key: ValueKey('current-status-${status.name}'),
      padding: const EdgeInsets.only(right: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 라벨 있음은 체크 표시만(좁은 앱바에서 글자가 넘치지 않게), 주의만 글자로
          if (status == LabelStatus.complete)
            Tooltip(
              message: text,
              child: Icon(LucideIcons.circleCheck, size: 14, color: color),
            )
          else
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          if (status == LabelStatus.warning) ...[
            const SizedBox(width: 4),
            Text(
              text,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ],
      ),
    );
  }
}

/// 화면에 처음 보일 때 몇 초 보였다가 서서히 사라지는 안내.
class _FadingHint extends StatefulWidget {
  final Widget child;
  const _FadingHint({required this.child});

  @override
  State<_FadingHint> createState() => _FadingHintState();
}

class _FadingHintState extends State<_FadingHint> {
  bool _visible = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedOpacity(opacity: _visible ? 1 : 0, duration: const Duration(milliseconds: 400), child: widget.child);
}

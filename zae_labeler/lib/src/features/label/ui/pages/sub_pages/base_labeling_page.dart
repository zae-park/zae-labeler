// lib/src/features/label/ui/pages/sub_pages/base_labeling_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zae_labeler/src/shared/ui/common_widgets.dart';
import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/core/models/label/data_compatibility.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart' show LabelStatus;
import 'package:zae_labeler/src/core/models/label/label_taxonomy.dart';

import '../../../../project/ui/widgets/mode_icon.dart';

import '../../../../project/providers/project_providers.dart';
import '../../../../review/providers/review_providers.dart';
import '../../../../review/ui/review_mark_button.dart';
import '../../../../settings/providers/labeling_prefs_provider.dart';
import '../../../../../core/models/project/project_review.dart';
import '../../../view_models/labeling_view_model.dart';
import '../../dialogs/export_dialog.dart';
import '../../widgets/item_browser.dart';
import '../../widgets/labeling_status_strip.dart';
import '../../widgets/navigation_buttons.dart';
import '../../widgets/save_state_indicator.dart';
import '../../widgets/quick_menu.dart' show isTouchPlatform;
import '../../widgets/shortcut_help_dialog.dart';
import '../../widgets/slide_switcher.dart';
import '../../widgets/zoom_pan_canvas.dart';
import '../../widgets/viewers/viewer_builder.dart';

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
            ? _IncompatibleItem(vm: vm)
            : animatesNavigation
            ? SlideSwitcher(index: vm.currentIndex, child: buildViewer(context, vm))
            : ClipRect(child: buildViewer(context, vm));
        final showHint = !incompatible && zoomable && vm.currentData.fileType == FileType.image;
        final loc = AppLocalizations.of(context)!;
        // 작업 공간은 틀(머리말·패널·하단 막대)보다 한 단계 어둡게 깔아 영역이 갈리게 합니다.
        final viewer = ColoredBox(
          color: light ? scheme.surfaceContainerHigh : scheme.surfaceContainerLowest,
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.all(compact ? 6 : 14),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: light ? scheme.surfaceContainerLowest : scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: light ? 0.06 : 0.3),
                          blurRadius: 18,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(borderRadius: BorderRadius.circular(16), child: inner),
                  ),
                ),
              ),
              if (showHint)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: compact ? 14 : 24,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(999)),
                        child: Text(
                          isTouchPlatform(context) ? loc.classify_swipeHint : loc.classify_wheelHint,
                          key: const Key('viewer-input-hint'),
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Colors.white),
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
            const _FirstUseTip(),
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
                                icon: const Icon(Icons.manage_search_rounded),
                                onPressed: () => showItemBrowserDialog(context, vm),
                              ),
                              Expanded(
                                child: LabelingStatusStrip(
                                  count: vm.totalCount,
                                  currentIndex: vm.currentIndex,
                                  statusAt: vm.statusAt,
                                  isAiDraft: vm.isAiDraftAt,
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
          _AiDraftCard(vm: vm, onConfirm: () => _confirmAiDraft(context, vm)),
          SizedBox(height: wide ? 14 : 10),
        ],
        if (wide) ...[
          _TaskHeader(vm: vm),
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
    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(vm.project.name, overflow: TextOverflow.ellipsis),
          if (vm.totalCount > 0)
            Text(
              loc.labeling_position(position, vm.currentItemName),
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
        ],
      ),
      actions: [
        SaveStateIndicator(state: vm.saveState, onRetry: vm.retrySave),
        const SizedBox(width: 8),
        if (vm.totalCount > 0) ReviewMarkButton(projectId: vm.project.id, itemId: vm.currentItemId),
        if (MediaQuery.sizeOf(context).width >= kLabelingCompactLayout)
          IconButton(icon: const Icon(Icons.keyboard_outlined), tooltip: loc.labeling_shortcuts, onPressed: () => _showShortcuts(context)),
        IconButton(icon: const Icon(Icons.file_download_outlined), tooltip: loc.export_title, onPressed: () => showExportDialog(context, vm.project)),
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
        ? _CompactProgress(vm: vm, onTap: () => _showItemSheet(context, vm))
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
                      child: SizedBox(
                        height: 8,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (human > 0)
                              Expanded(
                                flex: human,
                                child: ColoredBox(color: colors.complete),
                              ),
                            if (ai > 0)
                              Expanded(
                                flex: ai,
                                child: ColoredBox(color: aiDraftColor(context)),
                              ),
                            if (vm.warningCount > 0)
                              Expanded(
                                flex: vm.warningCount,
                                child: ColoredBox(color: colors.warning),
                              ),
                            if (total - vm.completeCount - vm.warningCount > 0)
                              Expanded(
                                flex: total - vm.completeCount - vm.warningCount,
                                child: ColoredBox(color: colors.incomplete),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('$percent%', style: theme.textTheme.labelLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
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
      toggleReviewMark(ProviderScope.containerOf(context, listen: false), vm.project.id, vm.currentItemId, status);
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
  Future<void> _confirmAiDraft(BuildContext context, T vm) async {
    final id = vm.currentItemId;
    if (id.isEmpty) return;
    await ProviderScope.containerOf(context, listen: false).read(projectListProvider.notifier).setReviewMark(vm.project.id, id, const ReviewMark.approved());
    if (context.mounted) await _moveToNextIncomplete(context, vm);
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

/// 처음 라벨링할 때만 보이는 단축키 팁. 닫으면 다시 보이지 않습니다.
class _FirstUseTip extends ConsumerWidget {
  const _FirstUseTip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(labelingTipSeenProvider)) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Color.alphaBlend(scheme.primaryContainer.withValues(alpha: 0.6), scheme.surface),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(Icons.lightbulb_outline, color: scheme.onSecondaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(loc.labeling_tip, style: TextStyle(color: scheme.onSecondaryContainer)),
            ),
            TextButton(onPressed: () => ref.read(labelingTipSeenProvider.notifier).dismiss(), child: Text(loc.common_gotIt)),
          ],
        ),
      ),
    );
  }
}

/// 휴대폰 이동 막대 가운데: 얇은 진행률 + "3 / 120 · 완료 40". 누르면 항목 목록.
class _CompactProgress extends StatelessWidget {
  final LabelingViewModel vm;
  final VoidCallback onTap;

  const _CompactProgress({required this.vm, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = StatusColors.of(context);
    final total = vm.totalCount == 0 ? 1 : vm.totalCount;
    return InkWell(
      key: const Key('compact-progress'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${vm.currentIndex + 1} / ${vm.totalCount}', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(value: vm.completeCount / total, minHeight: 4, color: colors.complete, backgroundColor: colors.incomplete),
            ),
          ],
        ),
      ),
    );
  }
}

/// 넓은 화면 패널 맨 위: 무슨 라벨링인지, 어떻게 고르는지, 이 항목의 상태.
class _TaskHeader extends StatelessWidget {
  final LabelingViewModel vm;
  const _TaskHeader({required this.vm});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mode = vm.project.mode;
    final t = mode.taxonomy;
    final hint = switch (t.kind) {
      LabelKind.item || LabelKind.pair => switch (t.classes) {
        ClassCardinality.exclusive => l.taxo_classes_exclusive_hint,
        ClassCardinality.multiLabel => l.taxo_classes_multiLabel_hint,
        ClassCardinality.binary => l.taxo_classes_binary_hint,
      },
      _ => kindDesc(l, t.kind),
    };
    final colors = StatusColors.of(context);
    final status = vm.totalCount == 0 ? LabelStatus.incomplete : vm.statusAt(vm.currentIndex);
    final (Color c, IconData icon, String text) = switch (status) {
      LabelStatus.complete => (colors.complete, Icons.check_circle_rounded, l.status_complete),
      LabelStatus.warning => (colors.warning, Icons.error_outline_rounded, l.status_warning),
      LabelStatus.incomplete => (scheme.onSurfaceVariant, Icons.radio_button_unchecked_rounded, l.status_incomplete),
    };
    return Container(
      key: const Key('task-header'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primaryContainer.withValues(alpha: 0.7), scheme.primaryContainer.withValues(alpha: 0.25)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ModeIconBox(mode: mode, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Text(kindLabel(l, t.kind), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Container(
                  key: ValueKey(status),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: scheme.surface.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(999)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 14, color: c),
                      const SizedBox(width: 4),
                      Text(
                        text,
                        style: theme.textTheme.labelSmall?.copyWith(color: c, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(hint, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant, height: 1.4)),
        ],
      ),
    );
  }
}

/// 이 라벨링 종류에서 열 수 없는 형식의 항목 자리.
class _IncompatibleItem extends StatelessWidget {
  final LabelingViewModel vm;
  const _IncompatibleItem({required this.vm});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final type = vm.currentData.fileType != FileType.unsupported ? vm.currentData.fileType : dataFileTypeOf(vm.currentData.dataInfo);
    return Center(
      key: const Key('incompatible-item'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: scheme.errorContainer, shape: BoxShape.circle),
                child: Icon(fileTypeIcon(type), size: 30, color: scheme.onErrorContainer),
              ),
              const SizedBox(height: 14),
              Text(l.labeling_incompatibleTitle(kindLabel(l, vm.project.mode.taxonomy.kind)), textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                l.labeling_incompatibleBody(fileTypeName(l, type)),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              if (vm.hasNext) FilledButton.tonalIcon(onPressed: vm.moveNext, icon: const Icon(Icons.skip_next_rounded), label: Text(l.navigation_next)),
            ],
          ),
        ),
      ),
    );
  }
}

/// AI 초벌(확인 대기) 표시 색
Color aiDraftColor(BuildContext context) => Theme.of(context).colorScheme.tertiary;

/// 현재 항목이 AI 초벌이면 패널 맨 위에: 누가 초벌했는지, 고쳤는지, 확인하고 다음.
class _AiDraftCard extends ConsumerWidget {
  final LabelingViewModel vm;
  final VoidCallback onConfirm;
  const _AiDraftCard({required this.vm, required this.onConfirm});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mark = ref.watch(reviewMarkProvider((vm.project.id, vm.currentItemId)));
    final agent = (mark?.note.trim().isNotEmpty ?? false) ? mark!.note.trim() : 'AI';
    final edited = mark?.edited ?? false;
    return Container(
      key: const Key('ai-draft-card'),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Color.alphaBlend(scheme.tertiaryContainer.withValues(alpha: 0.7), scheme.surface),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.tertiary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.smart_toy_outlined, size: 18, color: scheme.onTertiaryContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.labeling_aiDraftTitle(agent),
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700, color: scheme.onTertiaryContainer),
                ),
              ),
              if (edited)
                Container(
                  key: const Key('ai-draft-edited'),
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                  decoration: BoxDecoration(color: scheme.surface.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(999)),
                  child: Text(l.labeling_aiDraftEdited, style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(l.labeling_aiDraftBody, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onTertiaryContainer)),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('ai-confirm'),
            style: FilledButton.styleFrom(backgroundColor: scheme.tertiary, foregroundColor: scheme.onTertiary, visualDensity: VisualDensity.compact),
            onPressed: onConfirm,
            icon: const Icon(Icons.check_rounded, size: 18),
            label: Text(isTouchPlatform(context) ? l.labeling_aiConfirmNext : '${l.labeling_aiConfirmNext} (A)'),
          ),
        ],
      ),
    );
  }
}

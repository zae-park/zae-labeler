// lib/src/features/label/presentation/widgets/item_browser.dart
import 'dart:typed_data';

import 'package:zae_labeler/src/core/logic/item_stage.dart';
import 'package:zae_labeler/src/shared/ui/widgets/stage_dot.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/l10n/app_localizations.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/labeling_view_model.dart';
import 'package:zae_labeler/src/features/label/application/view_models/thumbnail_loader.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

import '../../../cloud/cloud.dart';
import '../../../review/review.dart';
import '../../application/export/image_codec.dart' show imageSizeOf;
import 'label_thumbnail.dart' show LabelOverlayPainter;

import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 항목 찾기 필터
enum ItemFilter { all, mine, incomplete, warning, complete, conflict }

/// 데스크톱: 가운데 대화상자로 항목 찾기를 엽니다.
Future<void> showItemBrowserDialog(BuildContext context, LabelingViewModel vm) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 720),
        child: ItemBrowser(
          vm: vm,
          onSelect: (i) {
            Navigator.pop(dialogContext);
            vm.jumpTo(i);
          },
          onClose: () => Navigator.pop(dialogContext),
        ),
      ),
    ),
  );
}

/// 🔎 항목 찾기: 파일 이름·번호 검색, 상태 필터, 목록/썸네일 보기.
///
/// 항목이 수천 개여도 화면에 보이는 줄만 만들고(가상 스크롤), 썸네일은 보이는 항목만 작게 읽습니다.
class ItemBrowser extends StatefulWidget {
  final LabelingViewModel vm;
  final ValueChanged<int> onSelect;
  final VoidCallback? onClose;

  /// 목록 아래에 덧붙일 위젯(휴대폰 시트의 진행률 등)
  final Widget? footer;

  const ItemBrowser({super.key, required this.vm, required this.onSelect, this.onClose, this.footer});

  static const double rowExtent = 56;
  static const double gridExtent = 120;

  @override
  State<ItemBrowser> createState() => _ItemBrowserState();
}

class _ItemBrowserState extends State<ItemBrowser> {
  final _query = TextEditingController();
  final _searchFocus = FocusNode();
  ItemFilter _filter = ItemFilter.all;
  bool _grid = false;
  ScrollController? _scroll;

  LabelingViewModel get vm => widget.vm;

  @override
  void initState() {
    super.initState();
    _query.addListener(_onQuery);
  }

  void _onQuery() => setState(() {});

  /// 키보드 환경에서는 보기·필터를 바꾼 뒤에도 바로 이어서 입력할 수 있게 검색칸으로 돌아갑니다.
  void _refocusSearch() {
    if (MediaQuery.sizeOf(context).width >= 600) _searchFocus.requestFocus();
  }

  @override
  void dispose() {
    _query.dispose();
    _searchFocus.dispose();
    _scroll?.dispose();
    super.dispose();
  }

  /// 검수 메모(수정 필요 메모·AI 제안 에이전트 이름). 앱 밖(테스트 등)에서는 비어 있습니다.
  Map<String, String> _notes = const {};

  void _readNotes(BuildContext context) {
    try {
      final project = ProviderScope.containerOf(context, listen: false).read(projectByIdProvider(vm.project.id));
      _notes = {
        for (final e in (project ?? vm.project).review.marks.entries)
          if (e.value.displayNote.trim().isNotEmpty) e.key: e.value.displayNote.trim(),
      };
    } catch (_) {
      _notes = {
        for (final e in vm.project.review.marks.entries)
          if (e.value.displayNote.trim().isNotEmpty) e.key: e.value.displayNote.trim(),
      };
    }
  }

  /// 공동 작업 라벨 충돌이 있는 항목 id. 앱 밖(테스트 등)에서는 비어 있습니다.
  Set<String> _conflicts = const {};

  void _readConflicts(BuildContext context) {
    try {
      _conflicts = ProviderScope.containerOf(context, listen: false).read(openDisputesProvider(vm.project.id)).keys.toSet();
    } catch (_) {
      _conflicts = const {};
    }
  }

  /// 항목 배정이 있고 내가 맡은 몫이 있으면 그 프로젝트(아니면 null).
  Project? _assigned;
  String? _me;

  void _readAssign(BuildContext context) {
    try {
      final c = ProviderScope.containerOf(context, listen: false);
      final p = c.read(projectByIdProvider(vm.project.id)) ?? vm.project;
      _me = c.read(currentUidProvider);
      _assigned = p.assignees.contains(_me) ? p : null;
    } catch (_) {
      _assigned = null;
    }
  }

  bool _mineAt(int i) => _assigned?.isAssignedTo(vm.itemIdAt(i), _me) ?? false;

  bool _conflictAt(int i) => _conflicts.isNotEmpty && _conflicts.contains(vm.itemIdAt(i));

  /// 검색어가 이름이 아니라 메모에 맞았으면 그 메모.
  String? _noteMatch(int i) {
    final q = _query.text.trim().toLowerCase();
    if (q.isEmpty || _notes.isEmpty) return null;
    if (vm.itemNameAt(i).toLowerCase().contains(q)) return null;
    final note = _notes[vm.itemIdAt(i)];
    return note != null && note.toLowerCase().contains(q) ? note : null;
  }

  bool get _hasThumbnails => vm.totalCount > 0 && vm.thumbnailInfoAt(0) != null;

  bool _matches(int i) {
    final s = vm.statusAt(i);
    return switch (_filter) {
      ItemFilter.all => true,
      ItemFilter.mine => _mineAt(i),
      ItemFilter.incomplete => s != LabelStatus.complete,
      ItemFilter.warning => s == LabelStatus.warning,
      ItemFilter.complete => s == LabelStatus.complete,
      ItemFilter.conflict => _conflictAt(i),
    };
  }

  /// 조건에 맞는 항목 번호(0부터). 숫자를 입력하면 그 번호 항목도 맨 앞에 넣습니다.
  List<int> _results() {
    final q = _query.text.trim().toLowerCase();
    final number = int.tryParse(q);
    final out = <int>[];
    if (number != null && number >= 1 && number <= vm.totalCount && _matches(number - 1)) out.add(number - 1);
    for (var i = 0; i < vm.totalCount; i++) {
      if (number != null && i == number - 1) continue;
      if (!_matches(i)) continue;
      if (q.isNotEmpty && !vm.itemNameAt(i).toLowerCase().contains(q) && !(_notes[vm.itemIdAt(i)]?.toLowerCase().contains(q) ?? false)) continue;
      out.add(i);
    }
    return out;
  }

  int _countFor(ItemFilter f) => switch (f) {
    ItemFilter.all => vm.totalCount,
    ItemFilter.mine => [for (var i = 0; i < vm.totalCount; i++) i].where(_mineAt).length,
    ItemFilter.incomplete => vm.totalCount - vm.completeCount,
    ItemFilter.warning => vm.warningCount,
    ItemFilter.complete => vm.completeCount,
    ItemFilter.conflict => [for (var i = 0; i < vm.totalCount; i++) i].where(_conflictAt).length,
  };

  String _filterLabel(AppLocalizations loc, ItemFilter f) => switch (f) {
    ItemFilter.all => loc.itemBrowser_all,
    ItemFilter.mine => loc.itemBrowser_mine,
    ItemFilter.incomplete => loc.status_incomplete,
    ItemFilter.warning => loc.status_warning,
    ItemFilter.complete => loc.status_complete,
    ItemFilter.conflict => loc.itemBrowser_conflict,
  };

  /// 처음 열 때 현재 항목이 보이도록 스크롤 위치를 정합니다.
  ScrollController _controllerFor(List<int> results, int columns, double viewport) {
    if (_scroll != null) return _scroll!;
    final pos = results.indexOf(vm.currentIndex);
    final extent = _grid ? ItemBrowser.gridExtent : ItemBrowser.rowExtent;
    final row = pos < 0 ? 0 : pos ~/ columns;
    final offset = (row * extent - (viewport - extent) / 2).clamp(0.0, double.infinity);
    return _scroll = ScrollController(initialScrollOffset: offset);
  }

  /// 다음 그리기에서 현재 항목 기준으로 다시 스크롤합니다(이전 컨트롤러는 화면에서 떨어진 뒤 정리).
  void _resetScroll() {
    final old = _scroll;
    _scroll = null;
    if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        _readNotes(context);
        _readConflicts(context);
        _readAssign(context);
        if (_filter == ItemFilter.conflict && _conflicts.isEmpty) _filter = ItemFilter.all;
        if (_filter == ItemFilter.mine && _assigned == null) _filter = ItemFilter.all;
        final results = _results();
        return Column(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
              child: Row(
                children: [
                  Expanded(child: Text(loc.itemBrowser_title, style: theme.textTheme.titleMedium)),
                  Text(
                    loc.itemBrowser_count(results.length, vm.totalCount),
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  if (_hasThumbnails)
                    IconButton(
                      key: const Key('item-view-toggle'),
                      tooltip: _grid ? loc.itemBrowser_list : loc.itemBrowser_grid,
                      icon: Icon(_grid ? LucideIcons.list : LucideIcons.layoutGrid),
                      onPressed: () => setState(() {
                        _grid = !_grid;
                        _resetScroll();
                        _refocusSearch();
                      }),
                    ),
                  if (widget.onClose != null)
                    IconButton(tooltip: MaterialLocalizations.of(context).closeButtonTooltip, icon: const Icon(LucideIcons.x), onPressed: widget.onClose),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                key: const Key('item-search'),
                controller: _query,
                focusNode: _searchFocus,
                autofocus: MediaQuery.sizeOf(context).width >= 600,
                textInputAction: TextInputAction.go,
                decoration: InputDecoration(
                  isDense: true,
                  prefixIcon: const Icon(LucideIcons.search),
                  hintText: loc.itemBrowser_search,
                  suffixIcon: _query.text.isEmpty ? null : IconButton(icon: const Icon(LucideIcons.x), onPressed: _query.clear),
                ),
                onChanged: (_) => _resetScroll(),
                onSubmitted: (_) {
                  if (results.isNotEmpty) widget.onSelect(results.first);
                },
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (final f in ItemFilter.values)
                    if ((f != ItemFilter.conflict || _conflicts.isNotEmpty) && (f != ItemFilter.mine || _assigned != null))
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          key: ValueKey('item-filter-${f.name}'),
                          label: Text('${_filterLabel(loc, f)} ${_countFor(f)}'),
                          selected: _filter == f,
                          onSelected: (_) => setState(() {
                            _filter = f;
                            _resetScroll();
                            _refocusSearch();
                          }),
                        ),
                      ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            Expanded(
              child: results.isEmpty
                  ? Center(child: Text(loc.itemBrowser_empty, style: theme.textTheme.bodyMedium))
                  : LayoutBuilder(
                      builder: (context, c) {
                        final columns = _grid ? (c.maxWidth / ItemBrowser.gridExtent).floor().clamp(1, 12) : 1;
                        final controller = _controllerFor(results, columns, c.maxHeight);
                        return _grid ? _buildGrid(results, columns, controller) : _buildList(results, controller);
                      },
                    ),
            ),
            if (widget.footer != null) widget.footer!,
          ],
        );
      },
    );
  }

  Widget _buildList(List<int> results, ScrollController controller) {
    return ListView.builder(
      key: const Key('item-list'),
      controller: controller,
      itemExtent: ItemBrowser.rowExtent,
      itemCount: results.length,
      itemBuilder: (context, k) {
        final i = results[k];
        return _ItemRow(
          key: ValueKey('item-row-$i'),
          index: i,
          name: _noteMatch(i) == null ? vm.itemNameAt(i) : '${vm.itemNameAt(i)}, ${AppLocalizations.of(context)!.itemBrowser_matchNote(_noteMatch(i)!)}',
          status: vm.statusAt(i),
          stage: vm.stageAt(i),
          conflict: _conflictAt(i),
          current: i == vm.currentIndex,
          thumbnail: vm.thumbnailInfoAt(i),
          loader: vm.dataManager.thumbnails,
          label: _labelAt(i),
          classes: vm.project.classes,
          onTap: () => widget.onSelect(i),
        );
      },
    );
  }

  /// 썸네일에 겹칠 저장된 라벨(이미지 항목만)
  LabelModel? _labelAt(int i) => vm.thumbnailInfoAt(i) == null ? null : vm.savedLabelOf(vm.dataManager.dataInfos[i].id);

  Widget _buildGrid(List<int> results, int columns, ScrollController controller) {
    return GridView.builder(
      key: const Key('item-grid'),
      controller: controller,
      padding: const EdgeInsets.all(4),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, mainAxisExtent: ItemBrowser.gridExtent),
      itemCount: results.length,
      itemBuilder: (context, k) {
        final i = results[k];
        return _ItemTile(
          key: ValueKey('item-tile-$i'),
          index: i,
          name: _noteMatch(i) == null ? vm.itemNameAt(i) : '${vm.itemNameAt(i)}, ${AppLocalizations.of(context)!.itemBrowser_matchNote(_noteMatch(i)!)}',
          status: vm.statusAt(i),
          stage: vm.stageAt(i),
          conflict: _conflictAt(i),
          current: i == vm.currentIndex,
          thumbnail: vm.thumbnailInfoAt(i),
          loader: vm.dataManager.thumbnails,
          label: _labelAt(i),
          classes: vm.project.classes,
          onTap: () => widget.onSelect(i),
        );
      },
    );
  }
}

typedef _Stage = ({ItemStage stage, bool changed});

class _ItemRow extends StatelessWidget {
  final int index;
  final String name;
  final LabelStatus status;
  final _Stage stage;
  final bool conflict;
  final bool current;
  final DataInfo? thumbnail;
  final ThumbnailLoader loader;
  final LabelModel? label;
  final List<String> classes;
  final VoidCallback onTap;

  const _ItemRow({
    super.key,
    required this.index,
    required this.name,
    required this.status,
    required this.stage,
    this.conflict = false,
    required this.current,
    required this.thumbnail,
    required this.loader,
    this.label,
    this.classes = const [],
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: current ? scheme.secondaryContainer : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                child: Text(
                  '${index + 1}',
                  textAlign: TextAlign.right,
                  style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
              const SizedBox(width: 12),
              if (thumbnail != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox.square(
                    dimension: 44,
                    child: ItemThumbnail(info: thumbnail!, loader: loader, label: label, classes: classes),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium),
              ),
              const SizedBox(width: 8),
              if (conflict) ...[Icon(LucideIcons.split, key: ValueKey('item-conflict-$index'), size: 16, color: scheme.error), const SizedBox(width: 6)],
              StageDot(stage: stage.stage, changed: stage.changed, warning: status == LabelStatus.warning, size: 14),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  final int index;
  final String name;
  final LabelStatus status;
  final _Stage stage;
  final bool conflict;
  final bool current;
  final DataInfo? thumbnail;
  final ThumbnailLoader loader;
  final LabelModel? label;
  final List<String> classes;
  final VoidCallback onTap;

  const _ItemTile({
    super.key,
    required this.index,
    required this.name,
    required this.status,
    required this.stage,
    this.conflict = false,
    required this.current,
    required this.thumbnail,
    required this.loader,
    this.label,
    this.classes = const [],
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Tooltip(
        message: name,
        waitDuration: const Duration(milliseconds: 600),
        child: Material(
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusXs),
            side: BorderSide(color: current ? scheme.primary : scheme.outlineVariant, width: current ? 3 : 1),
          ),
          child: InkWell(
            onTap: onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (thumbnail != null) ItemThumbnail(info: thumbnail!, loader: loader, label: label, classes: classes) else const Icon(LucideIcons.fileText),
                Positioned(
                  left: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: scheme.surface.withValues(alpha: 0.85),
                      borderRadius: const BorderRadius.only(topRight: Radius.circular(6)),
                    ),
                    child: Text('${index + 1}', style: theme.textTheme.labelSmall),
                  ),
                ),
                Positioned(
                  left: 4,
                  top: 4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: scheme.surface, shape: BoxShape.circle),
                    child: Padding(
                      padding: const EdgeInsets.all(1.5),
                      child: StageDot(stage: stage.stage, changed: stage.changed, warning: status == LabelStatus.warning, size: 14),
                    ),
                  ),
                ),
                if (conflict)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: CircleAvatar(
                      radius: 10,
                      backgroundColor: scheme.errorContainer,
                      child: Icon(LucideIcons.split, size: 14, color: scheme.onErrorContainer),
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

/// 보이는 동안만 썸네일을 요청하고, 사라지면 대기열에서 뺍니다.
class ItemThumbnail extends StatefulWidget {
  final DataInfo info;
  final ThumbnailLoader loader;

  final LabelModel? label;
  final List<String> classes;

  const ItemThumbnail({super.key, required this.info, required this.loader, this.label, this.classes = const []});

  @override
  State<ItemThumbnail> createState() => _ItemThumbnailState();
}

class _ItemThumbnailState extends State<ItemThumbnail> {
  Uint8List? _bytes;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ItemThumbnail old) {
    super.didUpdateWidget(old);
    if (old.info.id != widget.info.id) {
      old.loader.cancel(old.info.id);
      _bytes = null;
      _failed = false;
      _load();
    }
  }

  void _load() {
    final id = widget.info.id;
    final hit = widget.loader.cached(id);
    if (hit != null) {
      _bytes = hit;
      return;
    }
    if (widget.loader.hasFailed(id)) {
      _failed = true;
      return;
    }
    widget.loader.request(widget.info).then((b) {
      if (!mounted || widget.info.id != id) return;
      setState(() {
        _bytes = b;
        _failed = b == null && widget.loader.hasFailed(id);
      });
    });
  }

  @override
  void dispose() {
    widget.loader.cancel(widget.info.id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bytes = _bytes;
    if (bytes != null) {
      final image = Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true, filterQuality: FilterQuality.medium);
      final label = widget.label;
      final px = label == null ? null : imageSizeOf(bytes);
      if (label == null || px == null) return image;
      // 라벨을 겹칠 때는 그림 픽셀 크기 그대로 겹친 뒤 칸에 맞춰 잘라 좌표가 어긋나지 않게 합니다.
      return FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: px.$1.toDouble(),
          height: px.$2.toDouble(),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.memory(bytes, fit: BoxFit.fill, gaplessPlayback: true, filterQuality: FilterQuality.medium),
              CustomPaint(painter: LabelOverlayPainter(label, widget.classes)),
            ],
          ),
        ),
      );
    }
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Icon(_failed ? LucideIcons.imageOff : LucideIcons.image, size: 20, color: scheme.onSurfaceVariant),
    );
  }
}

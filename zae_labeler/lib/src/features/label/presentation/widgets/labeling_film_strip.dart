// lib/src/features/label/presentation/widgets/labeling_film_strip.dart
//
// 분류 화면의 필름 띠: 항목을 작은 그림으로 한 줄에 늘어놓고, 지금 항목을 가운데에 둡니다.
// 칸마다 붙은 라벨을 클래스 색으로 보여 주어, 앞에서 어떻게 골랐는지 보면서 일관되게 고를 수 있습니다.
// 넓은 화면은 그림 아래에 색 점과 클래스 이름을, 좁은 화면은 그림 아래에 색 막대만 보입니다.
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/core/logic/item_stage.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart' show LabelStatus;
import 'package:zae_labeler/src/shared/ui/widgets/stage_dot.dart';
import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';

/// 칸 아래에 보이는 라벨 하나(클래스 이름과 색).
typedef StripLabel = ({String name, Color color});

class LabelingFilmStrip extends StatefulWidget {
  final int count;
  final int currentIndex;

  /// 칸 안의 작은 그림. 그림이 없는 항목은 null을 돌려주면 파일 이름을 씁니다.
  final Widget? Function(BuildContext context, int index) thumbnailAt;
  final String Function(int index) nameAt;
  final List<StripLabel> Function(int index) labelsAt;
  final LabelStatus Function(int index) statusAt;

  /// 항목의 단계(오른쪽 위 점). 없으면 라벨 상태로만 정합니다.
  final ({ItemStage stage, bool changed}) Function(int index)? stageAt;
  final ValueChanged<int> onTap;

  /// 좁은 화면: 작은 칸, 이름 대신 색 막대.
  final bool compact;

  const LabelingFilmStrip({
    super.key,
    required this.count,
    required this.currentIndex,
    required this.thumbnailAt,
    required this.nameAt,
    required this.labelsAt,
    required this.statusAt,
    required this.onTap,
    this.stageAt,
    this.compact = false,
  });

  static double thumbSize(bool compact) => compact ? 48 : 60;
  static double tileWidth(bool compact) => compact ? 52 : 76;
  // 위아래 여백 12 + 그림 + 사이 + 아래 줄(막대 4 또는 이름 16) + 여유 2
  static double height(bool compact) => compact ? 12 + 48 + 4 + 4 + 2 : 12 + 60 + 5 + 16 + 2;

  @override
  State<LabelingFilmStrip> createState() => _LabelingFilmStripState();
}

class _LabelingFilmStripState extends State<LabelingFilmStrip> {
  final _controller = ScrollController();

  double get _step => LabelingFilmStrip.tileWidth(widget.compact) + _gap;
  static const _gap = 6.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _center(animate: false));
  }

  @override
  void didUpdateWidget(covariant LabelingFilmStrip old) {
    super.didUpdateWidget(old);
    if (old.currentIndex != widget.currentIndex || old.compact != widget.compact) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _center(animate: old.compact == widget.compact));
    }
  }

  /// 지금 항목이 띠 가운데에 오게 움직입니다(양 끝에서는 가능한 만큼만).
  void _center({required bool animate}) {
    if (!mounted || !_controller.hasClients) return;
    final pos = _controller.position;
    final tile = LabelingFilmStrip.tileWidth(widget.compact);
    final target = (widget.currentIndex * _step + _pad - (pos.viewportDimension - tile) / 2).clamp(0.0, pos.maxScrollExtent);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (animate && !reduce) {
      _controller.animateTo(target, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
    } else {
      _controller.jumpTo(target);
    }
  }

  static const _pad = 12.0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const Key('film-strip'),
      height: LabelingFilmStrip.height(widget.compact),
      child: ListView.builder(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: _pad, vertical: 6),
        itemExtent: _step,
        itemCount: widget.count,
        itemBuilder: (context, i) => Padding(
          padding: const EdgeInsets.only(right: _gap),
          child: _FilmTile(
            key: ValueKey('film-$i'),
            index: i,
            current: i == widget.currentIndex,
            compact: widget.compact,
            thumbnail: widget.thumbnailAt(context, i),
            name: widget.nameAt(i),
            labels: widget.labelsAt(i),
            status: widget.statusAt(i),
            stage: widget.stageAt?.call(i) ?? (stage: itemStageOf(labeled: widget.statusAt(i) != LabelStatus.incomplete), changed: false),
            onTap: () => widget.onTap(i),
          ),
        ),
      ),
    );
  }
}

class _FilmTile extends StatelessWidget {
  final int index;
  final bool current;
  final bool compact;
  final Widget? thumbnail;
  final String name;
  final List<StripLabel> labels;
  final LabelStatus status;
  final ({ItemStage stage, bool changed}) stage;
  final VoidCallback onTap;

  const _FilmTile({
    super.key,
    required this.index,
    required this.current,
    required this.compact,
    required this.thumbnail,
    required this.name,
    required this.labels,
    required this.status,
    required this.stage,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final size = LabelingFilmStrip.thumbSize(compact);
    final labeled = status != LabelStatus.incomplete && labels.isNotEmpty;
    final thumb = Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        border: Border.all(color: current ? scheme.primary : scheme.outlineVariant, width: current ? 2.5 : 1),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          thumbnail ??
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Text(
                    name,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(fontSize: 8, color: scheme.onSurfaceVariant),
                  ),
                ),
              ),
          // 번호(왼쪽 위)
          Positioned(
            left: 2,
            top: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(color: scheme.surface.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(4)),
              child: Text(
                '${index + 1}',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 9,
                  fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          // 단계(오른쪽 위): 빈칸, AI 초벌, 라벨 있음, 수정 필요, 승인, 승인 뒤 바뀜 + 경고
          Positioned(
            right: 3,
            top: 3,
            child: DecoratedBox(
              decoration: BoxDecoration(color: scheme.surface, shape: BoxShape.circle),
              child: Padding(
                padding: const EdgeInsets.all(1),
                child: StageDot(stage: stage.stage, changed: stage.changed, warning: status == LabelStatus.warning, size: compact ? 11 : 13),
              ),
            ),
          ),
        ],
      ),
    );
    final Widget under;
    if (compact) {
      // 좁은 화면: 클래스 색 막대(여러 개면 나눠 칠함)
      under = Container(
        key: ValueKey('film-bar-$index'),
        height: 4,
        width: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(2), color: labeled ? null : scheme.outlineVariant.withValues(alpha: 0.6)),
        child: labeled
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final l in labels) Expanded(child: ColoredBox(color: l.color))],
              )
            : null,
      );
    } else {
      under = SizedBox(
        key: ValueKey('film-label-$index'),
        height: 16,
        child: labeled
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final l in labels.take(3)) ...[
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(right: 3),
                      decoration: BoxDecoration(color: l.color, shape: BoxShape.circle),
                    ),
                  ],
                  Flexible(
                    child: Text(
                      labels.length == 1 ? labels.first.name : '${labels.first.name} +${labels.length - 1}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(fontWeight: current ? FontWeight.w700 : FontWeight.w500),
                    ),
                  ),
                ],
              )
            : Center(child: Container(width: 14, height: 2, color: scheme.outlineVariant)),
      );
    }
    return Semantics(
      button: true,
      selected: current,
      label: labeled ? '${index + 1}, ${labels.map((l) => l.name).join(', ')}' : '${index + 1}, $name',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          // 지금 항목과 라벨을 단 항목은 또렷하게, 아직 안 한 항목은 살짝 흐리게
          opacity: current || labeled ? 1 : 0.7,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              thumb,
              SizedBox(height: compact ? 4 : 5),
              under,
            ],
          ),
        ),
      ),
    );
  }
}

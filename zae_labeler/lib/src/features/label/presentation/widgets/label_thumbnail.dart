// lib/src/features/label/presentation/widgets/label_thumbnail.dart
//
// 라벨을 겹쳐 보여 주는 작은 썸네일. 검수 목록·라벨 가져오기 미리보기·항목 목록·데이터 목록에서 씁니다.
// - 이미지 항목만 그림을 보여 주고, 그 밖의 항목은 파일 종류 아이콘을 보여 줍니다.
// - 상자·다각형·키포인트·칠한 영역을 클래스 색으로 겹칩니다(좌표는 모두 이미지 대비 비율).
import 'dart:convert' show base64Decode;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';

import '../../../datasource/datasource.dart';
import '../../application/export/image_codec.dart' show imageSizeOf;
import '../../application/view_models/thumbnail_loader.dart';
import 'segmentation_grid.dart' show segmentationColorFor;

import 'package:zae_labeler/src/shared/ui/theme/app_theme.dart';
import 'package:zae_labeler/src/shared/ui/icons/lucide_icons.dart';

/// 앱 전체가 함께 쓰는 썸네일 보관소(라벨링 화면 밖: 검수·가져오기·데이터 목록).
final appThumbnailsProvider = Provider<ThumbnailLoader>((ref) {
  final storage = ref.watch(storageHelperProvider);
  final loader = ThumbnailLoader(
    size: 160,
    readBytes: (info) async {
      final b64 = (info.base64Content ?? '').trim();
      if (b64.isNotEmpty) return displayableImageBytes(base64Decode(b64.contains(',') ? b64.split(',').last : b64));
      return displayableImageBytes(await storage.readDataBytes(info));
    },
  );
  ref.onDispose(loader.dispose);
  return loader;
});

bool isImageData(DataInfo info) {
  final mime = info.mimeType ?? '';
  if (mime.isNotEmpty && FileTypeX.fromMime(mime) == FileType.image) return true;
  return FileTypeX.fromFilename(info.fileName) == FileType.image;
}

IconData _typeIcon(DataInfo info) => switch (FileTypeX.fromFilename(info.fileName)) {
  FileType.series => LucideIcons.chartLine,
  FileType.object => LucideIcons.braces,
  FileType.text => LucideIcons.text,
  _ => LucideIcons.file,
};

/// 라벨을 겹친 썸네일. [label]이 없으면 그림만 보여 줍니다.
class LabelThumbnail extends ConsumerStatefulWidget {
  final DataInfo info;
  final LabelModel? label;
  final List<String> classes;
  final double size;
  final BorderRadius borderRadius;

  /// 지정하지 않으면 앱 공용 보관소를 씁니다(라벨링 화면은 자체 보관소를 넘김).
  final ThumbnailLoader? loader;

  /// true면 정사각 칸을 꽉 채우고(잘림), false면 그림 전체가 보이게 맞춥니다.
  final bool cover;

  const LabelThumbnail({
    super.key,
    required this.info,
    this.label,
    this.classes = const [],
    this.size = 48,
    this.borderRadius = const BorderRadius.all(Radius.circular(AppTheme.radiusXs)),
    this.loader,
    this.cover = false,
  });

  @override
  ConsumerState<LabelThumbnail> createState() => _LabelThumbnailState();
}

class _LabelThumbnailState extends ConsumerState<LabelThumbnail> {
  Uint8List? _bytes;
  (int, int)? _px;
  bool _failed = false;
  ThumbnailLoader? _loader;

  ThumbnailLoader get _l => widget.loader ?? ref.read(appThumbnailsProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant LabelThumbnail old) {
    super.didUpdateWidget(old);
    if (old.info.id != widget.info.id || old.loader != widget.loader) {
      _loader?.cancel(old.info.id);
      _bytes = null;
      _px = null;
      _failed = false;
      _load();
    }
  }

  void _set(Uint8List? b) {
    _bytes = b;
    _px = b == null ? null : imageSizeOf(b);
  }

  void _load() {
    if (!isImageData(widget.info)) return;
    final loader = _loader = _l;
    final id = widget.info.id;
    final hit = loader.cached(id);
    if (hit != null) return _set(hit);
    if (loader.hasFailed(id)) {
      _failed = true;
      return;
    }
    loader.request(widget.info).then((b) {
      if (!mounted || widget.info.id != id) return;
      setState(() {
        _set(b);
        _failed = b == null && loader.hasFailed(id);
      });
    });
  }

  @override
  void dispose() {
    _loader?.cancel(widget.info.id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bytes = _bytes, px = _px;
    Widget child;
    if (bytes != null && px != null) {
      final (w, h) = px;
      child = FittedBox(
        fit: widget.cover ? BoxFit.cover : BoxFit.contain,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: w.toDouble(),
          height: h.toDouble(),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.memory(bytes, fit: BoxFit.fill, gaplessPlayback: true, filterQuality: FilterQuality.medium),
              if (widget.label case final label?) CustomPaint(painter: LabelOverlayPainter(label, widget.classes)),
            ],
          ),
        ),
      );
    } else {
      final image = isImageData(widget.info);
      child = Center(
        child: Icon(
          image ? (_failed ? LucideIcons.imageOff : LucideIcons.image) : _typeIcon(widget.info),
          size: widget.size * 0.42,
          color: scheme.onSurfaceVariant,
        ),
      );
    }
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: SizedBox.square(
        dimension: widget.size,
        child: ColoredBox(color: scheme.surfaceContainerHighest, child: child),
      ),
    );
  }
}

/// 라벨 겹침 그림. 크기는 그림이 그려진 영역과 같아야 합니다.
class LabelOverlayPainter extends CustomPainter {
  final LabelModel label;
  final List<String> classes;

  /// 주면 클래스 색 대신 이 색 하나로 그립니다(여러 사람의 라벨을 겹쳐 비교할 때 사람마다 다른 색).
  final Color? tint;
  LabelOverlayPainter(this.label, this.classes, {this.tint});

  Color _colorOf(String c) {
    if (tint case final t?) return t;
    final i = classes.indexOf(c);
    return segmentationColorFor(i < 0 ? (c.hashCode & 0x7fffffff) : i);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // 썸네일 크기와 상관없이 선 굵기가 비슷하게 보이도록 긴 변 기준으로 잡습니다.
    final stroke = (size.longestSide / 60).clamp(1.0, 6.0);
    Paint line(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    Paint fill(Color c, [double a = 0.28]) => Paint()..color = c.withValues(alpha: a);

    switch (label) {
      case BoundingBoxLabelModel(:final label?):
        for (final b in label) {
          final r = Rect.fromLTWH(b.x * size.width, b.y * size.height, b.w * size.width, b.h * size.height);
          final c = _colorOf(b.classLabel);
          canvas.drawRect(r, fill(c, 0.18));
          canvas.drawRect(r, line(c));
        }
      case PolygonLabelModel(:final label?):
        for (final p in label) {
          if (p.points.length < 2) continue;
          final path = Path()..addPolygon([for (final q in p.points) Offset(q.x * size.width, q.y * size.height)], true);
          final c = _colorOf(p.classLabel);
          canvas.drawPath(path, fill(c));
          canvas.drawPath(path, line(c));
        }
      case KeypointLabelModel(:final instances):
        final c = tint ?? segmentationColorFor(0);
        for (final inst in instances) {
          for (final k in inst.points) {
            if (!k.visible) continue;
            canvas.drawCircle(Offset(k.x * size.width, k.y * size.height), stroke * 1.6, Paint()..color = c);
          }
        }
      case SegmentationLabelModel(label: final seg?):
        final g = seg.gridSize;
        final cw = size.width / g, ch = size.height / g;
        for (final e in seg.segments.entries) {
          final p = fill(_colorOf(e.key), 0.5);
          for (final (x, y) in e.value.indices) {
            canvas.drawRect(Rect.fromLTWH(x * cw, y * ch, cw + 0.5, ch + 0.5), p);
          }
        }
      default:
        break;
    }
  }

  @override
  bool shouldRepaint(LabelOverlayPainter old) => old.label != label || old.classes != classes || old.tint != tint;
}

/// 검수 미리보기처럼 크게 보여 줄 때: 원본을 읽어(보기용으로 긴 변 [maxDecode]까지) 라벨을 겹칩니다.
/// 읽는 동안에는 작은 썸네일을 늘려 보여 줍니다. 최근 본 몇 개는 기억해 앞뒤로 오갈 때 다시 읽지 않습니다.
class LabelPreview extends ConsumerStatefulWidget {
  final DataInfo info;
  final LabelModel? label;
  final List<String> classes;
  final double size;
  final int maxDecode;

  /// 주면 [label] 대신 이 라벨들을 각자의 색으로 겹칩니다(의견 불일치 비교).
  final List<(LabelModel, Color)> overlays;
  const LabelPreview({super.key, required this.info, this.label, this.classes = const [], required this.size, this.maxDecode = 1600, this.overlays = const []});

  @override
  ConsumerState<LabelPreview> createState() => _LabelPreviewState();
}

class _LabelPreviewState extends ConsumerState<LabelPreview> {
  static final Map<String, (Uint8List, (int, int))> _recent = {};
  (Uint8List, (int, int))? _img;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant LabelPreview old) {
    super.didUpdateWidget(old);
    if (old.info.id != widget.info.id) _load();
  }

  Future<void> _load() async {
    final info = widget.info;
    final hit = _recent.remove(info.id);
    if (hit != null) _recent[info.id] = hit;
    _img = hit;
    if (hit != null || !isImageData(info)) return;
    try {
      final b64 = (info.base64Content ?? '').trim();
      final bytes = b64.isNotEmpty
          ? displayableImageBytes(base64Decode(b64.contains(',') ? b64.split(',').last : b64))
          : displayableImageBytes(await ref.read(storageHelperProvider).readDataBytes(info));
      final px = imageSizeOf(bytes);
      if (px == null || !mounted || widget.info.id != info.id) return;
      _recent[info.id] = (bytes, px);
      while (_recent.length > 4) {
        _recent.remove(_recent.keys.first);
      }
      setState(() => _img = (bytes, px));
    } catch (_) {
      // 못 읽으면 썸네일을 그대로 둡니다
    }
  }

  @override
  Widget build(BuildContext context) {
    final img = _img;
    if (img == null) {
      return LabelThumbnail(
        info: widget.info,
        label: widget.overlays.isEmpty ? widget.label : null,
        classes: widget.classes,
        size: widget.size,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      );
    }
    final (bytes, (w, h)) = img;
    return ClipRRect(
      key: const Key('label-preview-full'),
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: SizedBox.square(
        dimension: widget.size,
        child: ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: FittedBox(
            child: SizedBox(
              width: w.toDouble(),
              height: h.toDouble(),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image(
                    image: ResizeImage(
                      MemoryImage(bytes),
                      width: widget.maxDecode,
                      height: widget.maxDecode,
                      policy: ResizeImagePolicy.fit,
                      allowUpscaling: false,
                    ),
                    fit: BoxFit.fill,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                  ),
                  if (widget.overlays.isEmpty)
                    if (widget.label case final label?) CustomPaint(painter: LabelOverlayPainter(label, widget.classes)),
                  for (final (label, color) in widget.overlays) CustomPaint(painter: LabelOverlayPainter(label, widget.classes, tint: color)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

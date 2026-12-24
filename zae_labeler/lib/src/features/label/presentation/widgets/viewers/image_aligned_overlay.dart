// lib/src/features/label/presentation/widgets/viewers/image_aligned_overlay.dart
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';

/// 렌더 소스(Uint8List / URL) 또는 데이터의 base64로 이미지 공급자를 만듭니다. 이미지가 아니면 null.
ImageProvider? imageProviderFor(Object? source, UnifiedData data) {
  if (data.fileType != FileType.image) return null;
  if (source is Uint8List) return MemoryImage(source);
  if (source is String && source.isNotEmpty) return NetworkImage(source);
  final b64 = data.imageBase64;
  if (b64 == null || b64.isEmpty) return null;
  try {
    final raw = b64.startsWith('data:') && b64.contains(',') ? b64.substring(b64.indexOf(',') + 1) : b64;
    return MemoryImage(base64Decode(raw));
  } catch (_) {
    return null;
  }
}

/// 이미지를 비율 그대로 가능한 한 크게 그리고, [overlay]를 **이미지가 그려진 영역과 정확히 같은 크기**로 겹칩니다.
/// (세그멘테이션 격자가 이미지 좌표와 맞도록. 이미지 크기를 알기 전에는 로딩 표시)
class ImageAlignedOverlay extends StatefulWidget {
  final ImageProvider image;
  final Widget overlay;

  const ImageAlignedOverlay({super.key, required this.image, required this.overlay});

  @override
  State<ImageAlignedOverlay> createState() => _ImageAlignedOverlayState();
}

class _ImageAlignedOverlayState extends State<ImageAlignedOverlay> {
  ImageStream? _stream;
  late final ImageStreamListener _listener = ImageStreamListener(_onImage, onError: _onError);
  Size? _size;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant ImageAlignedOverlay old) {
    super.didUpdateWidget(old);
    if (old.image != widget.image) {
      _size = null;
      _failed = false;
      _resolve();
    }
  }

  void _resolve() {
    final next = widget.image.resolve(createLocalImageConfiguration(context));
    if (next.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = next..addListener(_listener);
  }

  void _onImage(ImageInfo info, bool _) {
    final size = Size(info.image.width.toDouble(), info.image.height.toDouble());
    info.dispose();
    if (mounted && size != _size) setState(() => _size = size);
  }

  void _onError(Object _, StackTrace? __) {
    if (mounted) setState(() => _failed = true);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = _size;
    if (_failed) return const Center(child: Icon(Icons.broken_image_outlined, size: 48));
    if (size == null || size.isEmpty) return const Center(child: CircularProgressIndicator());
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Center(
        child: AspectRatio(
          aspectRatio: size.width / size.height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image(image: widget.image, fit: BoxFit.fill, gaplessPlayback: true),
              widget.overlay,
            ],
          ),
        ),
      ),
    );
  }
}

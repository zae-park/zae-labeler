// lib/src/features/label/presentation/widgets/viewers/viewer_builder.dart
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';

import 'image_viewer.dart';
import 'object_viewer.dart';
import 'text_viewer.dart';
import 'time_series_viewer.dart';

/// 분류 뷰어가 그림을 그릴 때 쓰는 이미지 공급자. 미리 풀어 두기([precacheImage])도 같은 것을 써야 캐시가 맞습니다.
/// 아주 큰 사진(긴 변 4096px 넘음)은 그 크기로 줄여 풀어 메모리를 아낍니다(작은 그림은 그대로).
ImageProvider? viewerImageProvider(Object? source) {
  final ImageProvider? base = switch (source) {
    final String s when s.isNotEmpty => NetworkImage(s),
    final Uint8List b => MemoryImage(b),
    _ => null,
  };
  if (base == null) return null;
  return ResizeImage(base, width: kViewerMaxDecode, height: kViewerMaxDecode, policy: ResizeImagePolicy.fit, allowUpscaling: false);
}

/// 뷰어가 그림을 푸는 최대 변 길이(px).
const int kViewerMaxDecode = 4096;

class ViewerBuilder extends StatelessWidget {
  /// 렌더 소스 (옵션)
  /// - String: Blob/HTTP URL
  /// - Uint8List: in-memory bytes
  final Object? source;

  /// 데이터 메타 (파일 타입/파일명 등)
  final UnifiedData data;

  /// 기존 호환: source 없이 data만 전달
  const ViewerBuilder({super.key, required this.data}) : source = null;

  /// 새 경로: VM/DataManager가 준비한 렌더 소스를 직접 전달
  const ViewerBuilder.fromSource({super.key, required this.source, required this.data});

  @override
  Widget build(BuildContext context) {
    switch (data.fileType) {
      case FileType.series:
        return TimeSeriesChart(data: data.seriesData ?? const []);

      case FileType.object:
        {
          final map = data.objectData;
          if (map == null) {
            return _JsonPlaceholder(message: context.l10n.viewer_noJson);
          }
          if (map.isEmpty) {
            return _JsonPlaceholder(message: context.l10n.viewer_emptyJson);
          }
          return ObjectViewer.fromMap(map);
        }

      case FileType.image:
        // 1) source가 있으면 최우선 사용
        if (source != null) {
          final s = source;
          final provider = viewerImageProvider(s);
          if (provider != null) {
            // gaplessPlayback: 같은 자리에서 그림이 바뀔 때 잠깐 비는 일이 없게
            return Image(image: provider, fit: BoxFit.contain, gaplessPlayback: true, filterQuality: FilterQuality.medium);
          } else {
            // 예상 외 타입 → 안전한 플레이스홀더
            return const Center(child: CircularProgressIndicator());
          }
        }
        // 2) fallback: 기존 동작 유지
        return ImageViewer.fromUnifiedData(data);

      case FileType.text:
        return TextDataViewer(text: data.textData ?? (source is String ? source as String : ''));

      default:
        return Center(child: Text(context.l10n.viewer_unsupported));
    }
  }
}

class _JsonPlaceholder extends StatelessWidget {
  final String message;
  const _JsonPlaceholder({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          message,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

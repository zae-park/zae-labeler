import 'package:material_ui/material_ui.dart';
import 'package:zae_labeler/src/shared/ui/i18n.dart';

import 'dart:typed_data';
import 'dart:convert';

import 'package:zae_labeler/src/core/models/data/unified_data.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';

class ImageViewer extends StatelessWidget {
  final Uint8List? imageBytes; // 메모리 이미지
  final String? base64String; // base64 (data URL 형태 포함)

  const ImageViewer._({this.imageBytes, this.base64String});

  /// ✅ Base64 문자열로부터 생성
  factory ImageViewer.fromBase64(String base64) => ImageViewer._(base64String: base64);

  /// ✅ 메모리 바이트로부터 생성
  factory ImageViewer.fromBytes(Uint8List bytes) => ImageViewer._(imageBytes: bytes);

  /// ✅ UnifiedData로부터 생성 (새 구조: imageBase64만 신뢰)
  factory ImageViewer.fromUnifiedData(UnifiedData u) {
    if (u.fileType != FileType.image) {
      return const ImageViewer._();
    }
    final b64 = u.imageBase64;
    if (b64 != null && b64.isNotEmpty) {
      return ImageViewer.fromBase64(b64);
    }
    // 이미지인데 base64가 비어있다면, 로더/서비스에서 채워지게 설계되어야 함.
    // (UI에서 파일을 직접 읽지 않음)
    return const ImageViewer._();
  }

  @override
  Widget build(BuildContext context) {
    final bytes = imageBytes ?? _safeDecode(base64String);
    if (bytes == null) {
      return Center(child: Text(context.l10n.viewer_noImage));
    }
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true),
    );
  }

  // ----- 내부 유틸 -----

  /// data URL('data:image/png;base64,...')도 허용하는 안전 디코더
  static Uint8List? _safeDecode(String? b64) {
    if (b64 == null || b64.isEmpty) return null;
    // 다시 그릴 때마다 풀지 않도록 마지막 결과를 기억합니다(같은 바이트여야 그림 캐시도 맞습니다).
    // (교차 분류는 한 화면에 두 장이라 몇 장을 기억합니다)
    final hit = _recent.remove(b64);
    final bytes = hit ?? _decode(b64);
    if (bytes != null) {
      _recent[b64] = bytes;
      if (_recent.length > 4) _recent.remove(_recent.keys.first);
    }
    return bytes;
  }

  static final Map<String, Uint8List> _recent = {};

  static Uint8List? _decode(String b64) {
    final s = _stripDataUrlPrefix(b64);
    try {
      return base64Decode(s);
    } catch (_) {
      return null;
    }
  }

  /// 'data:*;base64,' 접두어 제거
  static String _stripDataUrlPrefix(String s) {
    final i = s.indexOf(',');
    if (s.startsWith('data:') && i != -1) {
      return s.substring(i + 1);
    }
    return s;
  }
}

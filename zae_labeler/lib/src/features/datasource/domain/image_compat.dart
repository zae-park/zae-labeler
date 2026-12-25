// lib/src/features/datasource/domain/image_compat.dart
//
// 화면이 직접 그리지 못하는 이미지 형식 맞추기.
// - TIFF(의료·위성·스캔 이미지): 브라우저·Flutter가 열지 못하므로 PNG로 바꿔 보여 줍니다(원본 파일은 그대로 보관).
// - AVIF는 브라우저가 직접 그립니다.
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:image/image.dart' as img;

/// TIFF 파일인지(리틀·빅 엔디언 서명)
bool isTiff(Uint8List b) =>
    b.length >= 4 && ((b[0] == 0x49 && b[1] == 0x49 && b[2] == 0x2A && b[3] == 0x00) || (b[0] == 0x4D && b[1] == 0x4D && b[2] == 0x00 && b[3] == 0x2A));

/// TIFF면 PNG로 바꾸고, 아니면 그대로 돌려줍니다. 바꾸지 못하면 원본.
Uint8List displayableImageBytes(Uint8List bytes) {
  if (!isTiff(bytes)) return bytes;
  try {
    final decoded = img.decodeTiff(bytes);
    if (decoded == null) return bytes;
    return img.encodePng(decoded, level: 1);
  } catch (e) {
    debugPrint('⚠️ [image] TIFF decode failed: $e');
    return bytes;
  }
}

/// TIFF 이미지 크기(아니거나 읽지 못하면 null)
(int, int)? tiffSizeOf(Uint8List bytes) {
  if (!isTiff(bytes)) return null;
  try {
    final info = img.TiffDecoder().startDecode(bytes);
    return info == null ? null : (info.width, info.height);
  } catch (_) {
    return null;
  }
}

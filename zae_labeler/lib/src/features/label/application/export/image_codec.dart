// lib/src/features/label/application/export/image_codec.dart
//
// 내보내기에 필요한 최소한의 이미지 처리(순수 Dart → 브라우저·데스크톱 공통).
// - 8비트 그레이스케일 PNG 인코딩(세그멘테이션 인덱스 마스크용)
// - PNG/JPEG/GIF/WebP/BMP 헤더에서 가로·세로 크기 읽기(마스크를 원본 크기에 맞추기 위함)
import 'dart:typed_data';

import 'package:archive/archive.dart' show ZLibEncoder, getCrc32;

import '../../../datasource/datasource.dart' show tiffSizeOf;

/// 8비트 그레이스케일 PNG. [pixels]는 행 우선(row-major) `width * height` 바이트.
Uint8List encodeGrayPng(int width, int height, Uint8List pixels) {
  assert(pixels.length == width * height);
  // 각 행 앞에 필터 타입 0(None)
  final raw = Uint8List((width + 1) * height);
  for (var y = 0; y < height; y++) {
    raw[y * (width + 1)] = 0;
    raw.setRange(y * (width + 1) + 1, (y + 1) * (width + 1), pixels, y * width);
  }
  final out = BytesBuilder(copy: false)..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);

  void chunk(String type, List<int> data) {
    final typeBytes = type.codeUnits;
    out
      ..add(_u32(data.length))
      ..add(typeBytes)
      ..add(data)
      ..add(_u32(getCrc32([...typeBytes, ...data])));
  }

  chunk('IHDR', [..._u32(width), ..._u32(height), 8, 0, 0, 0, 0]); // 8bit, grayscale, deflate, no filter, no interlace
  chunk('IDAT', const ZLibEncoder().encodeBytes(raw));
  chunk('IEND', const []);
  return out.takeBytes();
}

List<int> _u32(int v) => [(v >> 24) & 0xff, (v >> 16) & 0xff, (v >> 8) & 0xff, v & 0xff];

/// 이미지 바이트의 (가로, 세로). 알 수 없는 형식이면 null.
(int, int)? imageSizeOf(Uint8List b) {
  int be16(int i) => (b[i] << 8) | b[i + 1];
  int le16(int i) => b[i] | (b[i + 1] << 8);
  int be32(int i) => (b[i] << 24) | (b[i + 1] << 16) | (b[i + 2] << 8) | b[i + 3];
  int le32(int i) => b[i] | (b[i + 1] << 8) | (b[i + 2] << 16) | (b[i + 3] << 24);
  bool at(int i, List<int> sig) {
    if (b.length < i + sig.length) return false;
    for (var k = 0; k < sig.length; k++) {
      if (b[i + k] != sig[k]) return false;
    }
    return true;
  }

  try {
    // TIFF
    if (tiffSizeOf(b) case final s?) return s;
    // PNG: IHDR
    if (at(0, const [0x89, 0x50, 0x4E, 0x47]) && b.length >= 24) return (be32(16), be32(20));
    // GIF
    if (at(0, 'GIF8'.codeUnits) && b.length >= 10) return (le16(6), le16(8));
    // BMP
    if (at(0, 'BM'.codeUnits) && b.length >= 26) return (le32(18), le32(22).abs());
    // WebP
    if (at(0, 'RIFF'.codeUnits) && at(8, 'WEBP'.codeUnits) && b.length >= 30) {
      if (at(12, 'VP8X'.codeUnits)) return (1 + (b[24] | (b[25] << 8) | (b[26] << 16)), 1 + (b[27] | (b[28] << 8) | (b[29] << 16)));
      if (at(12, 'VP8 '.codeUnits)) return (le16(26) & 0x3fff, le16(28) & 0x3fff);
      if (at(12, 'VP8L'.codeUnits)) {
        final bits = le32(21);
        return ((bits & 0x3fff) + 1, ((bits >> 14) & 0x3fff) + 1);
      }
    }
    // JPEG: SOFn 마커
    if (at(0, const [0xFF, 0xD8])) {
      var i = 2;
      while (i + 9 < b.length) {
        if (b[i] != 0xFF) return null;
        final marker = b[i + 1];
        if (marker == 0xD8 || marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) {
          i += 2;
          continue;
        }
        final len = be16(i + 2);
        final isSof = marker >= 0xC0 && marker <= 0xCF && marker != 0xC4 && marker != 0xC8 && marker != 0xCC;
        if (isSof) return (be16(i + 7), be16(i + 5));
        i += 2 + len;
      }
    }
  } catch (_) {
    return null;
  }
  return null;
}

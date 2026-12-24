// lib/src/features/label/application/export/formats/segmentation_formats.dart
//
// 내보내기 형식: 세그멘테이션 마스크 PNG와 COCO(RLE).
part of '../label_exporter.dart';

extension _SegmentationFormats on LabelExporter {
  /// 격자 라벨을 (w×h) 인덱스 마스크로 늘립니다(최근접). 격자가 이미지 전체를 덮는다고 보고 비율대로 맞춥니다.
  /// 해상도는 라벨마다 다를 수 있습니다([SegmentationData.gridSize]).
  Uint8List _mask(SegmentationData seg, int w, int h) {
    final n = seg.gridSize;
    final grid = Uint8List(n * n);
    for (final s in seg.segments.values) {
      final idx = _segClasses.indexOf(s.classLabel) + 1;
      for (final (x, y) in s.indices) {
        if (x >= 0 && y >= 0 && x < n && y < n) grid[y * n + x] = idx.clamp(0, 255);
      }
    }
    if (w == n && h == n) return grid;
    final out = Uint8List(w * h);
    for (var py = 0; py < h; py++) {
      final gy = (py * n ~/ h).clamp(0, n - 1);
      for (var px = 0; px < w; px++) {
        out[py * w + px] = grid[gy * n + (px * n ~/ w).clamp(0, n - 1)];
      }
    }
    return out;
  }

  Future<Map<String, Uint8List>> _maskPng(bool labeledOnly) async {
    final out = <String, Uint8List>{};
    for (final (d, m) in _items(labeledOnly)) {
      final seg = m?.label is SegmentationData ? m!.label as SegmentationData : SegmentationData.empty;
      final (w, h) = await _sizeOf(d, m);
      out['masks/${_stem(nameOf(d.id))}.png'] = encodeGrayPng(w, h, _mask(seg, w, h));
    }
    out['masks/classes.csv'] = _csvBytes([
      ['value', 'class'],
      ['0', '_background_'],
      for (var i = 0; i < _segClasses.length; i++) ['${i + 1}', _segClasses[i]],
    ]);
    return out;
  }

  Future<Map<String, Uint8List>> _coco(bool labeledOnly) async {
    if (project.mode == LabelingMode.boundingBox) return _cocoBoxes(labeledOnly);
    if (project.mode == LabelingMode.polygon) return _cocoPolygons(labeledOnly);
    if (project.mode == LabelingMode.keypoint) return _cocoKeypoints(labeledOnly);
    final images = <Map<String, dynamic>>[];
    final annotations = <Map<String, dynamic>>[];
    var imageId = 0;
    var annId = 0;
    for (final (d, m) in _items(labeledOnly)) {
      final (w, h) = await _sizeOf(d, m);
      images.add({'id': ++imageId, 'file_name': nameOf(d.id), 'width': w, 'height': h});
      final seg = m?.label;
      if (seg is! SegmentationData) continue;
      final mask = _mask(seg, w, h);
      for (var c = 0; c < _segClasses.length; c++) {
        final v = c + 1;
        var area = 0, minX = w, minY = h, maxX = -1, maxY = -1;
        for (var y = 0; y < h; y++) {
          for (var x = 0; x < w; x++) {
            if (mask[y * w + x] != v) continue;
            area++;
            if (x < minX) minX = x;
            if (y < minY) minY = y;
            if (x > maxX) maxX = x;
            if (y > maxY) maxY = y;
          }
        }
        if (area == 0) continue;
        annotations.add({
          'id': ++annId,
          'image_id': imageId,
          'category_id': v,
          'segmentation': {
            'size': [h, w],
            'counts': _rle(mask, w, h, v),
          },
          'area': area,
          'bbox': [minX, minY, maxX - minX + 1, maxY - minY + 1],
          'iscrowd': 1,
        });
      }
    }
    final doc = {
      'info': {'description': project.name, 'date_created': _now.toIso8601String(), 'version': '1.0', 'contributor': 'ZAE Labeler'},
      'images': images,
      'annotations': annotations,
      'categories': [
        for (var i = 0; i < _segClasses.length; i++) {'id': i + 1, 'name': _segClasses[i], 'supercategory': ''},
      ],
    };
    return {'annotations_coco.json': _text(jsonEncode(doc))};
  }
}

String _stem(String name) {
  final dot = name.lastIndexOf('.');
  return dot > 0 ? name.substring(0, dot) : name;
}

/// COCO 비압축 RLE(column-major).
List<int> _rle(Uint8List mask, int w, int h, int value) {
  final counts = <int>[];
  var current = 0; // 0부터 시작(배경)
  var run = 0;
  for (var x = 0; x < w; x++) {
    for (var y = 0; y < h; y++) {
      final on = mask[y * w + x] == value ? 1 : 0;
      if (on == current) {
        run++;
      } else {
        counts.add(run);
        current = on;
        run = 1;
      }
    }
  }
  counts.add(run);
  return counts;
}

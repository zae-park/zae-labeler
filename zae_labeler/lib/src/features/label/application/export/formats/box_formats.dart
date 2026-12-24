// lib/src/features/label/application/export/formats/box_formats.dart
//
// 내보내기 형식: 바운딩 박스: CSV, YOLO, COCO.
part of '../label_exporter.dart';

extension _BoxFormats on LabelExporter {
  /// 상자마다 한 줄. 이미지 크기를 알면 픽셀 좌표, 모르면 비율(0~1) 좌표와 빈 크기 칸.
  Future<Map<String, Uint8List>> _boxCsv(bool labeledOnly) async {
    final rows = <List<String>>[
      ['file_name', 'class', 'x_min', 'y_min', 'x_max', 'y_max', 'image_width', 'image_height', if (_tagged) 'tags'],
    ];
    for (final (d, m) in _items(labeledOnly)) {
      final size = await _imageSize(d);
      final boxes = _boxesOf(m);
      if (boxes.isEmpty) rows.add([nameOf(d.id), '', '', '', '', '', '${size?.$1 ?? ''}', '${size?.$2 ?? ''}', if (_tagged) '']);
      for (final b in boxes) {
        final (w, h) = size == null ? (1.0, 1.0) : (size.$1.toDouble(), size.$2.toDouble());
        rows.add([
          nameOf(d.id),
          b.classLabel,
          _num(b.x * w),
          _num(b.y * h),
          _num(b.right * w),
          _num(b.bottom * h),
          '${size?.$1 ?? ''}',
          '${size?.$2 ?? ''}',
          if (_tagged) b.tags.join(';'),
        ]);
      }
    }
    return {'labels.csv': _csvBytes(rows)};
  }

  /// YOLO: `labels/<이미지 이름>.txt`에 `클래스번호 cx cy w h`(비율, 소수 6자리) + `classes.txt`.
  /// 폴리곤은 YOLO-seg(`클래스번호 x1 y1 x2 y2 ...`), 키포인트는 YOLO-pose(`0 cx cy w h x1 y1 v1 ...`).
  Map<String, Uint8List> _yolo(bool labeledOnly) {
    if (project.mode == LabelingMode.polygon) return _yoloSeg(labeledOnly);
    if (project.mode == LabelingMode.keypoint) return _yoloPose(labeledOnly);
    final out = <String, Uint8List>{};
    for (final (d, m) in _items(labeledOnly)) {
      final lines = [
        for (final b in _boxesOf(m))
          '${_boxClasses.indexOf(b.classLabel)} ${(b.x + b.w / 2).toStringAsFixed(6)} ${(b.y + b.h / 2).toStringAsFixed(6)} ${b.w.toStringAsFixed(6)} ${b.h.toStringAsFixed(6)}',
      ];
      out['labels/${_stem(nameOf(d.id))}.txt'] = _text(lines.isEmpty ? '' : '${lines.join('\n')}\n');
    }
    out['classes.txt'] = _text('${_boxClasses.join('\n')}\n');
    return out;
  }

  /// COCO: 상자마다 bbox [x, y, w, h](픽셀), area. 이미지 크기를 모르면 width/height 0, 좌표는 비율.
  Future<Map<String, Uint8List>> _cocoBoxes(bool labeledOnly) async {
    final images = <Map<String, dynamic>>[];
    final annotations = <Map<String, dynamic>>[];
    var imageId = 0;
    var annId = 0;
    for (final (d, m) in _items(labeledOnly)) {
      final size = await _imageSize(d);
      final (w, h) = size == null ? (1.0, 1.0) : (size.$1.toDouble(), size.$2.toDouble());
      images.add({'id': ++imageId, 'file_name': nameOf(d.id), 'width': size?.$1 ?? 0, 'height': size?.$2 ?? 0});
      for (final b in _boxesOf(m)) {
        final bw = b.w * w, bh = b.h * h;
        annotations.add({
          'id': ++annId,
          'image_id': imageId,
          'category_id': _boxClasses.indexOf(b.classLabel) + 1,
          'bbox': [_round(b.x * w), _round(b.y * h), _round(bw), _round(bh)],
          'area': _round(bw * bh),
          'iscrowd': 0,
          if (b.tags.isNotEmpty) 'attributes': {'tags': b.tags},
        });
      }
    }
    final doc = {
      'info': {'description': project.name, 'date_created': _now.toIso8601String(), 'version': '1.0', 'contributor': 'ZAE Labeler'},
      'images': images,
      'annotations': annotations,
      'categories': [
        for (var i = 0; i < _boxClasses.length; i++) {'id': i + 1, 'name': _boxClasses[i], 'supercategory': ''},
      ],
    };
    return {'annotations_coco.json': _text(jsonEncode(doc))};
  }
}

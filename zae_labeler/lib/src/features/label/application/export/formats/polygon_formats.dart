// lib/src/features/label/application/export/formats/polygon_formats.dart
//
// 내보내기 형식: 폴리곤: CSV, YOLO-seg, COCO.
part of '../label_exporter.dart';

extension _PolygonFormats on LabelExporter {
  /// 다각형마다 한 줄. points = `x1 y1;x2 y2;...` (이미지 크기를 알면 픽셀, 모르면 비율)
  Future<Map<String, Uint8List>> _polygonCsv(bool labeledOnly) async {
    final rows = <List<String>>[
      ['file_name', 'class', 'points', 'image_width', 'image_height', if (_tagged) 'tags'],
    ];
    for (final (d, m) in _items(labeledOnly)) {
      final size = await _imageSize(d);
      final (w, h) = size == null ? (1.0, 1.0) : (size.$1.toDouble(), size.$2.toDouble());
      final sw = '${size?.$1 ?? ''}', sh = '${size?.$2 ?? ''}';
      final polygons = _polygonsOf(m);
      if (polygons.isEmpty) rows.add([nameOf(d.id), '', '', sw, sh, if (_tagged) '']);
      for (final g in polygons) {
        final pts = size == null ? [for (final p in g.points) '${_f6(p.x)} ${_f6(p.y)}'] : [for (final p in g.points) '${_num(p.x * w)} ${_num(p.y * h)}'];
        rows.add([nameOf(d.id), g.classLabel, pts.join(';'), sw, sh, if (_tagged) g.tags.join(';')]);
      }
    }
    return {'labels.csv': _csvBytes(rows)};
  }

  Map<String, Uint8List> _yoloSeg(bool labeledOnly) {
    final out = <String, Uint8List>{};
    for (final (d, m) in _items(labeledOnly)) {
      final lines = [
        for (final g in _polygonsOf(m)) '${_boxClasses.indexOf(g.classLabel)} ${[for (final p in g.points) '${_f6(p.x)} ${_f6(p.y)}'].join(' ')}',
      ];
      out['labels/${_stem(nameOf(d.id))}.txt'] = _text(lines.isEmpty ? '' : '${lines.join('\n')}\n');
    }
    out['classes.txt'] = _text('${_boxClasses.join('\n')}\n');
    return out;
  }

  /// COCO: 다각형마다 segmentation [[x1, y1, x2, y2, ...]](픽셀), bbox, area(다각형 넓이).
  Future<Map<String, Uint8List>> _cocoPolygons(bool labeledOnly) async {
    final images = <Map<String, dynamic>>[];
    final annotations = <Map<String, dynamic>>[];
    var imageId = 0;
    var annId = 0;
    for (final (d, m) in _items(labeledOnly)) {
      final size = await _imageSize(d);
      final (w, h) = size == null ? (1.0, 1.0) : (size.$1.toDouble(), size.$2.toDouble());
      images.add({'id': ++imageId, 'file_name': nameOf(d.id), 'width': size?.$1 ?? 0, 'height': size?.$2 ?? 0});
      for (final g in _polygonsOf(m)) {
        final (l, t, r, b) = g.bounds;
        annotations.add({
          'id': ++annId,
          'image_id': imageId,
          'category_id': _boxClasses.indexOf(g.classLabel) + 1,
          'segmentation': [
            [
              for (final p in g.points) ...[_round(p.x * w), _round(p.y * h)],
            ],
          ],
          'bbox': [_round(l * w), _round(t * h), _round((r - l) * w), _round((b - t) * h)],
          'area': _round(PolygonShape.areaOf(g.points, w, h)),
          'iscrowd': 0,
          if (g.tags.isNotEmpty) 'attributes': {'tags': g.tags},
        });
      }
    }
    return {
      'annotations_coco.json': _text(
        jsonEncode(
          _cocoDoc(images, annotations, [
            for (var i = 0; i < _boxClasses.length; i++) {'id': i + 1, 'name': _boxClasses[i], 'supercategory': ''},
          ]),
        ),
      ),
    };
  }
}

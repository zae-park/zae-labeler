// lib/src/features/label/application/export/formats/keypoint_formats.dart
//
// 내보내기 형식: 키포인트: CSV, YOLO-pose, COCO.
part of '../label_exporter.dart';

extension _KeypointFormats on LabelExporter {
  /// 객체마다 한 줄: file_name, instance, <이름>_x, <이름>_y, <이름>_v, ..., image_width, image_height
  Future<Map<String, Uint8List>> _keypointCsv(bool labeledOnly) async {
    final names = project.classes;
    final rows = <List<String>>[
      [
        'file_name',
        'instance',
        for (final n in names) ...['${n}_x', '${n}_y', '${n}_v'],
        'image_width',
        'image_height',
      ],
    ];
    for (final (d, m) in _items(labeledOnly)) {
      final size = await _imageSize(d);
      final (w, h) = size == null ? (1.0, 1.0) : (size.$1.toDouble(), size.$2.toDouble());
      final sw = '${size?.$1 ?? ''}', sh = '${size?.$2 ?? ''}';
      final instances = _instancesOf(m);
      if (instances.isEmpty) {
        rows.add([
          nameOf(d.id),
          '',
          for (final _ in names) ...['', '', '0'],
          sw,
          sh,
        ]);
      }
      for (var i = 0; i < instances.length; i++) {
        rows.add([
          nameOf(d.id),
          '${i + 1}',
          for (final n in names)
            if (instances[i][n] case final k?) ...[
              size == null ? _f6(k.x) : _num(k.x * w),
              size == null ? _f6(k.y) : _num(k.y * h),
              '${_v(k)}',
            ] else ...[
              '',
              '',
              '0',
            ],
          sw,
          sh,
        ]);
      }
    }
    return {'labels.csv': _csvBytes(rows)};
  }

  /// YOLO-pose: `0 cx cy w h x1 y1 v1 ...`(비율, 키포인트는 프로젝트 클래스 순서), classes.txt = object,
  /// keypoints.txt = 키포인트 이름(데이터셋 yaml의 kpt_shape: [N, 3]).
  Map<String, Uint8List> _yoloPose(bool labeledOnly) {
    final names = project.classes;
    final out = <String, Uint8List>{};
    for (final (d, m) in _items(labeledOnly)) {
      final lines = <String>[];
      for (final inst in _instancesOf(m)) {
        final (l, t, r, b) = inst.bounds!;
        final kps = [
          for (final n in names)
            if (inst[n] case final k?) '${_f6(k.x)} ${_f6(k.y)} ${_v(k)}' else '0 0 0',
        ];
        lines.add('0 ${_f6((l + r) / 2)} ${_f6((t + b) / 2)} ${_f6(r - l)} ${_f6(b - t)} ${kps.join(' ')}');
      }
      out['labels/${_stem(nameOf(d.id))}.txt'] = _text(lines.isEmpty ? '' : '${lines.join('\n')}\n');
    }
    out['classes.txt'] = _text('object\n');
    out['keypoints.txt'] = _text('${names.join('\n')}\n');
    return out;
  }

  /// COCO keypoints: 카테고리 하나("object", keypoints = 이름 목록), 객체마다 keypoints [x, y, v, ...], bbox(점을 감싸는 상자).
  Future<Map<String, Uint8List>> _cocoKeypoints(bool labeledOnly) async {
    final names = project.classes;
    final images = <Map<String, dynamic>>[];
    final annotations = <Map<String, dynamic>>[];
    var imageId = 0;
    var annId = 0;
    for (final (d, m) in _items(labeledOnly)) {
      final size = await _imageSize(d);
      final (w, h) = size == null ? (1.0, 1.0) : (size.$1.toDouble(), size.$2.toDouble());
      images.add({'id': ++imageId, 'file_name': nameOf(d.id), 'width': size?.$1 ?? 0, 'height': size?.$2 ?? 0});
      for (final inst in _instancesOf(m)) {
        final (l, t, r, b) = inst.bounds!;
        annotations.add({
          'id': ++annId,
          'image_id': imageId,
          'category_id': 1,
          'keypoints': [
            for (final n in names)
              if (inst[n] case final k?) ...[_round(k.x * w), _round(k.y * h), _v(k)] else ...[0, 0, 0],
          ],
          'num_keypoints': inst.points.where((k) => names.contains(k.name)).length,
          'bbox': [_round(l * w), _round(t * h), _round((r - l) * w), _round((b - t) * h)],
          'area': _round((r - l) * w * (b - t) * h),
          'iscrowd': 0,
        });
      }
    }
    return {
      'annotations_coco.json': _text(
        jsonEncode(
          _cocoDoc(images, annotations, [
            {'id': 1, 'name': 'object', 'supercategory': '', 'keypoints': names, 'skeleton': <List<int>>[]},
          ]),
        ),
      ),
    };
  }
}

/// COCO 가시성: 0 = 없음, 1 = 가려짐, 2 = 보임
int _v(Keypoint? k) => k == null ? 0 : (k.visible ? 2 : 1);

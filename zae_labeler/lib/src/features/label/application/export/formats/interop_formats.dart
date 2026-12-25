// lib/src/features/label/application/export/formats/interop_formats.dart
//
// 다른 도구·학습 라이브러리와 주고받는 형식: Pascal VOC XML, CoNLL(BIO), Label Studio JSON, Hugging Face.
part of '../label_exporter.dart';

extension _InteropFormats on LabelExporter {
  // ── Pascal VOC (바운딩 박스): 이미지마다 Annotations/<이름>.xml, 픽셀 좌표 ──

  Future<Map<String, Uint8List>> _vocXml(bool labeledOnly) async {
    final out = <String, Uint8List>{};
    for (final (d, m) in _items(labeledOnly)) {
      final size = await _imageSize(d);
      final (w, h) = size ?? (0, 0);
      final sw = size == null ? 1.0 : w.toDouble(), sh = size == null ? 1.0 : h.toDouble();
      final objects = StringBuffer();
      for (final b in _boxesOf(m)) {
        objects.write('  <object>\n');
        objects.write('    <name>${_xml(b.classLabel)}</name>\n    <pose>Unspecified</pose>\n    <truncated>0</truncated>\n    <difficult>0</difficult>\n');
        objects.write('    <bndbox>\n');
        objects.write('      <xmin>${_num(b.x * sw)}</xmin>\n      <ymin>${_num(b.y * sh)}</ymin>\n');
        objects.write('      <xmax>${_num((b.x + b.w) * sw)}</xmax>\n      <ymax>${_num((b.y + b.h) * sh)}</ymax>\n');
        objects.write('    </bndbox>\n  </object>\n');
      }
      final name = nameOf(d.id);
      out['Annotations/${_stem(name)}.xml'] = _text(
        '<annotation>\n'
        '  <folder>images</folder>\n'
        '  <filename>${_xml(name)}</filename>\n'
        '  <source><database>${_xml(project.name)}</database><annotation>ZAE Labeler</annotation></source>\n'
        '  <size>\n    <width>$w</width>\n    <height>$h</height>\n    <depth>3</depth>\n  </size>\n'
        '  <segmented>0</segmented>\n'
        '$objects'
        '</annotation>\n',
      );
    }
    return out;
  }

  // ── CoNLL (텍스트 구간): 토큰마다 한 줄 `토큰\tB-클래스`, 줄(문장)마다 빈 줄, 파일마다 `# 파일명` ──

  Future<Map<String, Uint8List>> _conll(bool labeledOnly) async {
    final buf = StringBuffer();
    for (final (d, m) in _items(labeledOnly)) {
      final b = await _bytes(d);
      if (b == null) continue;
      final text = decodeText(b);
      buf.writeln('# ${nameOf(d.id)}');
      for (final sentence in _bioSentences(text, _spansOf(m))) {
        for (final (tok, tag) in sentence) {
          buf.writeln('$tok\t$tag');
        }
        buf.writeln();
      }
    }
    return {'labels.conll': _text(buf.toString())};
  }

  // ── Label Studio JSON: 작업 목록(data + annotations[].result), 좌표는 백분율 ──

  Future<Map<String, Uint8List>> _labelStudio(bool labeledOnly) async {
    final tasks = <Map<String, dynamic>>[];
    var taskId = 0, resultId = 0;
    String rid() => 'r${++resultId}';
    for (final (d, m) in _items(labeledOnly)) {
      final isText = project.mode == LabelingMode.textSpan || dataFileTypeOf(d) == FileType.text;
      final key = isText ? 'text' : 'image';
      Object value = nameOf(d.id);
      if (isText) {
        final b = await _bytes(d);
        value = b == null ? '' : decodeText(b);
      }
      final size = isText ? null : await _imageSize(d);
      Map<String, dynamic> res(String from, String type, Map<String, dynamic> v) => {
        'id': rid(),
        'from_name': from,
        'to_name': key,
        'type': type,
        if (size != null) 'original_width': size.$1,
        if (size != null) 'original_height': size.$2,
        'value': v,
      };
      double pc(double v) => (v * 10000).roundToDouble() / 100;
      final result = <Map<String, dynamic>>[
        if (project.mode == LabelingMode.singleClassification || project.mode == LabelingMode.multiClassification)
          if (_classesOf(m) case final cs when cs.isNotEmpty) res('choice', 'choices', {'choices': cs}),
        for (final b in _boxesOf(m))
          res('label', 'rectanglelabels', {
            'x': pc(b.x),
            'y': pc(b.y),
            'width': pc(b.w),
            'height': pc(b.h),
            'rotation': 0,
            'rectanglelabels': [b.classLabel],
          }),
        for (final g in _polygonsOf(m))
          res('label', 'polygonlabels', {
            'points': [
              for (final p in g.points) [pc(p.x), pc(p.y)],
            ],
            'polygonlabels': [g.classLabel],
          }),
        for (final inst in _instancesOf(m))
          for (final k in inst.points)
            if (k.visible)
              res('kp', 'keypointlabels', {
                'x': pc(k.x),
                'y': pc(k.y),
                'width': 0.5,
                'keypointlabels': [k.name],
              }),
        for (final sp in _spansOf(m))
          res('label', 'labels', {
            'start': sp.start,
            'end': sp.end,
            'text': sp.text,
            'labels': [sp.classLabel],
          }),
      ];
      tasks.add({
        'id': ++taskId,
        'data': {key: value, if (isText) 'file_name': nameOf(d.id)},
        'annotations': [
          {'result': result},
        ],
      });
    }
    return {'label_studio.json': _text(const JsonEncoder.withIndent(' ').convert(tasks))};
  }

  // ── Hugging Face datasets: imagefolder(이미지 + metadata.jsonl) / NER(tokens·ner_tags JSONL) ──

  Future<Map<String, Uint8List>> _huggingFace(bool labeledOnly) async {
    if (project.mode == LabelingMode.textSpan) {
      final lines = <String>[];
      for (final (d, m) in _items(labeledOnly)) {
        final b = await _bytes(d);
        if (b == null) continue;
        final pairs = _bioSentences(decodeText(b), _spansOf(m)).expand((s) => s).toList();
        lines.add(
          jsonEncode({
            'id': nameOf(d.id),
            'tokens': [for (final (t, _) in pairs) t],
            'ner_tags': [for (final (_, g) in pairs) g],
          }),
        );
      }
      return {'data.jsonl': _text(lines.isEmpty ? '' : '${lines.join('\n')}\n')};
    }
    final out = <String, Uint8List>{};
    final lines = <String>[];
    for (final (d, m) in _items(labeledOnly)) {
      final b = await _bytes(d);
      final name = nameOf(d.id);
      if (b != null) out['data/$name'] = b;
      final row = <String, dynamic>{'file_name': name};
      switch (project.mode) {
        case LabelingMode.singleClassification:
          row['label'] = _classesOf(m).firstOrNull;
        case LabelingMode.multiClassification:
          row['labels'] = _classesOf(m);
        case LabelingMode.boundingBox:
          final size = await _imageSize(d);
          final (w, h) = size == null ? (1.0, 1.0) : (size.$1.toDouble(), size.$2.toDouble());
          final boxes = _boxesOf(m);
          row['objects'] = {
            'bbox': [
              for (final x in boxes) [_round(x.x * w), _round(x.y * h), _round(x.w * w), _round(x.h * h)],
            ],
            'category': [for (final x in boxes) _boxClasses.indexOf(x.classLabel)],
          };
        default:
          break;
      }
      lines.add(jsonEncode(row));
    }
    out['data/metadata.jsonl'] = _text(lines.isEmpty ? '' : '${lines.join('\n')}\n');
    final classes = project.mode == LabelingMode.boundingBox ? _boxClasses : project.classes;
    out['classes.txt'] = _text('${classes.join('\n')}\n');
    return out;
  }
}

/// 텍스트를 줄(문장)마다 토큰으로 나누고 BIO 태그를 붙입니다. 토큰은 단어(문자·숫자 묶음)와 기호 하나씩.
List<List<(String, String)>> _bioSentences(String text, List<EntitySpan> spans) {
  final sorted = [...spans]..sort((a, b) => a.start.compareTo(b.start));
  final out = <List<(String, String)>>[];
  var offset = 0;
  for (final line in text.split('\n')) {
    final tokens = <(String, String)>[];
    String? prevSpan;
    for (final mt in RegExp(r'[\p{L}\p{N}_]+|[^\s\p{L}\p{N}_]', unicode: true).allMatches(line)) {
      final s = offset + mt.start, e = offset + mt.end;
      final sp = sorted.where((x) => x.start < e && x.end > s).firstOrNull;
      if (sp == null) {
        tokens.add((mt.group(0)!, 'O'));
        prevSpan = null;
      } else {
        final key = '${sp.start}:${sp.end}:${sp.classLabel}';
        tokens.add((mt.group(0)!, '${key == prevSpan ? 'I' : 'B'}-${sp.classLabel}'));
        prevSpan = key;
      }
    }
    if (tokens.isNotEmpty) out.add(tokens);
    offset += line.length + 1;
  }
  return out;
}

String _xml(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

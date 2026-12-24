// lib/src/features/label/application/export/formats/general_formats.dart
//
// 내보내기 형식: 앱 JSON, CSV, JSONL, 원-핫 CSV, 쌍 CSV, 클래스별 폴더(분류 계열).
part of '../label_exporter.dart';

extension _GeneralFormats on LabelExporter {
  Map<String, dynamic> _appEntry(String dataId, LabelModel m) => {
    'data_id': dataId,
    'file_name': _infoById[dataId]?.fileName,
    'mode': m.mode.name,
    'labeled_at': m.labeledAt.toIso8601String(),
    'label_data': LabelModelConverter.toJson(m),
  };

  Map<String, Uint8List> _appJson(bool labeledOnly) {
    final entries = [
      for (final e in labels.entries)
        if (!labeledOnly || _hasLabel(e.value)) _appEntry(e.key, e.value),
    ];
    final doc = {
      'format': 'zae-labeler',
      'version': 1,
      'exported_at': _now.toIso8601String(),
      'project': {
        'id': project.id,
        'name': project.name,
        'mode': project.mode.name,
        'task': {...project.mode.taxonomy.toJson(), if (project.tags.isNotEmpty) 'tags': project.tags},
        'classes': project.classes,
      },
      'labels': entries,
    };
    return {'labels.json': _text(const JsonEncoder.withIndent('  ').convert(doc))};
  }

  Future<Map<String, Uint8List>> _csv(bool labeledOnly) async {
    if (project.mode == LabelingMode.crossClassification) return _pairCsv(labeledOnly, fileName: 'labels.csv');
    if (project.mode == LabelingMode.boundingBox) return _boxCsv(labeledOnly);
    if (project.mode == LabelingMode.polygon) return _polygonCsv(labeledOnly);
    if (project.mode == LabelingMode.keypoint) return _keypointCsv(labeledOnly);
    if (project.mode == LabelingMode.textSpan) {
      return {
        'labels.csv': _csvBytes([
          ['file_name', 'start', 'end', 'class', 'text', if (_tagged) 'tags'],
          for (final (d, m) in _items(labeledOnly))
            if (_spansOf(m).isEmpty)
              [nameOf(d.id), '', '', '', '', if (_tagged) '']
            else
              for (final sp in _spansOf(m)) [nameOf(d.id), '${sp.start}', '${sp.end}', sp.classLabel, sp.text, if (_tagged) sp.tags.join(';')],
        ]),
      };
    }
    if (project.mode == LabelingMode.timeSeriesSpan) {
      return {
        'labels.csv': _csvBytes([
          ['file_name', 'start', 'end', 'class', if (_tagged) 'tags'],
          for (final (d, m) in _items(labeledOnly))
            if (_timeSpansOf(m).isEmpty)
              [nameOf(d.id), '', '', '', if (_tagged) '']
            else
              for (final sp in _timeSpansOf(m)) [nameOf(d.id), '${sp.start}', '${sp.end}', sp.classLabel, if (_tagged) sp.tags.join(';')],
        ]),
      };
    }
    final multi = project.mode == LabelingMode.multiClassification;
    return {
      'labels.csv': _csvBytes([
        ['file_name', multi ? 'labels' : 'label'],
        for (final (d, m) in _items(labeledOnly)) [nameOf(d.id), _classesOf(m).join(';')],
      ]),
    };
  }

  Map<String, Uint8List> _jsonl(bool labeledOnly) {
    final lines = <String>[];
    if (project.mode == LabelingMode.boundingBox) {
      for (final (d, m) in _items(labeledOnly)) {
        lines.add(
          jsonEncode({
            'file_name': nameOf(d.id),
            'boxes': [for (final b in _boxesOf(m)) b.toJson()],
          }),
        );
      }
    } else if (project.mode == LabelingMode.polygon) {
      for (final (d, m) in _items(labeledOnly)) {
        lines.add(
          jsonEncode({
            'file_name': nameOf(d.id),
            'polygons': [for (final g in _polygonsOf(m)) g.toJson()],
          }),
        );
      }
    } else if (project.mode == LabelingMode.keypoint) {
      for (final (d, m) in _items(labeledOnly)) {
        lines.add(
          jsonEncode({
            'file_name': nameOf(d.id),
            'instances': [for (final i in _instancesOf(m)) i.toJson()],
          }),
        );
      }
    } else if (project.mode == LabelingMode.crossClassification) {
      for (final p in _pairs(labeledOnly)) {
        lines.add(jsonEncode({'source': nameOf(p.sourceId), 'target': nameOf(p.targetId), 'relation': p.relation}));
      }
    } else {
      final multi = project.mode == LabelingMode.multiClassification;
      for (final (d, m) in _items(labeledOnly)) {
        final cs = _classesOf(m);
        lines.add(jsonEncode({'file_name': nameOf(d.id), if (multi) 'labels': cs else 'label': cs.firstOrNull}));
      }
    }
    return {'labels.jsonl': _text(lines.isEmpty ? '' : '${lines.join('\n')}\n')};
  }

  Map<String, Uint8List> _oneHotCsv(bool labeledOnly) => {
    'labels_onehot.csv': _csvBytes([
      ['file_name', ...project.classes],
      for (final (d, m) in _items(labeledOnly)) [nameOf(d.id), for (final c in project.classes) _classesOf(m).contains(c) ? '1' : '0'],
    ]),
  };

  Map<String, Uint8List> _pairCsv(bool labeledOnly, {String fileName = 'pairs.csv'}) => {
    fileName: _csvBytes([
      ['source', 'target', 'relation'],
      for (final p in _pairs(labeledOnly)) [nameOf(p.sourceId), nameOf(p.targetId), p.relation],
    ]),
  };

  Future<Map<String, Uint8List>> _classFolders() async {
    final out = <String, Uint8List>{};
    for (final (d, m) in _items(true)) {
      final cls = _classesOf(m).firstOrNull;
      final bytes = cls == null ? null : await _bytes(d);
      if (cls == null || bytes == null) continue;
      out['${_safeFolder(cls)}/${nameOf(d.id)}'] = bytes;
    }
    return out;
  }
}

String _safeFolder(String s) {
  final v = s.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
  return v.isEmpty ? '_' : v;
}

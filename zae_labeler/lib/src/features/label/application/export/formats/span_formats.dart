// lib/src/features/label/application/export/formats/span_formats.dart
//
// 내보내기 형식: 텍스트·시계열 구간 JSONL.
part of '../label_exporter.dart';

extension _SpanFormats on LabelExporter {
  /// 시계열 구간 JSONL: 한 줄에 파일 하나, `label`은 `[start, end, class]`(샘플 번호, end 미포함).
  Map<String, Uint8List> _timeSpanJsonl(bool labeledOnly) {
    final lines = [
      for (final (d, m) in _items(labeledOnly))
        jsonEncode({
          'file_name': nameOf(d.id),
          'label': [
            for (final sp in _timeSpansOf(m)) [sp.start, sp.end, sp.classLabel],
          ],
          'spans': [for (final sp in _timeSpansOf(m)) sp.toJson()],
        }),
    ];
    return {'labels.jsonl': _text(lines.isEmpty ? '' : '${lines.join('\n')}\n')};
  }

  /// 텍스트 구간 JSONL: 한 줄에 문서 하나. 본문을 읽을 수 있으면 `text`도 넣고,
  /// `label`은 doccano 형식(`[start, end, class]`)이라 바로 학습 도구에 넣을 수 있습니다.
  Future<Map<String, Uint8List>> _spanJsonl(bool labeledOnly) async {
    final lines = <String>[];
    for (final (d, m) in _items(labeledOnly)) {
      final b = await _bytes(d);
      final spans = _spansOf(m);
      lines.add(
        jsonEncode({
          'file_name': nameOf(d.id),
          if (b != null) 'text': decodeText(b),
          'label': [
            for (final sp in spans) [sp.start, sp.end, sp.classLabel],
          ],
          'spans': [for (final sp in spans) sp.toJson()],
        }),
      );
    }
    return {'labels.jsonl': _text(lines.isEmpty ? '' : '${lines.join('\n')}\n')};
  }
}

List<EntitySpan> _spansOf(LabelModel? m) => m is TextSpanLabelModel ? m.spans : const [];

List<TimeSpan> _timeSpansOf(LabelModel? m) => m is TimeSpanLabelModel ? m.spans : const [];

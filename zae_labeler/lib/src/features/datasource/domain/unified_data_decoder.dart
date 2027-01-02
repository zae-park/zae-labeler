// lib/src/features/datasource/domain/unified_data_decoder.dart
import 'dart:convert' show base64Decode, base64Encode, jsonDecode, utf8;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute, debugPrint;
import 'package:path/path.dart' as p;

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/data/unified_data.dart';

import 'image_compat.dart';

/// 파일 이름·MIME으로 데이터 종류를 추정합니다.
FileType inferFileType(DataInfo info) {
  final mime = (info.mimeType ?? '').toLowerCase();
  final ext = p.extension(info.fileName).toLowerCase();
  if (mime.startsWith('image/') || const ['.png', '.jpg', '.jpeg', '.webp', '.gif', '.bmp', '.avif', '.tif', '.tiff'].contains(ext)) return FileType.image;
  if (mime == 'text/csv' || mime == 'text/tab-separated-values' || ext == '.csv' || ext == '.tsv') return FileType.series;
  if (mime.contains('json') || ext == '.json') return FileType.object;
  if (mime == 'text/plain' || mime == 'text/markdown' || const ['.txt', '.md', '.text'].contains(ext)) return FileType.text;
  return FileType.unsupported;
}

/// `data:<mime>;base64,XXXX` → `XXXX`
String stripDataUrl(String s) {
  final i = s.indexOf(',');
  return s.startsWith('data:') && i != -1 ? s.substring(i + 1) : s;
}

/// [DataInfo.base64Content]가 있으면 원본 바이트로 바꿉니다. 없거나 깨졌으면 null.
Uint8List? inlineBytesOf(DataInfo info) {
  final b64 = info.base64Content?.trim();
  if (b64 == null || b64.isEmpty) return null;
  try {
    return base64Decode(stripDataUrl(b64));
  } catch (e) {
    debugPrint('[decoder] invalid base64 for ${info.fileName}: $e');
    return null;
  }
}

/// 원본 바이트를 종류에 맞는 [UnifiedData]로 만듭니다.
UnifiedData decodeUnifiedData(DataInfo info, Uint8List bytes) {
  switch (inferFileType(info)) {
    case FileType.image:
      return UnifiedData(dataInfo: info, fileType: FileType.image, imageBase64: base64Encode(displayableImageBytes(bytes)));
    case FileType.series:
      final (values, report) = parseSeries(utf8.decode(bytes, allowMalformed: true));
      return UnifiedData(dataInfo: info, fileType: FileType.series, seriesData: values, seriesReport: report);
    case FileType.object:
      return UnifiedData(dataInfo: info, fileType: FileType.object, objectData: parseJsonObject(utf8.decode(bytes, allowMalformed: true)));
    case FileType.text:
      return UnifiedData.fromText(info: info, text: decodeText(bytes));
    case FileType.unsupported:
      return UnifiedData(dataInfo: info, fileType: FileType.unsupported);
  }
}

/// 내용을 구할 수 없을 때: 종류는 유지하고 내용만 비운 항목.
UnifiedData emptyUnifiedData(DataInfo info) {
  switch (inferFileType(info)) {
    case FileType.image:
      return UnifiedData(dataInfo: info, fileType: FileType.image, imageBase64: '');
    case FileType.series:
      return UnifiedData(dataInfo: info, fileType: FileType.series, seriesData: const <double>[]);
    case FileType.object:
      return UnifiedData(dataInfo: info, fileType: FileType.object, objectData: <String, dynamic>{});
    case FileType.text:
      return UnifiedData.fromText(info: info, text: '');
    case FileType.unsupported:
      return UnifiedData(dataInfo: info, fileType: FileType.unsupported);
  }
}

/// UTF-8 텍스트로 읽습니다(BOM 제거, 줄바꿈은 \n으로 통일 — 글자 위치가 기기마다 같도록).
String decodeText(Uint8List bytes) {
  var t = utf8.decode(bytes, allowMalformed: true);
  if (t.startsWith('\uFEFF')) t = t.substring(1);
  return t.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
}

/// 숫자만 뽑아 시계열로 만듭니다. 자세한 규칙은 [parseSeries].
List<double> parseCsvToSeries(String text) => parseSeries(text).$1;

/// 바이트가 이보다 크면 PC·휴대폰 앱은 따로 떨어진 일꾼(isolate)에서 읽습니다(화면이 멈추지 않게).
const int kSeriesIsolateBytes = 512 * 1024;

/// CSV·TSV를 시계열과 형식 보고로 읽습니다(정규식 없이 한 번 훑기).
/// - 구분 문자: 첫 줄에 가장 많은 쉼표·탭·세미콜론(없으면 한 열).
/// - 데이터 줄이 하나뿐이면 그 줄의 숫자 전체가 시계열(예전 `1,2,3,4` 형식).
/// - 열이 여럿이면 열을 섞지 않고 숫자 열 하나만 씁니다. 첫 숫자 열이 계속 커지기만 하면(시간·번호 열)
///   다음 숫자 열을 씁니다.
/// - 첫 줄에 숫자가 아닌 칸이 있고 다음 줄이 숫자면 머리줄로 봅니다.
(List<double>, SeriesReport) parseSeries(String text) {
  // 줄 나누기(\r\n·\r·\n), 빈 줄 제외
  final lines = <String>[];
  var start = 0;
  final len = text.length;
  for (var i = 0; i <= len; i++) {
    final c = i < len ? text.codeUnitAt(i) : 10;
    if (c == 10 || c == 13) {
      if (i > start) {
        final line = text.substring(start, i);
        if (line.trim().isNotEmpty) lines.add(line);
      }
      start = i + 1;
    }
  }
  if (lines.isEmpty) return (<double>[], const SeriesReport(rows: 0, columns: 0));
  if (lines.first.startsWith('\uFEFF')) lines[0] = lines.first.substring(1);

  final delim = _delimiterOf(lines.first);
  List<String> cells(String line) => delim == null ? [line] : line.split(delim);
  double? num(String s) {
    final t = s.trim();
    if (t.isEmpty) return null;
    final v = double.tryParse(t);
    return v != null && v.isFinite ? v : null;
  }

  final first = cells(lines.first);
  final header = lines.length > 1 && first.any((c) => c.trim().isNotEmpty && num(c) == null) && cells(lines[1]).any((c) => num(c) != null);
  final body = header ? lines.skip(1) : lines;
  final rows = lines.length - (header ? 1 : 0);

  // 한 줄짜리, 또는 머리줄 없이 숫자만 줄마다 개수가 다르게 이어 쓴 파일(예전 `1,2\n3`): 줄 전체를 이어 붙임
  if (rows == 1 || !header && _wrappedNumbers(body.take(200).map(cells))) {
    final values = <double>[];
    var skipped = 0, width = 0;
    for (final line in body) {
      final row = cells(line);
      if (row.length > width) width = row.length;
      for (final c in row) {
        final v = num(c);
        v == null ? skipped++ : values.add(v);
      }
    }
    return (values, SeriesReport(rows: rows, columns: width, header: header, skippedCells: skipped));
  }
  // 칸 수(가장 흔한 값)와 열 고르기는 앞쪽 줄로
  final sample = body.take(200).map(cells).toList();
  final counts = <int, int>{};
  for (final r in sample) {
    counts[r.length] = (counts[r.length] ?? 0) + 1;
  }
  final columns = counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  final numeric = [
    for (var k = 0; k < columns; k++)
      if (sample.where((r) => k < r.length && num(r[k]) != null).length * 2 >= sample.length) k,
  ];
  int? used = numeric.isEmpty ? null : numeric.first;
  int? indexCol;
  if (used != null && numeric.length > 1 && _increasing(sample, used, num)) {
    indexCol = used;
    used = numeric[1];
  }
  if (used == null) {
    return (<double>[], SeriesReport(rows: rows, columns: columns, header: header, skippedCells: rows));
  }

  final values = <double>[];
  var skipped = 0, ragged = 0;
  for (final line in body) {
    final r = cells(line);
    if (r.length != columns) ragged++;
    final v = used < r.length ? num(r[used]) : null;
    v == null ? skipped++ : values.add(v);
  }
  return (
    values,
    SeriesReport(
      rows: rows,
      columns: columns,
      usedColumn: columns > 1 ? used : null,
      usedColumnName: header && used < first.length ? first[used].trim() : null,
      skippedIndexColumn: indexCol,
      header: header,
      skippedCells: skipped,
      raggedRows: ragged,
    ),
  );
}

String? _delimiterOf(String line) {
  String? best;
  var most = 0;
  for (final d in const [',', '\t', ';']) {
    final n = d.allMatches(line).length;
    if (n > most) {
      most = n;
      best = d;
    }
  }
  return best;
}

/// 칸이 모두 숫자인데 줄마다 칸 수가 다르면 표가 아니라 값을 이어 쓴 것으로 봅니다.
bool _wrappedNumbers(Iterable<List<String>> rows) {
  int? width;
  var ragged = false;
  for (final r in rows) {
    for (final c in r) {
      final t = c.trim();
      if (t.isNotEmpty && double.tryParse(t) == null) return false;
    }
    if (width != null && r.length != width) ragged = true;
    width ??= r.length;
  }
  return ragged;
}

/// 앞쪽 줄에서 이 열이 계속 커지기만 하는지(시간·번호 열).
bool _increasing(List<List<String>> sample, int k, double? Function(String) num) {
  double? prev;
  var seen = 0;
  for (final r in sample) {
    final v = k < r.length ? num(r[k]) : null;
    if (v == null) continue;
    if (prev != null && v <= prev) return false;
    prev = v;
    seen++;
  }
  return seen >= 3;
}

/// [decodeUnifiedData]와 같지만, 큰 CSV는 화면을 멈추지 않도록 따로 읽습니다.
/// (웹은 일꾼이 없어 같은 자리에서 읽되, 한 번 훑는 파서라 예전보다 빠릅니다.)
Future<UnifiedData> decodeUnifiedDataAsync(DataInfo info, Uint8List bytes) async {
  if (inferFileType(info) != FileType.series || bytes.length < kSeriesIsolateBytes) return decodeUnifiedData(info, bytes);
  final (values, report) = await compute(_parseSeriesBytes, bytes);
  return UnifiedData(dataInfo: info, fileType: FileType.series, seriesData: values, seriesReport: report);
}

(List<double>, SeriesReport) _parseSeriesBytes(Uint8List bytes) => parseSeries(utf8.decode(bytes, allowMalformed: true));

/// JSON을 Map으로. 배열/값이면 `_root`/`_value`로 감쌉니다. 실패하면 빈 Map.
Map<String, dynamic> parseJsonObject(String text) {
  try {
    final parsed = jsonDecode(text);
    if (parsed is Map) return parsed.cast<String, dynamic>();
    if (parsed is List) return {'_root': parsed};
    return {'_value': parsed};
  } catch (e) {
    debugPrint('[decoder] json parse error: $e');
    return <String, dynamic>{};
  }
}

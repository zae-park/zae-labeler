import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/features/datasource/domain/unified_data_decoder.dart';

void main() {
  group('parseSeries', () {
    test('한 열 + 머리줄: 머리줄만 건너뛰고 알릴 것 없음', () {
      final (v, r) = parseSeries('value\n1\n2.5\n-3\n');
      expect(v, [1, 2.5, -3]);
      expect(r.header, isTrue);
      expect(r.rows, 3);
      expect(r.hasNotice, isFalse);
    });

    test('한 줄짜리 CSV는 줄 전체가 시계열(예전 형식)', () {
      final (v, r) = parseSeries('1,2,3,4');
      expect(v, [1, 2, 3, 4]);
      expect(r.usedColumn, isNull);
      expect(r.hasNotice, isFalse);
    });

    test('머리줄 없이 숫자를 줄마다 다르게 이어 쓴 파일은 예전처럼 이어 붙임', () {
      final (v, r) = parseSeries('1,2\n3');
      expect(v, [1, 2, 3]);
      expect(r.hasNotice, isFalse);
    });

    test('여러 열은 섞지 않고 한 열만, 시간 열은 건너뜀', () {
      final (v, r) = parseSeries('t,temp,hum\n0,20,50\n1,21,51\n2,19,52\n3,22,53');
      expect(v, [20, 21, 19, 22], reason: '계속 커지는 t 열 대신 temp');
      expect(r.columns, 3);
      expect(r.usedColumn, 1);
      expect(r.usedColumnName, 'temp');
      expect(r.skippedIndexColumn, 0);
      expect(r.hasNotice, isTrue);
    });

    test('날짜 열(숫자 아님)은 고르지 않음', () {
      final (v, r) = parseSeries('date;value\n2024-01-01;3\n2024-01-02;4\n2024-01-03;5');
      expect(v, [3, 4, 5]);
      expect(r.usedColumnName, 'value');
      expect(r.skippedIndexColumn, isNull);
    });

    test('빈 칸·숫자 아닌 칸·칸 수가 다른 줄을 센다', () {
      final (v, r) = parseSeries('a,b\n1,2\nx,3\n,4\n5\n0,7');
      expect(v, [1, 5, 0]);
      expect(r.skippedCells, 2);
      expect(r.raggedRows, 1);
      expect(r.hasNotice, isTrue);
    });

    test('\\r\\n·BOM·빈 줄', () {
      final (v, r) = parseSeries('\uFEFFv\r\n1\r\n\r\n2\r\n');
      expect(v, [1, 2]);
      expect(r.header, isTrue);
    });

    test('숫자가 하나도 없으면 빈 시계열', () {
      final (v, _) = parseSeries('a,b\nx,y\nz,w');
      expect(v, isEmpty);
    });

    test('큰 파일(20만 줄 × 3열)도 빨리 읽는다', () {
      final b = StringBuffer('t,a,b\n');
      for (var i = 0; i < 200000; i++) {
        b.writeln('$i,${i % 97},${i % 13}');
      }
      final sw = Stopwatch()..start();
      final (v, r) = parseSeries(b.toString());
      sw.stop();
      expect(v.length, 200000);
      expect(r.usedColumn, 1);
      expect(sw.elapsedMilliseconds, lessThan(3000));
    });

    test('decodeUnifiedDataAsync: 큰 CSV도 같은 결과 + 보고', () async {
      final b = StringBuffer('v\n');
      for (var i = 0; i < 120000; i++) {
        b.writeln(i % 10);
      }
      final bytes = Uint8List.fromList(utf8.encode(b.toString()));
      expect(bytes.length, greaterThan(kSeriesIsolateBytes ~/ 4));
      final d = await decodeUnifiedDataAsync(DataInfo(id: 'x', fileName: 'big.csv'), bytes);
      expect(d.seriesData!.length, 120000);
      expect(d.seriesReport!.header, isTrue);
    });
  });
}

// tool/web_test_bundle.dart
//
// 크롬 테스트용 묶음 파일 만들기: `dart run tool/web_test_bundle.dart <묶음 번호> <묶음 수>`
// `flutter test --platform=chrome`는 테스트 파일마다 웹으로 따로 컴파일해서 대부분의 시간이 컴파일에 듭니다.
// 파일들을 하나로 묶어(각 파일의 main을 group으로 감싸) 한 번만 컴파일합니다.
// @TestOn('vm') 파일은 뺍니다. 만든 파일(test/web_bundle_test.dart)은 저장소에 넣지 않습니다.
import 'dart:io';

void main(List<String> args) {
  final shard = args.isNotEmpty ? int.parse(args[0]) : 0;
  final total = args.length > 1 ? int.parse(args[1]) : 1;
  const out = 'test/web_bundle_test.dart';
  final files =
      Directory('test')
          .listSync(recursive: true)
          .whereType<File>()
          .map((f) => f.path.replaceAll(r'\', '/'))
          .where((p) => p.endsWith('_test.dart') && p != out)
          .where((p) => !RegExp(r"^@TestOn\('vm'\)", multiLine: true).hasMatch(File(p).readAsStringSync()))
          .toList()
        ..sort();
  final mine = [
    for (var i = 0; i < files.length; i++)
      if (i % total == shard) files[i],
  ];
  final b = StringBuffer()
    ..writeln('// 자동 생성(tool/web_test_bundle.dart). 고치지 마세요.')
    ..writeln("@TestOn('browser')")
    ..writeln('library;')
    ..writeln("import 'package:flutter_test/flutter_test.dart';");
  for (final (i, f) in mine.indexed) {
    b.writeln("import '${f.substring('test/'.length)}' as t$i;");
  }
  b.writeln('\nvoid main() {');
  for (final (i, f) in mine.indexed) {
    b.writeln("  group('${f.substring('test/'.length)}', t$i.main);");
  }
  b.writeln('}');
  File(out).writeAsStringSync(b.toString());
  stdout.writeln('묶음 $shard/$total: 파일 ${mine.length}개 → $out');
}

// tool/gen_how_to.dart
//
// site/pages 사용법 글 → assets/help/how_to.json(앱 안 사용법 검색 자료).
// site/pages를 고치면 `dart run tool/gen_how_to.dart`를 다시 돌리세요(테스트가 확인합니다).
import 'dart:io';

import 'gen_site.dart';

void main() {
  final root = Directory.current;
  final out = File('${root.path}/assets/help/how_to.json');
  out.writeAsStringSync(renderHowTo(loadPages(root)));
  stdout.writeln('${out.path} (${out.lengthSync()} bytes)');
}

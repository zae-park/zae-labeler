// tool/bump_version.dart
//
// 앱과 PC 에이전트 연결 도우미(브릿지)의 버전을 한 번에 바꿉니다. 둘은 같은 번호를 씁니다.
//
//   dart run tool/bump_version.dart 2.0.0
//
// 바꾸는 곳: pubspec.yaml, agent_bridge/package.json, agent_bridge/mcpb/manifest.json,
//           agent_bridge/bin/zae-labeler-agent.js(VERSION). 브릿지 테스트가 둘이 같은지 확인합니다.
import 'dart:io';

final _semver = RegExp(r'^\d+\.\d+\.\d+$');

void main(List<String> args) {
  if (args.length != 1 || !_semver.hasMatch(args.single)) {
    stderr.writeln('사용법: dart run tool/bump_version.dart <x.y.z>');
    exit(64);
  }
  final v = args.single;
  _replace('pubspec.yaml', RegExp(r'^version: .+$', multiLine: true), 'version: $v');
  _replace('agent_bridge/package.json', RegExp(r'^  "version": "[^"]+",$', multiLine: true), '  "version": "$v",');
  _replace('agent_bridge/mcpb/manifest.json', RegExp(r'^  "version": "[^"]+",$', multiLine: true), '  "version": "$v",');
  _replace('agent_bridge/bin/zae-labeler-agent.js', RegExp(r"^const VERSION = '[^']+';$", multiLine: true), "const VERSION = '$v';");
  stdout.writeln('버전을 $v(으)로 바꿨습니다.');
}

void _replace(String path, RegExp pattern, String to) {
  final f = File(path);
  final s = f.readAsStringSync();
  if (pattern.allMatches(s).length != 1) {
    stderr.writeln('$path: 버전 줄을 정확히 한 번 찾지 못했습니다.');
    exit(1);
  }
  f.writeAsStringSync(s.replaceFirst(pattern, to));
}

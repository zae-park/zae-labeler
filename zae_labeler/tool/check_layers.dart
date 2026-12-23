// tool/check_layers.dart
//
// lib/ 아래 import가 계층 규칙을 지키는지 검사합니다. 실행: dart run tool/check_layers.dart
//
// 계층 (위 → 아래, 아래는 위를 모름)
//   app      : 앱 시작점·라우터·의존성 연결. 무엇이든 불러올 수 있음
//   features : 기능. core·infra·shared·l10n을 쓰고, 다른 기능은 기준 목록에 있는 것만
//   shared   : 공용 화면 요소(테마·위젯). core·l10n만
//   infra    : 플랫폼 구현(저장소·파일·Firebase). core만
//   core     : 도메인 모델·규칙·기반 provider. 아무 계층에도 기대지 않음
//
// 기능 사이의 의존은 tool/layer_baseline.txt에 적힌 것만 허용합니다(지금 있는 것을 기록한 목록).
// 목록에 없는 새 의존이 생기면 실패하고, 없어진 의존은 목록에서 지우라고 알려 줍니다.
import 'dart:io';

const _allowed = <String, Set<String>>{
  'core': {'core'},
  'infra': {'core', 'infra'},
  'shared': {'core', 'shared', 'l10n'},
  'feature': {'core', 'infra', 'shared', 'l10n'},
};

String? _layerOf(String path) {
  // path: lib/ 기준 상대 경로
  final p = path.split('/');
  if (p.first == 'l10n') return 'l10n';
  if (p.first != 'src') return 'root';
  return switch (p[1]) {
    'features' => 'feature:${p[2]}',
    'app' || 'core' || 'infra' || 'shared' => p[1],
    _ => 'unknown:${p[1]}',
  };
}

void main(List<String> args) {
  final root = Directory('lib');
  final baselineFile = File('tool/layer_baseline.txt');
  final baseline = baselineFile.existsSync()
      ? baselineFile.readAsLinesSync().map((l) => l.trim()).where((l) => l.isNotEmpty && !l.startsWith('#')).toSet()
      : <String>{};

  final directive = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]([^;]*);''', multiLine: true);
  final conditional = RegExp(r'''['"]([^'"]+\.dart)['"]''');
  final violations = <String, List<String>>{};
  final featureEdges = <String>{};

  for (final entity in root.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final rel = entity.path.replaceAll('\\', '/').substring('lib/'.length);
    final from = _layerOf(rel)!;
    if (from == 'l10n' || from == 'root' || from == 'app') continue;
    final dir = rel.contains('/') ? rel.substring(0, rel.lastIndexOf('/')) : '';
    for (final m in directive.allMatches(entity.readAsStringSync())) {
      for (final uri in [m.group(1)!, ...conditional.allMatches(m.group(2)!).map((c) => c.group(1)!)]) {
        final String target;
        if (uri.startsWith('package:zae_labeler/')) {
          target = uri.substring('package:zae_labeler/'.length);
        } else if (uri.startsWith('package:') || uri.startsWith('dart:')) {
          continue;
        } else {
          target = Uri.parse('$dir/').resolve(uri).path.replaceFirst(RegExp(r'^/'), '');
        }
        final to = _layerOf(target)!;
        if (to == from) continue;
        final fromKind = from.startsWith('feature:') ? 'feature' : from;
        if (from.startsWith('feature:') && to.startsWith('feature:')) {
          final edge = '${from.substring(8)} -> ${to.substring(8)}';
          featureEdges.add(edge);
          if (baseline.contains(edge)) continue;
          violations.putIfAbsent('새 기능 간 의존: $edge', () => []).add(rel);
          continue;
        }
        if (_allowed[fromKind]?.contains(to) ?? false) continue;
        violations.putIfAbsent('$from → $to', () => []).add('$rel → $target');
      }
    }
  }

  final stale = baseline.difference(featureEdges);
  if (stale.isNotEmpty) {
    stdout.writeln('기준 목록에서 지워도 되는 의존(이제 없음):');
    for (final e in stale.toList()..sort()) {
      stdout.writeln('  $e');
    }
  }
  if (args.contains('--print-edges')) {
    for (final e in featureEdges.toList()..sort()) {
      stdout.writeln(e);
    }
  }
  if (violations.isEmpty) {
    stdout.writeln('계층 규칙 통과 (기능 간 의존 ${featureEdges.length}개는 기준 목록에 있음)');
    return;
  }
  stderr.writeln('계층 규칙 위반:');
  for (final e in violations.entries) {
    stderr.writeln('  ${e.key}');
    for (final f in e.value.take(5)) {
      stderr.writeln('    $f');
    }
    if (e.value.length > 5) stderr.writeln('    … 외 ${e.value.length - 5}곳');
  }
  stderr.writeln('\n규칙은 ARCHITECTURE.md를 보세요. 기능 간 의존이 정말 필요하면 tool/layer_baseline.txt에 추가하세요.');
  exitCode = 1;
}

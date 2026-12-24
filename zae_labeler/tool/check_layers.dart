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
//
// 기능 안 폴더 (위 → 아래, 아래는 위를 모름)
//   presentation : 화면·위젯
//   application  : provider·유스케이스·뷰모델
//   data         : 저장소·서버·플랫폼 입출력
//   domain       : 순수 모델·규칙
//
// 기능 공개 진입점(Facade): 다른 기능은 그 기능의 `features/<기능>/<기능>.dart`만 불러옵니다.
// 내부 파일을 직접 부르면 실패합니다(테스트는 검사하지 않음).
//
// 기능 간 순환: 화면(presentation/ 폴더)을 뺀 코드(모델·로직·provider·유스케이스)끼리는 순환이 없어야 합니다.
// 화면은 다른 기능의 화면을 열 수 있으므로(예: 목록 → 라벨링 → 검수) 화면끼리의 순환은 허용합니다.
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

const _subRank = {'domain': 0, 'data': 1, 'application': 2, 'presentation': 3};

/// src/features/<기능>/<폴더>/... 의 폴더(domain·data·application·presentation). 진입점 등 그 밖은 null.
String? _subLayerOf(String path) {
  final p = path.split('/');
  return p.length > 4 && _subRank.containsKey(p[3]) ? p[3] : null;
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
  // 화면을 뺀 기능 간 의존: from → to → 예시 파일
  final coreEdges = <String, Map<String, String>>{};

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
        if (to == from) {
          if (from.startsWith('feature:')) {
            final a = _subLayerOf(rel), b = _subLayerOf(target);
            if (a != null && b != null && _subRank[b]! > _subRank[a]!) {
              violations.putIfAbsent('기능 안 폴더 방향 위반: ${from.substring(8)} $a → $b', () => []).add('$rel → $target');
            }
          }
          continue;
        }
        final fromKind = from.startsWith('feature:') ? 'feature' : from;
        if (from.startsWith('feature:') && to.startsWith('feature:')) {
          final edge = '${from.substring(8)} -> ${to.substring(8)}';
          featureEdges.add(edge);
          final toFeature = to.substring(8);
          if (target != 'src/features/$toFeature/$toFeature.dart') {
            violations
                .putIfAbsent('공개 진입점이 아닌 내부 파일 사용: ${from.substring(8)} -> $toFeature (features/$toFeature/$toFeature.dart로 바꾸세요)', () => [])
                .add('$rel → $target');
          }
          if (!rel.contains('/presentation/') && !target.contains('/presentation/')) {
            coreEdges.putIfAbsent(from.substring(8), () => {}).putIfAbsent(to.substring(8), () => '$rel → $target');
          }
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
  for (final cycle in _cycles(coreEdges)) {
    violations.putIfAbsent('화면 밖 기능 간 순환: ${[...cycle, cycle.first].join(' -> ')}', () => []).addAll([
      for (var i = 0; i < cycle.length; i++) coreEdges[cycle[i]]![cycle[(i + 1) % cycle.length]]!,
    ]);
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

/// 순환을 하나씩 찾습니다(깊이 우선 탐색, 같은 순환은 한 번만).
List<List<String>> _cycles(Map<String, Map<String, String>> edges) {
  final found = <List<String>>[];
  final seen = <String>{};
  final state = <String, int>{}; // 1: 탐색 중, 2: 끝
  final path = <String>[];
  void visit(String v) {
    state[v] = 1;
    path.add(v);
    for (final w in (edges[v]?.keys.toList() ?? <String>[])..sort()) {
      if (state[w] == 1) {
        final cycle = path.sublist(path.indexOf(w));
        final key = ([...cycle]..sort()).join(',');
        if (seen.add(key)) found.add(cycle);
      } else if (state[w] == null) {
        visit(w);
      }
    }
    path.removeLast();
    state[v] = 2;
  }

  for (final v in edges.keys.toList()..sort()) {
    if (state[v] == null) visit(v);
  }
  return found;
}

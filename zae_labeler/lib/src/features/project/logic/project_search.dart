// lib/src/features/project/logic/project_search.dart
//
// 프로젝트 목록 검색: 프로젝트 이름뿐 아니라 파일 이름·클래스(라벨) 이름·작업자 이름으로도 찾습니다.
import '../../../core/models/project/project_model.dart';

/// 검색어와 맞은 곳. 이름이 맞으면 따로 알릴 필요가 없어 나머지는 비워 둘 수 있습니다.
class ProjectMatch {
  final bool name;
  final List<String> classes;
  final List<String> files;

  /// 맞은 파일 수(목록 [files]에는 앞 몇 개만 담습니다)
  final int fileCount;
  final List<String> actors;

  const ProjectMatch({this.name = false, this.classes = const [], this.files = const [], this.fileCount = 0, this.actors = const []});

  bool get any => name || classes.isNotEmpty || fileCount > 0 || actors.isNotEmpty;
}

/// [query]가 비어 있으면 모두 맞음으로 봅니다. 대소문자와 양끝 공백은 무시합니다.
ProjectMatch? matchProject(Project p, String query, {Iterable<String> actors = const [], int maxFiles = 3}) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const ProjectMatch(name: true);
  bool hit(String s) => s.toLowerCase().contains(q);
  final files = <String>[];
  var fileCount = 0;
  for (final d in p.dataInfos) {
    if (hit(d.fileName)) {
      fileCount++;
      if (files.length < maxFiles) files.add(d.fileName);
    }
  }
  final m = ProjectMatch(
    name: hit(p.name),
    classes: [
      for (final c in p.classes)
        if (hit(c)) c,
    ],
    files: files,
    fileCount: fileCount,
    actors: {
      for (final a in actors)
        if (hit(a)) a,
    }.toList(),
  );
  return m.any ? m : null;
}

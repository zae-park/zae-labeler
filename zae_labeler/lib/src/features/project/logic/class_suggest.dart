// lib/src/features/project/logic/class_suggest.dart
//
// 넣은 데이터에서 클래스 후보 찾기(기기 안에서만, 서버·AI 없이).
// 1) 폴더 이름: `pets/cat/001.jpg`, `pets/dog/002.jpg` → cat, dog
// 2) 파일 이름 앞부분: `cat_001.jpg`, `dog-17.png` → cat, dog
// 흔한 이름(images, train, img, IMG, DSC 등)과 모든 파일에 똑같이 붙은 이름은 뺍니다.
import '../../../core/models/data/data_info.dart';
import '../../../platform_helpers/folder/folder_access.dart';

enum ClassSuggestionSource { folder, fileName }

class ClassSuggestion {
  final String name;

  /// 이 이름으로 묶인 파일 수
  final int count;

  const ClassSuggestion(this.name, this.count);

  @override
  String toString() => '$name($count)';
}

class ClassSuggestions {
  final ClassSuggestionSource source;
  final List<ClassSuggestion> items;

  const ClassSuggestions(this.source, this.items);

  List<String> get names => [for (final s in items) s.name];
}

/// 너무 흔해서 클래스로 볼 수 없는 이름(소문자).
const _generic = {
  'images', 'image', 'imgs', 'img', 'pictures', 'picture', 'pics', 'pic', 'photos', 'photo', 'data', 'dataset', 'datasets', //
  'train', 'training', 'val', 'valid', 'validation', 'test', 'testing', 'dev', 'raw', 'samples', 'sample', 'files', 'file',
  'dsc', 'dcim', 'screenshot', 'screen', 'scan', 'frame', 'frames', 'untitled', 'new', 'copy', 'tmp', 'temp', 'download', 'downloads',
  'all', 'misc', 'unknown', 'output', 'input', 'src', 'jpg', 'jpeg', 'png', 'kakaotalk', 'whatsapp', 'pxl', 'mvimg', 'video',
};

const _maxDistinct = 50;

/// 데이터 항목의 경로 조각(폴더들 + 파일 이름).
List<String> _segments(DataInfo d) {
  final path = d.filePath?.trim() ?? '';
  String raw;
  if (parseFolderPath(path) != null || path.isEmpty) {
    raw = d.fileName; // 연결 폴더는 `폴더이름/상대경로`
  } else if (path.startsWith('http://') || path.startsWith('https://')) {
    raw = Uri.tryParse(path)?.path ?? d.fileName;
  } else {
    raw = path;
  }
  return raw.split(RegExp(r'[\\/]+')).where((s) => s.isNotEmpty).toList();
}

bool _usable(String name) => name.length >= 2 && name.length <= 40 && !_generic.contains(name.toLowerCase()) && !RegExp(r'^\d+$').hasMatch(name);

/// 파일 이름 앞쪽의 글자 부분(`cat_001.jpg` → cat, `Golden Retriever 3.png` → Golden Retriever).
String? _leadingWord(String fileName) {
  final dot = fileName.lastIndexOf('.');
  final stem = dot > 0 ? fileName.substring(0, dot) : fileName;
  final m = RegExp(r'^\p{L}+(?:[ \-]\p{L}+)*', unicode: true).firstMatch(stem);
  return m?.group(0);
}

List<ClassSuggestion> _rank(Map<String, int> counts) {
  final list = [for (final e in counts.entries) ClassSuggestion(e.key, e.value)];
  list.sort((a, b) => b.count != a.count ? b.count.compareTo(a.count) : a.name.compareTo(b.name));
  return list;
}

/// 대소문자만 다른 이름은 처음 본 표기로 합칩니다.
Map<String, int> _countBy(Iterable<String?> names) {
  final display = <String, String>{};
  final counts = <String, int>{};
  for (final n in names) {
    if (n == null || !_usable(n)) continue;
    final key = n.toLowerCase();
    final shown = display.putIfAbsent(key, () => n);
    counts.update(shown, (v) => v + 1, ifAbsent: () => 1);
  }
  return counts;
}

/// 클래스 후보. 찾지 못하면 null.
ClassSuggestions? suggestClasses(Iterable<DataInfo> infos, {int max = 20}) {
  final all = infos.toList();
  if (all.length < 2) return null;

  // 1) 바로 위 폴더 이름
  final parents = [
    for (final d in all)
      if (_segments(d) case final s when s.length >= 2) s[s.length - 2] else null,
  ];
  final byFolder = _countBy(parents);
  final covered = byFolder.values.fold<int>(0, (a, b) => a + b);
  if (byFolder.length >= 2 && byFolder.length <= _maxDistinct && covered * 2 >= all.length) {
    return ClassSuggestions(ClassSuggestionSource.folder, _rank(byFolder).take(max).toList());
  }

  // 2) 파일 이름 앞부분(두 번 이상 나온 것만)
  final byName = _countBy([for (final d in all) _segments(d).lastOrNull == null ? null : _leadingWord(_segments(d).last)])..removeWhere((_, n) => n < 2);
  final named = byName.values.fold<int>(0, (a, b) => a + b);
  if (byName.length >= 2 && byName.length <= _maxDistinct && named * 2 >= all.length) {
    return ClassSuggestions(ClassSuggestionSource.fileName, _rank(byName).take(max).toList());
  }
  return null;
}

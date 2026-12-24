import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/features/project/domain/class_suggest.dart';

DataInfo _f(String name, {String? path}) => DataInfo.create(fileName: name, filePath: path);

void main() {
  test('폴더 이름에서 찾기(연결 폴더·데스크톱 경로)', () {
    final found = suggestClasses([
      _f('pets/cat/1.png', path: 'folder://f1/cat/1.png'),
      _f('pets/cat/2.png', path: 'folder://f1/cat/2.png'),
      _f('pets/dog/3.png', path: 'folder://f1/dog/3.png'),
    ])!;
    expect(found.source, ClassSuggestionSource.folder);
    expect(found.names, ['cat', 'dog']);
    expect(found.items.first.count, 2);

    final desktop = suggestClasses([_f('a.png', path: '/data/train/Cat/a.png'), _f('b.png', path: r'C:\data\train\Dog\b.png')])!;
    expect(desktop.names, ['Cat', 'Dog']);
  });

  test('흔한 폴더 이름은 빼고, 폴더가 하나뿐이면 파일 이름으로', () {
    final found = suggestClasses([
      _f('images/cat_001.jpg', path: 'folder://f/cat_001.jpg'),
      _f('images/cat_002.jpg', path: 'folder://f/cat_002.jpg'),
      _f('images/dog-1.jpg', path: 'folder://f/dog-1.jpg'),
      _f('images/dog-2.jpg', path: 'folder://f/dog-2.jpg'),
      _f('images/고양이 3.png', path: 'folder://f/고양이 3.png'),
      _f('images/고양이 4.png', path: 'folder://f/고양이 4.png'),
    ])!;
    expect(found.source, ClassSuggestionSource.fileName);
    expect(found.names, ['cat', 'dog', '고양이']);
  });

  test('구분이 안 되는 이름(IMG_0001 등)·한 번만 나온 이름은 제안하지 않음', () {
    expect(suggestClasses([_f('IMG_0001.jpg'), _f('IMG_0002.jpg'), _f('IMG_0003.jpg')]), isNull);
    expect(suggestClasses([_f('apple.png'), _f('banana.png'), _f('cherry.png')]), isNull);
    expect(suggestClasses([_f('cat.png')]), isNull);
  });

  test('대소문자만 다른 이름은 합침, URL은 경로로', () {
    final found = suggestClasses([
      _f('1.png', path: 'https://x.com/set/Cat/1.png'),
      _f('2.png', path: 'https://x.com/set/cat/2.png'),
      _f('3.png', path: 'https://x.com/set/Dog/3.png'),
    ])!;
    expect(found.names, ['Cat', 'Dog']);
    expect(found.items.first.count, 2);
  });
}

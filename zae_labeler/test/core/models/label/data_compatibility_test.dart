// test/core/models/label/data_compatibility_test.dart
//
// 라벨링 종류별로 열 수 있는 데이터 형식.
import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/data/file_type.dart';
import 'package:zae_labeler/src/core/models/label/data_compatibility.dart';
import 'package:zae_labeler/src/core/models/label/label_types.dart';

DataInfo _d(String name, {String? path, String? mime}) => DataInfo(id: name, fileName: name, filePath: path, mimeType: mime);

void main() {
  test('그림 위에 표시하는 라벨링(키포인트·박스·폴리곤·영역)은 이미지만', () {
    for (final m in [
      LabelingMode.keypoint,
      LabelingMode.boundingBox,
      LabelingMode.polygon,
      LabelingMode.singleClassSegmentation,
      LabelingMode.multiClassSegmentation,
    ]) {
      expect(m.acceptedFileTypes, [FileType.image], reason: m.name);
      expect(m.accepts(_d('a.png')), isTrue);
      expect(m.accepts(_d('notes.md')), isFalse, reason: '${m.name}에 마크다운은 안 됨');
      expect(m.accepts(_d('a.txt')), isFalse);
      expect(m.accepts(_d('a.json')), isFalse);
      expect(m.accepts(_d('a.csv')), isFalse);
    }
  });

  test('텍스트 구간은 텍스트만, 시계열 구간은 CSV만, 분류는 모두', () {
    expect(LabelingMode.textSpan.accepts(_d('a.md')), isTrue);
    expect(LabelingMode.textSpan.accepts(_d('a.png')), isFalse);
    expect(LabelingMode.timeSeriesSpan.accepts(_d('a.csv')), isTrue);
    expect(LabelingMode.timeSeriesSpan.accepts(_d('a.txt')), isFalse);
    for (final name in ['a.png', 'a.md', 'a.json', 'a.csv']) {
      expect(LabelingMode.singleClassification.accepts(_d(name)), isTrue, reason: name);
      expect(LabelingMode.crossClassification.accepts(_d(name)), isTrue, reason: name);
    }
  });

  test('이름으로 모르면 MIME으로, 확장자 없는 웹 주소는 이미지 라벨링에서만 받음', () {
    expect(LabelingMode.keypoint.accepts(_d('photo', mime: 'image/jpeg')), isTrue);
    expect(LabelingMode.keypoint.accepts(_d('readme', mime: 'text/markdown')), isFalse);
    expect(LabelingMode.keypoint.accepts(_d('img', path: 'https://cdn.example.com/img')), isTrue);
    expect(LabelingMode.textSpan.accepts(_d('img', path: 'https://cdn.example.com/img')), isFalse);
    expect(LabelingMode.keypoint.accepts(_d('blob')), isFalse);
  });

  test('파일 선택 창 확장자', () {
    expect(LabelingMode.keypoint.acceptedExtensions, containsAll(['png', 'jpg', 'jpeg']));
    expect(LabelingMode.keypoint.acceptedExtensions, isNot(contains('md')));
    expect(LabelingMode.timeSeriesSpan.acceptedExtensions, contains('csv'));
  });
}

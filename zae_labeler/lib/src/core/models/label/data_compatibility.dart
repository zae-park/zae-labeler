// lib/src/core/models/label/data_compatibility.dart
//
// 라벨링 종류마다 쓸 수 있는 데이터 형식.
// 예: 키포인트·박스·폴리곤·영역 칠하기는 이미지 위에 표시하므로 이미지만, 시계열 구간은 CSV만 받습니다.

import '../data/data_info.dart';
import '../data/file_type.dart';
import 'label_taxonomy.dart';
import 'label_types.dart';

/// 형식별 확장자(파일 선택 창 거름망·안내 문구용)
const Map<FileType, List<String>> kExtensionsByType = {
  FileType.image: ['png', 'jpg', 'jpeg', 'webp', 'bmp', 'gif', 'avif', 'tif', 'tiff'],
  FileType.text: ['txt', 'md'],
  FileType.object: ['json'],
  FileType.series: ['csv', 'tsv', 'jsonl', 'ndjson'],
};

/// 화면에 보여 줄 확장자: 같은 형식의 다른 이름(JPEG·TIF·NDJSON)은 빼서 짧게.
List<String> displayExtensionsOf(FileType t) => [
  for (final e in kExtensionsByType[t] ?? const <String>[])
    if (!const {'jpeg', 'tif', 'ndjson'}.contains(e)) e.toUpperCase(),
];

extension LabelingModeData on LabelingMode {
  /// 이 라벨링에서 열 수 있는 데이터 형식(앞쪽이 주 형식)
  List<FileType> get acceptedFileTypes => switch (taxonomy.kind) {
    LabelKind.item || LabelKind.pair => const [FileType.image, FileType.text, FileType.object, FileType.series],
    LabelKind.mask || LabelKind.box || LabelKind.polygon || LabelKind.point => const [FileType.image],
    LabelKind.textSpan => const [FileType.text],
    LabelKind.timeSpan => const [FileType.series],
  };

  bool acceptsFileType(FileType t) => acceptedFileTypes.contains(t);

  /// 파일 선택 창에 넘길 확장자
  List<String> get acceptedExtensions => [for (final t in acceptedFileTypes) ...?kExtensionsByType[t]];

  /// 데이터 하나를 이 라벨링에서 쓸 수 있는지.
  /// 형식을 알 수 없는 웹 주소(확장자 없는 이미지 CDN 등)는 이미지를 받는 라벨링에서만 이미지로 보고 받습니다.
  bool accepts(DataInfo d) {
    final t = dataFileTypeOf(d);
    if (t != FileType.unsupported) return acceptsFileType(t);
    final path = d.filePath ?? '';
    final isUrl = path.startsWith('http://') || path.startsWith('https://');
    return isUrl && acceptsFileType(FileType.image);
  }
}

/// 데이터의 형식: 파일 이름이 우선이고, 모르면 MIME으로 판단합니다.
FileType dataFileTypeOf(DataInfo d) {
  final byName = FileTypeX.fromFilename(d.fileName);
  if (byName != FileType.unsupported) return byName;
  final mime = d.mimeType;
  return mime == null ? FileType.unsupported : FileTypeX.fromMime(mime);
}

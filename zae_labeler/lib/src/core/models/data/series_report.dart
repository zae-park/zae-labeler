/// CSV·TSV를 시계열로 읽으며 알게 된 형식 정보.
/// 값이 조용히 버려지거나 열이 섞이지 않도록, 문제가 있으면 화면에 알려 줍니다.
class SeriesReport {
  /// 데이터 줄 수(머리줄 제외, 빈 줄 제외).
  final int rows;

  /// 한 줄의 칸 수(가장 흔한 값).
  final int columns;

  /// 값을 가져온 열(0부터). 한 줄짜리 파일처럼 줄 전체를 쓰면 null.
  final int? usedColumn;

  /// 가져온 열의 이름(머리줄이 있을 때).
  final String? usedColumnName;

  /// 시간·번호 열로 보여 건너뛴 열(0부터).
  final int? skippedIndexColumn;

  /// 첫 줄을 머리줄로 보고 건너뛰었는지.
  final bool header;

  /// 가져온 열에서 비어 있거나 숫자가 아니어서 건너뛴 칸 수.
  final int skippedCells;

  /// 칸 수가 다른 줄 수.
  final int raggedRows;

  const SeriesReport({
    required this.rows,
    required this.columns,
    this.usedColumn,
    this.usedColumnName,
    this.skippedIndexColumn,
    this.header = false,
    this.skippedCells = 0,
    this.raggedRows = 0,
  });

  /// 사용자에게 알릴 만한 점이 있는지(머리줄 하나만 건너뛴 것은 정상).
  bool get hasNotice => columns > 1 && usedColumn != null || skippedCells > 0 || raggedRows > 0;
}

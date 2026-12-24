import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/project/domain/project_search.dart';

void main() {
  const p = Project(
    id: 'p',
    name: 'Pets',
    mode: LabelingMode.singleClassification,
    classes: ['cat'],
    dataInfos: [
      DataInfo(id: 'd1', fileName: 'a.png'),
      DataInfo(id: 'd2', fileName: 'b.png'),
    ],
    review: ProjectReview({
      'd1': ReviewMark(ReviewStatus.needsFix, '꼬리가 잘림'),
      'd2': ReviewMark(ReviewStatus.aiSuggested, 'Claude'),
      'pair-x': ReviewMark(ReviewStatus.needsFix, '꼬리 확인'),
    }),
  );

  test('검수 메모·AI 제안 에이전트 이름으로 찾고, 항목 이름과 함께 돌려준다', () {
    final m = matchProject(p, '꼬리')!;
    expect(m.name, isFalse);
    expect(m.noteCount, 2);
    expect(m.notes, contains(('a.png', '꼬리가 잘림')));
    expect(m.notes, contains(('pair-x', '꼬리 확인')));
    expect(matchProject(p, 'claude')!.notes.single, ('b.png', 'Claude'));
    expect(matchProject(p, 'zebra'), isNull);
  });
}

// test/core/modes/label_mode_spec_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/core/logic/label_validator.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/core/modes/label_mode_spec.dart';

final _t = DateTime(2026, 1, 1);

Project _p(LabelingMode mode, List<String> classes) => Project(id: 'p', name: 'p', mode: mode, classes: classes);

void main() {
  group('모든 종류', () {
    for (final mode in LabelingMode.values) {
      test('${mode.name}: 빈 라벨 만들기·저장 형식 왕복·상태', () {
        final spec = mode.spec;
        expect(spec.mode, mode);
        final empty = spec.createEmpty('d0', at: _t);
        expect(empty.runtimeType, spec.modelType);
        expect(empty.mode, mode);
        expect(empty.isLabeled, isFalse);
        expect(LabelValidator.getStatus(_p(mode, const ['a']), empty), LabelStatus.incomplete);
        expect(spec.classCounts(empty), isEmpty);

        final back = spec.fromPayload(dataId: 'd0', labeledAt: _t, payload: empty.toPayloadJson());
        expect(back.runtimeType, spec.modelType);
        expect(back.dataId, 'd0');
      });
    }
  });

  test('시계열 구간: 채운 라벨은 완료, 지운 클래스가 남으면 경고 (이전에는 늘 경고로 나왔음)', () {
    final p = _p(LabelingMode.timeSeriesSpan, const ['normal', 'anomaly']);
    final ok = TimeSpanLabelModel(
      dataId: 'd',
      labeledAt: _t,
      label: const [TimeSpan(start: 0, end: 10, classLabel: 'anomaly')],
    );
    final stale = TimeSpanLabelModel(
      dataId: 'd',
      labeledAt: _t,
      label: const [TimeSpan(start: 0, end: 10, classLabel: 'gone')],
    );
    expect(LabelValidator.getStatus(p, ok), LabelStatus.complete);
    expect(LabelValidator.getStatus(p, stale), LabelStatus.warning);
    expect(ok.spec.classCounts(ok), {'anomaly': 1});
  });

  test('다른 종류의 라벨은 유효하지 않고 개수도 없음', () {
    final box = BoundingBoxLabelModel(
      dataId: 'd',
      labeledAt: _t,
      label: const [BoundingBox(x: 0, y: 0, w: .1, h: .1, classLabel: 'car')],
    );
    final p = _p(LabelingMode.boundingBox, const ['car']);
    expect(LabelingMode.boundingBox.spec.isValid(box, p), isTrue);
    expect(LabelingMode.polygon.spec.isValid(box, p), isFalse);
    expect(LabelingMode.polygon.spec.classCounts(box), isEmpty);
    expect(box.spec.classCounts(box), {'car': 1});
  });

  test('분류: 프로젝트 클래스에 없으면 경고', () {
    final p = _p(LabelingMode.multiClassification, const ['a', 'b']);
    expect(LabelValidator.getStatus(p, MultiClassificationLabelModel(dataId: 'd', labeledAt: _t, label: const {'a', 'b'})), LabelStatus.complete);
    expect(LabelValidator.getStatus(p, MultiClassificationLabelModel(dataId: 'd', labeledAt: _t, label: const {'a', 'z'})), LabelStatus.warning);
  });

  test('개수 단위: 상자·폴리곤·칸만 항목 안에서 여러 개를 셈', () {
    expect(
      {
        for (final m in LabelingMode.values)
          if (m.spec.countUnit != LabelCountUnit.item) m,
      },
      {LabelingMode.boundingBox, LabelingMode.polygon, LabelingMode.singleClassSegmentation, LabelingMode.multiClassSegmentation},
    );
  });
}

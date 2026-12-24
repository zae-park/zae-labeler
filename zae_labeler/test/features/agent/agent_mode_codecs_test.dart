// test/features/agent/agent_mode_codecs_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/agent/logic/agent_mode_codecs.dart';
import 'package:zae_labeler/src/features/agent/logic/label_codec.dart';

void main() {
  test('모든 종류에 형식 설명이 있고, 세그멘테이션만 받지 않음', () {
    for (final m in LabelingMode.values) {
      expect(agentCodecOf(m).format, isNotEmpty);
      expect(agentSupportsMode(m), m != LabelingMode.singleClassSegmentation && m != LabelingMode.multiClassSegmentation, reason: m.name);
    }
  });

  test('시계열 구간: 받은 라벨을 그대로 다시 보여 줌 (이전에는 에이전트에게 빈 값)', () {
    final p = Project(
      id: 'p',
      name: 'p',
      mode: LabelingMode.timeSeriesSpan,
      classes: const ['normal', 'anomaly'],
      dataInfos: [DataInfo(id: 'd1', fileName: 'a.csv')],
    );
    final m = LabelCodec(p).build('d1', {
      'spans': [
        {'class': 'anomaly', 'start': 3, 'end': 9},
      ],
    });
    expect(LabelCodec.toAgent(m), {
      'spans': [
        {'start': 3, 'end': 9, 'class': 'anomaly'},
      ],
    });
  });

  test('다른 종류의 라벨은 변환하지 않음', () {
    final box = BoundingBoxLabelModel(
      dataId: 'd',
      labeledAt: DateTime(2026),
      label: const [BoundingBox(classLabel: 'c', x: 0, y: 0, w: .1, h: .1)],
    );
    expect(agentCodecOf(LabelingMode.polygon).encodeAny(box), isNull);
    expect(LabelCodec.toAgent(box), isNotNull);
  });
}

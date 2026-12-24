// test/core/models/label/legacy_compat_test.dart
//
// 하위 호환: v1.11.0(운영 배포본)이 저장한 라벨·프로젝트 JSON을 지금 코드가 그대로 읽고,
// 다시 쓸 때 바이트 단위로 같은 JSON을 만드는지(텍소노미·태그·검수자 기록이 기존 데이터를 바꾸지 않는지) 확인합니다.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/core/models/project/project_model.dart';
import 'package:zae_labeler/src/features/review/domain/project_stats.dart';

import '../../../fixtures/legacy_labels_v1_11.dart';

void main() {
  final fixture = jsonDecode(legacyLabelsV111) as Map<String, dynamic>;
  final labels = (fixture['labels'] as Map).cast<String, dynamic>();

  test('v1.11의 모든 모드가 들어 있음', () {
    expect(labels.keys.toSet(), {
      for (final m in LabelingMode.values)
        if (m != LabelingMode.timeSeriesSpan) m.name,
    });
  });

  for (final e in labels.entries) {
    test('라벨 ${e.key}: 읽고 다시 쓰면 같은 JSON, 라벨 있음', () {
      final mode = LabelingMode.values.byName(e.key);
      final raw = Map<String, dynamic>.from(e.value as Map);
      final m = LabelModelConverter.fromJson(mode, raw);
      expect(m.mode, mode);
      expect(m.isLabeled, isTrue);
      expect(jsonEncode(m.toPayloadJson()), jsonEncode(raw['label_data']));
      expect(classCountsOf(m), isNotEmpty);
    });
  }

  test('프로젝트: 태그·검수자 없이 읽고, 다시 쓰면 같은 JSON', () {
    final raw = Map<String, dynamic>.from(fixture['project'] as Map);
    final p = Project.fromJson(raw);
    expect(p.tags, isEmpty);
    expect(p.review.reviewers, isEmpty);
    expect(p.review.marks.length, 3);
    expect(jsonEncode(p.toJson(includeLabels: false)), jsonEncode(raw));
  });

  test('예전 앱이 모르는 새 모드는 단일 분류로 열림(앱이 멈추지 않음)', () {
    final p = Project.fromJson({'id': 'x', 'name': 'X', 'mode': 'someFutureMode', 'classes': <String>[]});
    expect(p.mode, LabelingMode.singleClassification);
  });
}

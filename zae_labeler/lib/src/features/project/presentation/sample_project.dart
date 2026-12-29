// lib/src/features/project/presentation/sample_project.dart
//
// 처음 온 사용자가 자기 데이터 없이 바로 써 보는 예제 프로젝트: 도형 이미지 9장 + 분류 클래스 3개.
// 이미지는 앱이 그 자리에서 그립니다(저장소에 그림 파일을 넣지 않음). 다른 프로젝트처럼 기기에 보관됩니다.
import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/models/data/data_info.dart';
import '../../../core/models/label/label_model.dart';
import '../../../core/models/project/project_model.dart';

const _size = 240;

/// 도형 하나를 그린 PNG. [shape]: 0 동그라미, 1 네모, 2 세모.
Future<List<int>> _shapePng(int shape, Random r) async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  final bg = HSLColor.fromAHSL(1, r.nextDouble() * 360, 0.45, 0.88).toColor();
  final fg = HSLColor.fromAHSL(1, r.nextDouble() * 360, 0.6, 0.45).toColor();
  c.drawRect(const Rect.fromLTWH(0, 0, _size + 0.0, _size + 0.0), Paint()..color = bg);
  final s = 70 + r.nextDouble() * 60;
  final cx = s / 2 + 20 + r.nextDouble() * (_size - s - 40);
  final cy = s / 2 + 20 + r.nextDouble() * (_size - s - 40);
  final paint = Paint()..color = fg;
  switch (shape) {
    case 0:
      c.drawCircle(Offset(cx, cy), s / 2, paint);
    case 1:
      c.drawRect(Rect.fromCenter(center: Offset(cx, cy), width: s, height: s), paint);
    default:
      c.drawPath(
        Path()
          ..moveTo(cx, cy - s / 2)
          ..lineTo(cx + s / 2, cy + s / 2)
          ..lineTo(cx - s / 2, cy + s / 2)
          ..close(),
        paint,
      );
  }
  final img = await rec.endRecording().toImage(_size, _size);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  return data!.buffer.asUint8List();
}

/// 예제 프로젝트를 만듭니다(저장은 부르는 쪽에서).
Future<Project> buildSampleProject(AppLocalizations l, {int seed = 7}) async {
  final r = Random(seed);
  final order = [for (var i = 0; i < 9; i++) i % 3]..shuffle(r);
  final infos = <DataInfo>[];
  for (var i = 0; i < order.length; i++) {
    final png = await _shapePng(order[i], r);
    infos.add(DataInfo.create(fileName: 'shape_${i + 1}.png', mimeType: 'image/png', base64Content: 'data:image/png;base64,${base64Encode(png)}'));
  }
  return Project(
    id: const Uuid().v4(),
    name: l.sample_name,
    mode: LabelingMode.singleClassification,
    classes: [l.sample_circle, l.sample_square, l.sample_triangle],
    dataInfos: infos,
  );
}

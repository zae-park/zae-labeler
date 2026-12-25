// test/features/label/widgets/label_thumbnail_test.dart
import 'dart:convert';
import 'dart:ui' show PictureRecorder;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import 'package:zae_labeler/src/core/models/data/data_info.dart';
import 'package:zae_labeler/src/core/models/label/label_model.dart';
import 'package:zae_labeler/src/features/label/label.dart';
import 'package:zae_labeler/src/infra/infra_providers.dart';

import '../../../support/in_memory_storage_helper.dart';

void main() {
  final png = base64Encode(img.encodePng(img.Image(width: 40, height: 20)));
  final info = DataInfo(id: 'd0', fileName: 'a.png', base64Content: 'data:image/png;base64,$png');
  final box = BoundingBoxLabelModel(
    dataId: 'd0',
    labeledAt: DateTime(2026),
    label: const [BoundingBox(classLabel: 'car', x: 0.1, y: 0.1, w: 0.5, h: 0.5)],
  );

  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    ProviderScope(
      overrides: [storageHelperProvider.overrideWithValue(InMemoryStorageHelper())],
      child: MaterialApp(
        home: Scaffold(body: Center(child: child)),
      ),
    ),
  );

  testWidgets('이미지 썸네일 위에 라벨을 겹쳐 그린다', (tester) async {
    await pump(tester, LabelThumbnail(info: info, label: box, classes: const ['car'], size: 64));
    // 썸네일은 실제 이미지 디코더로 만들므로 비동기로 기다립니다.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is LabelOverlayPainter), findsOneWidget);
  });

  testWidgets('이미지가 아닌 항목은 종류 아이콘', (tester) async {
    await pump(
      tester,
      const LabelThumbnail(
        info: DataInfo(id: 't', fileName: 'a.csv'),
        size: 48,
      ),
    );
    expect(find.byIcon(Icons.show_chart_rounded), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  test('겹침 그림: 상자·다각형·키포인트·칠한 영역 모두 예외 없이 그린다', () {
    final labels = <LabelModel>[
      box,
      PolygonLabelModel(
        dataId: 'd0',
        labeledAt: DateTime(2026),
        label: const [
          PolygonShape(classLabel: 'car', points: [NormPoint(0, 0), NormPoint(1, 0), NormPoint(0, 1)]),
        ],
      ),
      KeypointLabelModel(
        dataId: 'd0',
        labeledAt: DateTime(2026),
        label: const [
          KeypointInstance([Keypoint(name: 'a', x: 0.5, y: 0.5)]),
        ],
      ),
      SingleClassSegmentationLabelModel(
        dataId: 'd0',
        labeledAt: DateTime(2026),
        label: SegmentationData(
          segments: {
            'car': Segment(indices: {(1, 1), (2, 2)}, classLabel: 'car'),
          },
        ),
      ),
    ];
    for (final l in labels) {
      final rec = PictureRecorder();
      LabelOverlayPainter(l, const ['car']).paint(Canvas(rec), const Size(64, 48));
      rec.endRecording().dispose();
    }
  });
}

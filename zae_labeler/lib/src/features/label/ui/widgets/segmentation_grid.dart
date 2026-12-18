// lib/src/features/label/ui/widgets/segmentation_grid.dart
import 'package:material_ui/material_ui.dart';

import '../../view_models/segmentation_labeling_view_model.dart';

/// 클래스 인덱스별 표시 색상 (index 0부터).
const List<Color> segmentationPalette = [
  Colors.red,
  Colors.blue,
  Colors.green,
  Colors.orange,
  Colors.purple,
  Colors.teal,
  Colors.pink,
  Colors.amber,
  Colors.indigo,
  Colors.brown,
];

Color segmentationColorFor(int classIndex) => segmentationPalette[classIndex % segmentationPalette.length];

/// 픽셀 마스크 그리드 오버레이.
/// - 주어진 영역 **전체**를 gridSize×gridSize 칸으로 나눕니다(칸은 직사각형일 수 있음).
///   이미지 위에 쓸 때는 이미지가 그려진 영역과 같은 크기로 배치해야 라벨이 이미지 좌표와 맞습니다.
/// - 드래그 동안 셀을 stroke에 모으고(즉시 표시), 손을 떼면 VM이 한 번 저장합니다.
/// - 마우스 위치에 원형 브러시 미리보기를 그립니다.
class SegmentationGrid extends StatefulWidget {
  final SegmentationLabelingViewModel viewModel;

  const SegmentationGrid({super.key, required this.viewModel});

  @override
  State<SegmentationGrid> createState() => _SegmentationGridState();
}

class _SegmentationGridState extends State<SegmentationGrid> {
  Offset? _hover;

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final n = vm.gridSize;
        final cell = Size(size.width / n, size.height / n);

        void paintAt(Offset p) => vm.paintTo((p.dx / cell.width).floor(), (p.dy / cell.height).floor());

        return SizedBox.fromSize(
          size: size,
          child: MouseRegion(
            cursor: SystemMouseCursors.precise,
            onHover: (e) => setState(() => _hover = e.localPosition),
            onExit: (_) => setState(() => _hover = null),
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) {
                vm.beginStroke();
                paintAt(e.localPosition);
              },
              onPointerMove: (e) {
                _hover = e.localPosition;
                paintAt(e.localPosition);
              },
              onPointerUp: (_) => vm.endStroke(),
              onPointerCancel: (_) => vm.endStroke(),
              child: CustomPaint(
                painter: _GridPainter(
                  labelGrid: vm.labelGrid,
                  pendingStroke: vm.pendingStroke,
                  pendingColor: vm.isErasing ? Colors.white : _selectedColor(vm),
                  cell: cell,
                  opacity: vm.maskOpacity,
                  showLines: n <= 64,
                  brush: _hover == null ? null : (_hover!, vm.brushSize * cell.width / 2, vm.isErasing),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Color _selectedColor(SegmentationLabelingViewModel vm) {
    final idx = vm.selectedClass == null ? -1 : vm.project.classes.indexOf(vm.selectedClass!);
    return idx < 0 ? Colors.grey : segmentationColorFor(idx);
  }
}

class _GridPainter extends CustomPainter {
  final List<List<int>> labelGrid;
  final Set<(int, int)> pendingStroke;
  final Color pendingColor;
  final Size cell;
  final double opacity;
  final bool showLines;

  /// 브러시 미리보기: (중심, 반지름, 지우개 여부)
  final (Offset, double, bool)? brush;

  _GridPainter({
    required this.labelGrid,
    required this.pendingStroke,
    required this.pendingColor,
    required this.cell,
    required this.opacity,
    required this.showLines,
    this.brush,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    // 같은 값이 이어지는 가로 구간을 한 사각형으로 그립니다(고해상도에서도 가볍게).
    for (int y = 0; y < labelGrid.length; y++) {
      final row = labelGrid[y];
      var x = 0;
      while (x < row.length) {
        final v = row[x];
        var end = x + 1;
        while (end < row.length && row[end] == v) {
          end++;
        }
        if (v != SegmentationLabelingViewModel.emptyCell) {
          final base = v == SegmentationLabelingViewModel.unknownClassCell ? Colors.grey : segmentationColorFor(v - 1);
          fill.color = base.withValues(alpha: opacity);
          canvas.drawRect(Rect.fromLTRB(x * cell.width, y * cell.height, end * cell.width, (y + 1) * cell.height), fill);
        }
        x = end;
      }
    }

    fill.color = pendingColor.withValues(alpha: (opacity + 0.2).clamp(0.0, 1.0));
    for (final (x, y) in pendingStroke) {
      canvas.drawRect(Rect.fromLTWH(x * cell.width, y * cell.height, cell.width, cell.height), fill);
    }

    if (showLines) {
      final border = Paint()
        ..style = PaintingStyle.stroke
        ..color = Colors.grey.withValues(alpha: 0.3)
        ..strokeWidth = 0.5;
      for (int i = 0; i <= labelGrid.length; i++) {
        canvas.drawLine(Offset(0, i * cell.height), Offset(size.width, i * cell.height), border);
        canvas.drawLine(Offset(i * cell.width, 0), Offset(i * cell.width, size.height), border);
      }
    }

    if (brush case (final center, final radius, final erasing)) {
      final r = radius < 2 ? 2.0 : radius;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Colors.black.withValues(alpha: 0.45),
      );
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = erasing ? Colors.white : pendingColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter old) =>
      old.labelGrid != labelGrid ||
      old.pendingStroke.length != pendingStroke.length ||
      old.pendingColor != pendingColor ||
      old.cell != cell ||
      old.opacity != opacity ||
      old.showLines != showLines ||
      old.brush != brush;
}

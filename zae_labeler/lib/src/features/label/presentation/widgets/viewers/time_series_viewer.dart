// lib/src/features/label/presentation/widgets/viewers/time_series_viewer.dart
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

class TimeSeriesChart extends StatelessWidget {
  final List<double> data;

  const TimeSeriesChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final axisText = TextStyle(color: scheme.onSurfaceVariant, fontSize: 10);
    double minY = data.reduce((a, b) => a < b ? a : b);
    double maxY = data.reduce((a, b) => a > b ? a : b);
    double margin = (maxY - minY) * 0.1; // y축 마진 10%

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0), // 하단 눈금이 잘리지 않도록 패딩 추가
      child: LineChart(
        LineChartData(
          minY: minY - margin,
          maxY: maxY + margin,
          gridData: FlGridData(
            show: true,
            // drawVerticalLine: false, // 수직 Grid Line 비활성화
            getDrawingHorizontalLine: (value) {
              if (value == 0) {
                return FlLine(color: scheme.outline, strokeWidth: 1.5);
              }
              return FlLine(color: scheme.outlineVariant, strokeWidth: 0.8, dashArray: [5, 5]);
            },
          ),
          titlesData: FlTitlesData(
            show: true,
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: (maxY + margin - (minY - margin)) / 10, // 적절한 간격 설정
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(value.toStringAsFixed(1), style: axisText),
                ),
              ),
            ),
            rightTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                interval: (maxY + margin - (minY - margin)) / 5, // 적절한 간격 설정
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(value.toStringAsFixed(1), style: axisText),
                ),
              ),
            ),
          ),
          borderData: FlBorderData(show: true, border: Border.all(color: scheme.outlineVariant)),
          lineBarsData: [
            LineChartBarData(
              spots: generateSpots(data),
              isCurved: false, // 곡선 대신 직선으로 표시
              color: scheme.primary,
              barWidth: 2,
              belowBarData: BarAreaData(show: false),
            ),
          ],
        ),
      ),
    );
  }

  /// 그릴 점 수 한도. 넘으면 구간마다 최소·최대만 남겨 모양을 지키며 줄입니다.
  static const int maxSpots = 4000;

  // 시계열 데이터를 FlSpot 리스트로 변환(큰 파일은 줄여서)
  List<FlSpot> generateSpots(List<double> data) {
    final n = data.length;
    if (n <= maxSpots) return [for (var i = 0; i < n; i++) FlSpot(i.toDouble(), data[i])];
    final buckets = maxSpots ~/ 2;
    final spots = <FlSpot>[];
    for (var b = 0; b < buckets; b++) {
      final from = b * n ~/ buckets, to = (b + 1) * n ~/ buckets;
      var lo = from, hi = from;
      for (var i = from + 1; i < to; i++) {
        if (data[i] < data[lo]) lo = i;
        if (data[i] > data[hi]) hi = i;
      }
      final (a, c) = lo <= hi ? (lo, hi) : (hi, lo);
      spots.add(FlSpot(a.toDouble(), data[a]));
      if (c != a) spots.add(FlSpot(c.toDouble(), data[c]));
    }
    return spots;
  }
}

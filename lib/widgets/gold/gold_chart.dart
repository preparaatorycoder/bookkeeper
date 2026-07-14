import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import 'package:bookkeeper/core/theme/app_colors.dart';
import 'package:bookkeeper/providers/gold_provider.dart';

class GoldPriceChart extends StatelessWidget {
  final List<GoldPricePoint> data;
  final String selectedPeriod;
  final ValueChanged<String> onPeriodChanged;
  final double chartHeight;
  final double scale;

  const GoldPriceChart({
    super.key,
    required this.data,
    required this.selectedPeriod,
    required this.onPeriodChanged,
    this.chartHeight = 180,
    this.scale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    if (data.length < 2) {
      return SizedBox(
        height: chartHeight,
        child: const Center(
          child: Text('暂无走势数据', style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    final spots = <FlSpot>[];
    for (int i = 0; i < data.length; i++) {
      spots.add(FlSpot(i.toDouble(), data[i].price / 100.0));
    }

    final minY = spots.map((s) => s.y).reduce((a, b) => a < b ? a : b) - 1;
    final maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b) + 1;

    final labelFontSize = (10 * scale).clamp(9.0, 12.0);
    final chipFontSize = (12 * scale).clamp(11.0, 13.0);
    final chipHPad = (16 * scale).clamp(12.0, 18.0);

    return Column(
      children: [
        SizedBox(
          height: chartHeight,
          child: LineChart(
            LineChartData(
              minY: minY,
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: (maxY - minY) / 3,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: Colors.grey.withValues(alpha: 0.15),
                  strokeWidth: 1,
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: (22 * scale).clamp(18.0, 24.0),
                    interval: (data.length / 4).ceilToDouble(),
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= data.length) {
                        return const SizedBox.shrink();
                      }
                      final date = data[idx].date;
                      final label = '${date.month}/${date.day}';
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: labelFontSize,
                            color: AppColors.textHint,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: (48 * scale).clamp(40.0, 56.0),
                    interval: (maxY - minY) / 3,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        '${value.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: labelFontSize,
                          color: AppColors.textHint,
                        ),
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  curveSmoothness: 0.3,
                  color: AppColors.primary,
                  barWidth: 2,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color: AppColors.primary.withValues(alpha: 0.1),
                  ),
                ),
              ],
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (spots) {
                    return spots.map((spot) {
                      final idx = spot.x.toInt();
                      final date = idx >= 0 && idx < data.length
                          ? data[idx].date
                          : null;
                      return LineTooltipItem(
                        '${date != null ? '${date.month}/${date.day} ' : ''}'
                        '¥${spot.y.toStringAsFixed(2)}',
                        TextStyle(
                          color: Colors.white,
                          fontSize: chipFontSize,
                        ),
                      );
                    }).toList();
                  },
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: (8 * scale).clamp(6.0, 10.0)),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildChip('30天', '30d', chipFontSize, chipHPad),
            SizedBox(width: (8 * scale).clamp(6.0, 10.0)),
            _buildChip('1年', '1y', chipFontSize, chipHPad),
            SizedBox(width: (8 * scale).clamp(6.0, 10.0)),
            _buildChip('5年', '5y', chipFontSize, chipHPad),
          ],
        ),
      ],
    );
  }

  Widget _buildChip(String label, String period, double fontSize, double hPad) {
    final isSelected = selectedPeriod == period;
    return GestureDetector(
      onTap: () => onPeriodChanged(period),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.grey[300]!,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/wb_card.dart';
import '../../../../core/widgets/wb_empty_state.dart';
import '../../domain/analytics_summary.dart';

/// Interactive daily spending trend line chart powered by `fl_chart`.
class SpendingTrendsChart extends StatelessWidget {
  const SpendingTrendsChart({
    super.key,
    required this.points,
    required this.currencySymbol,
    required this.locale,
  });

  final List<DailySpendingPoint> points;
  final String currencySymbol;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final lineColor = isDark ? AppColors.softMint : AppColors.forestGreen;
    final maxPaise = points.fold<int>(
      0,
      (maxVal, point) => math.max(maxVal, point.totalPaise),
    );
    final maxY = maxPaise > 0 ? maxPaise * 1.2 : 10000.0;

    return WbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Spending Trend', style: theme.textTheme.titleLarge),
              ),
              if (points.isNotEmpty)
                Text(
                  '${points.length} active ${points.length == 1 ? 'day' : 'days'}',
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (points.isEmpty)
            const WbEmptyState(
              icon: Icons.show_chart_rounded,
              title: 'No trend data for filter',
              subtitle: 'Adjust filters or add expenses to view daily trends.',
            )
          else
            SizedBox(
              height: 205,
              child: LineChart(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                LineChartData(
                  minY: 0,
                  maxY: maxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: maxY / 4,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: theme.colorScheme.outline.withValues(alpha: 0.7),
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      tooltipBorderRadius: BorderRadius.circular(12),
                      getTooltipColor: (_) => AppColors.forestGreen,
                      getTooltipItems: (spots) {
                        return spots.map((spot) {
                          final idx = spot.x.toInt();
                          if (idx < 0 || idx >= points.length) return null;
                          final pt = points[idx];
                          final dateText = DateFormat('d MMM').format(pt.date);
                          final amtText = CurrencyFormatter.formatPaise(
                            pt.totalPaise,
                            symbol: currencySymbol,
                            locale: locale,
                          );
                          return LineTooltipItem(
                            '$dateText\n$amtText',
                            const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 48,
                        interval: maxY / 4,
                        getTitlesWidget: (value, meta) {
                          if (value <= 0) {
                            return Text(
                              '${currencySymbol}0',
                              style: theme.textTheme.labelSmall,
                            );
                          }
                          return Text(
                            CurrencyFormatter.formatCompactPaise(
                              value.round(),
                              symbol: currencySymbol,
                            ),
                            style: theme.textTheme.labelSmall,
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        interval:
                            math.max(1, (points.length / 4).ceilToDouble()),
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= points.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              DateFormat('d MMM').format(points[idx].date),
                              style: theme.textTheme.labelSmall,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      isCurved: points.length > 2,
                      preventCurveOverShooting: true,
                      color: lineColor,
                      barWidth: 3,
                      dotData: FlDotData(show: points.length <= 15),
                      belowBarData: BarAreaData(
                        show: true,
                        color: (isDark
                                ? AppColors.forestGreen
                                : AppColors.softMint)
                            .withValues(alpha: 0.55),
                      ),
                      spots: List.generate(
                        points.length,
                        (i) => FlSpot(
                          i.toDouble(),
                          points[i].totalPaise.toDouble(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

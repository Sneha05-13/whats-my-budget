import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/wb_card.dart';
import '../../../../core/widgets/wb_empty_state.dart';
import '../../../../shared/models/monthly_spending.dart';

/// 6-month spending bar chart powered by `fl_chart`.
class MonthlyBarChartCard extends StatelessWidget {
  const MonthlyBarChartCard({
    super.key,
    required this.monthlyData,
    required this.currencySymbol,
    required this.locale,
    this.title = 'Monthly Spending',
  });

  final List<MonthlySpending> monthlyData;
  final String currencySymbol;
  final String locale;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasAnySpending = monthlyData.any((m) => m.totalPaise > 0);
    final maxPaise = monthlyData.fold<int>(
      0,
      (maxVal, item) => math.max(maxVal, item.totalPaise),
    );
    final maxY = maxPaise > 0 ? (maxPaise * 1.2) : 10000.0;

    return WbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title, style: theme.textTheme.titleLarge),
              ),
              if (hasAnySpending)
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.forestGreen,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text('Selected', style: theme.textTheme.labelSmall),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (!hasAnySpending)
            const WbEmptyState(
              icon: Icons.bar_chart_rounded,
              title: 'No monthly history yet',
              subtitle:
                  'Your 6-month comparison will appear as you track expenses.',
            )
          else
            SizedBox(
              height: 210,
              child: BarChart(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                BarChartData(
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
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      tooltipBorderRadius: BorderRadius.circular(12),
                      getTooltipColor: (_) => AppColors.forestGreen,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final item = monthlyData[group.x];
                        final amount = CurrencyFormatter.formatPaise(
                          item.totalPaise,
                          symbol: currencySymbol,
                          locale: locale,
                        );
                        return BarTooltipItem(
                          '${AppDateUtils.formatShortMonth(item.monthStart)}\n$amount',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        );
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
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= monthlyData.length) {
                            return const SizedBox.shrink();
                          }
                          final isLatest = index == monthlyData.length - 1;
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              AppDateUtils.formatShortMonth(
                                monthlyData[index].monthStart,
                              ),
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight:
                                    isLatest ? FontWeight.w700 : FontWeight.w500,
                                color: isLatest
                                    ? theme.colorScheme.primary
                                    : null,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List.generate(monthlyData.length, (index) {
                    final item = monthlyData[index];
                    final isLatest = index == monthlyData.length - 1;
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: item.totalPaise.toDouble(),
                          width: 22,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                          color: isLatest
                              ? (isDark
                                  ? AppColors.softMint
                                  : AppColors.forestGreen)
                              : AppColors.softAmber.withValues(alpha: 0.85),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: maxY,
                            color: isDark
                                ? AppColors.darkSurfaceElevated
                                : AppColors.warmCream,
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

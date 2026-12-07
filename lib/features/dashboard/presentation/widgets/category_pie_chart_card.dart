import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/wb_card.dart';
import '../../../../core/widgets/wb_empty_state.dart';
import '../../../../shared/models/category_spending.dart';

/// Interactive category-wise donut pie chart with center summary readout.
class CategoryPieChartCard extends StatefulWidget {
  const CategoryPieChartCard({
    super.key,
    required this.breakdown,
    required this.currencySymbol,
    required this.locale,
    this.title = 'Spending by Category',
  });

  final List<CategorySpending> breakdown;
  final String currencySymbol;
  final String locale;
  final String title;

  @override
  State<CategoryPieChartCard> createState() => _CategoryPieChartCardState();
}

class _CategoryPieChartCardState extends State<CategoryPieChartCard> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalPaise = widget.breakdown.fold<int>(
      0,
      (sum, item) => sum + item.totalPaise,
    );
    final hasTouched =
        _touchedIndex >= 0 && _touchedIndex < widget.breakdown.length;
    final focusedItem = hasTouched ? widget.breakdown[_touchedIndex] : null;

    return WbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(widget.title, style: theme.textTheme.titleLarge),
              ),
              if (widget.breakdown.isNotEmpty)
                Text(
                  '${widget.breakdown.length} ${widget.breakdown.length == 1 ? 'category' : 'categories'}',
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (widget.breakdown.isEmpty)
            const WbEmptyState(
              icon: Icons.pie_chart_outline_rounded,
              title: 'No expenses this month',
              subtitle: 'Add an expense to see category breakdown.',
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 460;
                final chart = SizedBox(
                  height: 200,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                        PieChartData(
                          sectionsSpace: 3,
                          centerSpaceRadius: 50,
                          pieTouchData: PieTouchData(
                            touchCallback: (event, response) {
                              setState(() {
                                if (!event.isInterestedForInteractions ||
                                    response == null ||
                                    response.touchedSection == null) {
                                  _touchedIndex = -1;
                                  return;
                                }
                                _touchedIndex = response
                                    .touchedSection!.touchedSectionIndex;
                              });
                            },
                          ),
                          sections:
                              List.generate(widget.breakdown.length, (i) {
                            final item = widget.breakdown[i];
                            final isTouched = i == _touchedIndex;
                            return PieChartSectionData(
                              color: Color(item.category.colorValue),
                              value: item.totalPaise.toDouble(),
                              radius: isTouched ? 46 : 38,
                              title: item.percentage >= 10
                                  ? '${item.percentage.round()}%'
                                  : '',
                              titleStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            );
                          }),
                        ),
                      ),
                      IgnorePointer(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              focusedItem?.category.name ?? 'Total',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              CurrencyFormatter.formatCompactPaise(
                                focusedItem?.totalPaise ?? totalPaise,
                                symbol: widget.currencySymbol,
                              ),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );

                final legend = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: widget.breakdown.take(6).map((item) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: Color(item.category.colorValue),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.category.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.scaffoldBackgroundColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${item.percentage.round()}%',
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            CurrencyFormatter.formatPaise(
                              item.totalPaise,
                              symbol: widget.currencySymbol,
                              locale: widget.locale,
                            ),
                            style: theme.textTheme.labelLarge,
                          ),
                        ],
                      ),
                    );
                  }).toList(growable: false),
                );

                if (isWide) {
                  return Row(
                    children: [
                      Expanded(child: chart),
                      const SizedBox(width: 18),
                      Expanded(child: legend),
                    ],
                  );
                }

                return Column(
                  children: [
                    chart,
                    const SizedBox(height: 16),
                    legend,
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/icon_mapper.dart';
import '../../../../core/widgets/wb_card.dart';
import '../../../../shared/models/category_spending.dart';

class CategoryBreakdownList extends StatelessWidget {
  const CategoryBreakdownList({
    super.key,
    required this.breakdown,
    required this.currencySymbol,
    required this.locale,
  });

  final List<CategorySpending> breakdown;
  final String currencySymbol;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (breakdown.isEmpty) return const SizedBox.shrink();

    return WbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Category Breakdown', style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          ...List.generate(breakdown.length, (index) {
            final item = breakdown[index];
            final color = Color(item.category.colorValue);
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == breakdown.length - 1 ? 0 : 16,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          IconMapper.fromKey(item.category.iconKey),
                          color: color,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.category.name,
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(
                              '${item.transactionCount} ${item.transactionCount == 1 ? 'expense' : 'expenses'} • ${item.percentage.toStringAsFixed(1)}%',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatPaise(
                          item.totalPaise,
                          symbol: currencySymbol,
                          locale: locale,
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (item.percentage / 100).clamp(0.0, 1.0),
                      minHeight: 7,
                      backgroundColor: color.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

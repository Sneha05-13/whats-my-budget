import 'package:flutter/material.dart';

import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/icon_mapper.dart';
import '../../../../core/widgets/wb_card.dart';
import '../../../../core/widgets/wb_empty_state.dart';
import '../../../../core/widgets/wb_section_header.dart';
import '../../../../shared/models/transaction_with_category.dart';

class RecentTransactionsCard extends StatelessWidget {
  const RecentTransactionsCard({
    super.key,
    required this.transactions,
    required this.currencySymbol,
    required this.locale,
    required this.onViewAll,
    required this.onTapTransaction,
  });

  final List<TransactionWithCategory> transactions;
  final String currencySymbol;
  final String locale;
  final VoidCallback onViewAll;
  final ValueChanged<TransactionWithCategory> onTapTransaction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WbSectionHeader(
          title: 'Recent Transactions',
          actionLabel: 'See All',
          onAction: onViewAll,
        ),
        const SizedBox(height: 10),
        if (transactions.isEmpty)
          const WbCard(
            child: WbEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No expenses recorded',
              subtitle:
                  'Tap Quick Add to log your first expense in three taps.',
            ),
          )
        else
          WbCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: List.generate(transactions.length, (index) {
                final item = transactions[index];
                final catColor = Color(item.category.colorValue);
                final title = (item.expense.description != null &&
                        item.expense.description!.isNotEmpty)
                    ? item.expense.description!
                    : item.category.name;

                return Column(
                  children: [
                    InkWell(
                      onTap: () => onTapTransaction(item),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: catColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                IconMapper.fromKey(item.category.iconKey),
                                color: catColor,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.category.name} • ${AppDateUtils.formatFriendlyDate(item.expense.transactionDate)}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              CurrencyFormatter.formatPaise(
                                item.expense.amountPaise,
                                symbol: currencySymbol,
                                locale: locale,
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
                    ),
                    if (index < transactions.length - 1)
                      const Divider(indent: 72, endIndent: 16),
                  ],
                );
              }),
            ),
          ),
      ],
    );
  }
}

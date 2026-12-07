import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/icon_mapper.dart';
import '../../../../core/widgets/wb_card.dart';
import '../../../../core/widgets/wb_empty_state.dart';
import '../../../../core/widgets/wb_section_header.dart';
import '../../../recurring_bills/domain/recurring_bill.dart';

class UpcomingBillsCard extends StatelessWidget {
  const UpcomingBillsCard({
    super.key,
    required this.bills,
    required this.currencySymbol,
    required this.locale,
    required this.onViewAll,
    required this.onMarkPaid,
  });

  final List<RecurringBillView> bills;
  final String currencySymbol;
  final String locale;
  final VoidCallback onViewAll;
  final ValueChanged<RecurringBillView> onMarkPaid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WbSectionHeader(
          title: 'Upcoming Bills',
          actionLabel: 'Manage',
          onAction: onViewAll,
        ),
        const SizedBox(height: 10),
        if (bills.isEmpty)
          WbCard(
            child: WbEmptyState(
              icon: Icons.event_available_rounded,
              title: 'All caught up',
              subtitle: 'No pending fixed bills due right now.',
              actionLabel: 'View Bills',
              onAction: onViewAll,
            ),
          )
        else
          WbCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: List.generate(bills.length, (index) {
                final item = bills[index];
                final catColor = Color(item.category.colorValue);
                final statusColor = switch (item.status) {
                  BillStatus.overdue => AppColors.danger,
                  BillStatus.dueToday => AppColors.warning,
                  BillStatus.upcoming => AppColors.forestGreen,
                  BillStatus.paid => AppColors.success,
                  BillStatus.inactive => AppColors.secondaryText,
                };

                final dueLabel = item.status == BillStatus.overdue
                    ? 'Overdue • ${AppDateUtils.formatFriendlyDate(item.currentDueDate)}'
                    : item.status == BillStatus.dueToday
                        ? 'Due today'
                        : 'Due ${AppDateUtils.formatFriendlyDate(item.currentDueDate)}';

                return Column(
                  children: [
                    Padding(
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
                                  item.bill.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  dueLabel,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: statusColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            CurrencyFormatter.formatPaise(
                              item.bill.amountPaise,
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
                          const SizedBox(width: 10),
                          FilledButton.tonal(
                            onPressed: () => onMarkPaid(item),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text('Pay'),
                          ),
                        ],
                      ),
                    ),
                    if (index < bills.length - 1)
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

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/icon_mapper.dart';
import '../../../../core/widgets/wb_card.dart';
import '../../domain/recurring_bill.dart';

class BillCard extends StatelessWidget {
  const BillCard({
    super.key,
    required this.billView,
    required this.currencySymbol,
    required this.locale,
    required this.onMarkPaid,
    required this.onEdit,
    required this.onToggleActive,
    required this.onDelete,
  });

  final RecurringBillView billView;
  final String currencySymbol;
  final String locale;
  final VoidCallback onMarkPaid;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggleActive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bill = billView.bill;
    final category = billView.category;
    final catColor = Color(category.colorValue);

    final (badgeBg, badgeFg, statusIcon, statusText) = switch (billView.status) {
      BillStatus.overdue => (
          AppColors.dangerSurface,
          AppColors.danger,
          Icons.warning_amber_rounded,
          'Overdue • ${AppDateUtils.formatFriendlyDate(billView.currentDueDate)}',
        ),
      BillStatus.dueToday => (
          AppColors.warningSurface,
          AppColors.warning,
          Icons.today_rounded,
          'Due Today',
        ),
      BillStatus.upcoming => (
          AppColors.softMint,
          AppColors.forestGreen,
          Icons.schedule_rounded,
          'Pending • Due ${AppDateUtils.formatFriendlyDate(billView.currentDueDate)}',
        ),
      BillStatus.paid => (
          AppColors.successSurface,
          AppColors.success,
          Icons.check_circle_rounded,
          'Paid • ${billView.currentPeriodKey}',
        ),
      BillStatus.inactive => (
          theme.colorScheme.surfaceContainerHighest,
          theme.colorScheme.onSurfaceVariant,
          Icons.pause_circle_outline_rounded,
          'Inactive',
        ),
    };

    final canMarkPaid = bill.isActive && !billView.isPaidThisPeriod;
    final reminderLabel = bill.reminderDaysBefore < 0
        ? 'No reminder'
        : bill.reminderDaysBefore == 0
            ? 'Remind on due day'
            : 'Remind ${bill.reminderDaysBefore}d early';

    return WbCard(
      padding: const EdgeInsets.all(16),
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: catColor.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  IconMapper.fromKey(category.iconKey),
                  color: catColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${category.name} • ${bill.frequency.label} • $reminderLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.formatPaise(
                      bill.amountPaise,
                      symbol: currencySymbol,
                      locale: locale,
                    ),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    AppDateUtils.formatShortDate(billView.currentDueDate),
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            ],
          ),
          if (bill.description != null && bill.description!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              bill.description!,
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 14, color: badgeFg),
                    const SizedBox(width: 5),
                    Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: badgeFg,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                tooltip: 'Bill options',
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      onEdit();
                    case 'toggle':
                      onToggleActive(!bill.isActive);
                    case 'delete':
                      onDelete();
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit Bill'),
                  ),
                  PopupMenuItem(
                    value: 'toggle',
                    child: Text(bill.isActive ? 'Deactivate' : 'Activate'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Delete',
                      style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                    ),
                  ),
                ],
              ),
              if (canMarkPaid) ...[
                const SizedBox(width: 4),
                FilledButton.icon(
                  onPressed: onMarkPaid,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 17),
                  label: const Text('Mark Paid'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

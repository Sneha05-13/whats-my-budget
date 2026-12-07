import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/wb_card.dart';
import '../../../core/widgets/wb_empty_state.dart';
import '../../../core/widgets/wb_error_state.dart';
import '../../../core/widgets/wb_loading_state.dart';
import '../../../shared/providers/core_providers.dart';
import '../domain/recurring_bill.dart';
import 'recurring_bills_provider.dart';
import 'widgets/bill_card.dart';
import 'widgets/bill_form_sheet.dart';

class RecurringBillsScreen extends ConsumerStatefulWidget {
  const RecurringBillsScreen({super.key});

  @override
  ConsumerState<RecurringBillsScreen> createState() =>
      _RecurringBillsScreenState();
}

class _RecurringBillsScreenState extends ConsumerState<RecurringBillsScreen> {
  BillStatus? _selectedFilter;

  @override
  Widget build(BuildContext context) {
    final billsAsync = ref.watch(billsStreamProvider);
    final settings = ref.watch(appSettingsProvider).value;
    final symbol = settings?.currencySymbol ?? '₹';
    final locale = settings?.locale ?? 'en_IN';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fixed Bills'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.tonalIcon(
              onPressed: () => BillFormSheet.show(context),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 38),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New'),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => BillFormSheet.show(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Bill'),
      ),
      body: WbResponsiveBody(
        child: billsAsync.when(
          loading: () => const WbLoadingState(message: 'Loading bills...'),
          error: (err, _) => WbErrorState(
            message: err.toString(),
            onRetry: () => ref.invalidate(billsStreamProvider),
          ),
          data: (bills) {
            if (bills.isEmpty) {
              return WbEmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No recurring bills yet',
                subtitle:
                    'Track rent, utilities, internet, and subscriptions without auto-recording unpaid bills.',
                actionLabel: 'Add First Bill',
                onAction: () => BillFormSheet.show(context),
              );
            }

            final unpaidTotal = bills
                .where(
                  (b) =>
                      b.status == BillStatus.overdue ||
                      b.status == BillStatus.dueToday ||
                      b.status == BillStatus.upcoming,
                )
                .fold<int>(0, (sum, b) => sum + b.bill.amountPaise);

            final paidTotal = bills
                .where((b) => b.status == BillStatus.paid)
                .fold<int>(0, (sum, b) => sum + b.bill.amountPaise);

            final overdueCount =
                bills.where((b) => b.status == BillStatus.overdue).length;
            final dueTodayCount =
                bills.where((b) => b.status == BillStatus.dueToday).length;

            final filtered = _selectedFilter == null
                ? bills
                : bills
                    .where((b) => b.status == _selectedFilter)
                    .toList(growable: false);

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                _BillsSummaryCard(
                  unpaidTotalLabel: CurrencyFormatter.formatPaise(
                    unpaidTotal,
                    symbol: symbol,
                    locale: locale,
                  ),
                  paidTotalLabel: CurrencyFormatter.formatPaise(
                    paidTotal,
                    symbol: symbol,
                    locale: locale,
                  ),
                  overdueCount: overdueCount,
                  dueTodayCount: dueTodayCount,
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterPill(
                        label: 'All (${bills.length})',
                        selected: _selectedFilter == null,
                        onSelected: () =>
                            setState(() => _selectedFilter = null),
                      ),
                      const SizedBox(width: 8),
                      for (final status in BillStatus.values) ...[
                        _FilterPill(
                          label:
                              '${status.label} (${bills.where((b) => b.status == status).length})',
                          selected: _selectedFilter == status,
                          onSelected: () =>
                              setState(() => _selectedFilter = status),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (filtered.isEmpty)
                  WbCard(
                    child: WbEmptyState(
                      icon: Icons.filter_list_off_rounded,
                      title: 'No ${_selectedFilter?.label.toLowerCase()} bills',
                      subtitle: 'Try selecting another bill status filter.',
                      actionLabel: 'Show All',
                      onAction: () => setState(() => _selectedFilter = null),
                    ),
                  )
                else
                  ...filtered.map(
                    (view) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: BillCard(
                        billView: view,
                        currencySymbol: symbol,
                        locale: locale,
                        onMarkPaid: () => _markPaid(context, view),
                        onEdit: () =>
                            BillFormSheet.show(context, bill: view.bill),
                        onToggleActive: (active) => ref
                            .read(recurringBillsControllerProvider.notifier)
                            .toggleBillActive(view.bill, active),
                        onDelete: () => _confirmDelete(context, view.bill),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _markPaid(BuildContext context, RecurringBillView view) async {
    try {
      await ref
          .read(recurringBillsControllerProvider.notifier)
          .markAsPaid(view.bill);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Paid "${view.bill.title}" and recorded linked expense.',
            ),
          ),
        );
      }
    } on AppException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, RecurringBill bill) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Recurring Bill?'),
        content: Text(
          'Delete "${bill.title}"? Previously recorded expenses will be kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref
          .read(recurringBillsControllerProvider.notifier)
          .deleteBill(bill.id);
    }
  }
}

class _BillsSummaryCard extends StatelessWidget {
  const _BillsSummaryCard({
    required this.unpaidTotalLabel,
    required this.paidTotalLabel,
    required this.overdueCount,
    required this.dueTodayCount,
  });

  final String unpaidTotalLabel;
  final String paidTotalLabel;
  final int overdueCount;
  final int dueTodayCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.forestGreen,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: AppColors.forestGreen.withValues(alpha: 0.2),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pending This Cycle',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    unpaidTotalLabel,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontSize: 28,
                    ),
                  ),
                  if (overdueCount > 0 || dueTodayCount > 0) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        [
                          if (overdueCount > 0) '$overdueCount overdue',
                          if (dueTodayCount > 0) '$dueTodayCount due today',
                        ].join(' • '),
                        style: const TextStyle(
                          color: AppColors.softAmber,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Paid',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    paidTotalLabel,
                    style: const TextStyle(
                      color: AppColors.softMint,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

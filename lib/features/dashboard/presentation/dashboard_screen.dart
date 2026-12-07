import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/wb_card.dart';
import '../../../core/widgets/wb_error_state.dart';
import '../../../core/widgets/wb_loading_state.dart';
import '../../../shared/providers/core_providers.dart';
import '../../quick_add/presentation/widgets/expense_edit_sheet.dart';
import '../../recurring_bills/domain/recurring_bill.dart';
import '../../recurring_bills/presentation/recurring_bills_provider.dart';
import 'dashboard_provider.dart';
import 'widgets/category_pie_chart_card.dart';
import 'widgets/month_selector_header.dart';
import 'widgets/monthly_bar_chart_card.dart';
import 'widgets/monthly_overview_card.dart';
import 'widgets/recent_transactions_card.dart';
import 'widgets/upcoming_bills_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedMonthProvider);
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final settings = ref.watch(appSettingsProvider).value;

    final symbol = settings?.currencySymbol ?? '₹';
    final locale = settings?.locale ?? 'en_IN';
    final greeting = AppDateUtils.greetingForHour(DateTime.now().hour);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.forestGreen,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: AppColors.softMint,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: theme.textTheme.bodySmall,
                ),
                Text(
                  'WhatsMyBudget',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.outlined(
              tooltip: 'Settings',
              onPressed: () => context.push('/settings'),
              style: IconButton.styleFrom(
                backgroundColor: theme.colorScheme.surface,
                side: BorderSide(color: theme.colorScheme.outline),
              ),
              icon: const Icon(Icons.settings_outlined, size: 21),
            ),
          ),
        ],
      ),
      body: WbResponsiveBody(
        child: summaryAsync.when(
          loading: () => const WbLoadingState(message: 'Loading dashboard...'),
          error: (err, _) => WbErrorState(
            message: err.toString(),
            onRetry: () {
              ref.invalidate(databaseReadyProvider);
              ref.invalidate(appSettingsProvider);
              ref.invalidate(billsStreamProvider);
              ref.invalidate(dashboardSummaryProvider);
            },
          ),
          data: (summary) {
            final monthNotifier = ref.read(selectedMonthProvider.notifier);

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                MonthSelectorHeader(
                  selectedMonth: selectedMonth,
                  onPrevious: monthNotifier.previousMonth,
                  onNext: monthNotifier.nextMonth,
                  onCurrentMonth: () {
                    final now = DateTime.now();
                    monthNotifier.selectMonth(DateTime(now.year, now.month, 1));
                  },
                ),
                const SizedBox(height: 16),
                MonthlyOverviewCard(
                  summary: summary,
                  currencySymbol: symbol,
                  locale: locale,
                  onQuickAddTap: () => context.go('/quick-add'),
                  onSetBudgetTap: () => context.push('/settings'),
                ),
                const SizedBox(height: 20),
                UpcomingBillsCard(
                  bills: summary.upcomingBills,
                  currencySymbol: symbol,
                  locale: locale,
                  onViewAll: () => context.go('/bills'),
                  onMarkPaid: (billView) =>
                      _confirmMarkBillPaid(context, ref, billView),
                ),
                const SizedBox(height: 20),
                CategoryPieChartCard(
                  breakdown: summary.categoryBreakdown,
                  currencySymbol: symbol,
                  locale: locale,
                ),
                const SizedBox(height: 20),
                MonthlyBarChartCard(
                  monthlyData: summary.monthlyComparison,
                  currencySymbol: symbol,
                  locale: locale,
                ),
                const SizedBox(height: 20),
                RecentTransactionsCard(
                  transactions: summary.recentTransactions,
                  currencySymbol: symbol,
                  locale: locale,
                  onViewAll: () => context.go('/insights'),
                  onTapTransaction: (tx) => ExpenseEditSheet.show(context, tx),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmMarkBillPaid(
    BuildContext context,
    WidgetRef ref,
    RecurringBillView view,
  ) async {
    try {
      await ref
          .read(recurringBillsControllerProvider.notifier)
          .markAsPaid(view.bill);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Marked "${view.bill.title}" as paid.')),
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
}

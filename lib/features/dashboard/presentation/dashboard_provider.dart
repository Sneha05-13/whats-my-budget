import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_utils.dart';
import '../../../shared/models/category_spending.dart';
import '../../../shared/models/monthly_spending.dart';
import '../../../shared/models/transaction_with_category.dart';
import '../../../shared/providers/core_providers.dart';
import '../../recurring_bills/domain/recurring_bill.dart';
import '../../recurring_bills/presentation/recurring_bills_provider.dart';
import '../domain/dashboard_summary.dart';

class SelectedMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  void previousMonth() {
    state = DateTime(state.year, state.month - 1, 1);
  }

  void nextMonth() {
    state = DateTime(state.year, state.month + 1, 1);
  }

  void selectMonth(DateTime month) {
    state = DateTime(month.year, month.month, 1);
  }
}

final selectedMonthProvider = NotifierProvider<SelectedMonthNotifier, DateTime>(
  SelectedMonthNotifier.new,
);

final _monthTransactionsProvider =
    StreamProvider.family<List<TransactionWithCategory>, DateTime>(
  (ref, monthStart) {
    final end = AppDateUtils.endOfMonthExclusive(monthStart);
    return ref.watch(expenseRepositoryProvider).watchTransactions(
          startDate: monthStart,
          endDateExclusive: end,
        );
  },
);

final _monthTotalProvider = StreamProvider.family<int, DateTime>(
  (ref, monthStart) {
    return ref.watch(expenseRepositoryProvider).watchMonthlyTotalPaise(
          monthStart.year,
          monthStart.month,
        );
  },
);

final _monthCategorySpendingProvider =
    StreamProvider.family<List<CategorySpending>, DateTime>(
  (ref, monthStart) {
    final end = AppDateUtils.endOfMonthExclusive(monthStart);
    return ref.watch(expenseRepositoryProvider).watchCategorySpending(
          startDate: monthStart,
          endDateExclusive: end,
        );
  },
);

final _monthComparisonProvider =
    StreamProvider.family<List<MonthlySpending>, DateTime>(
  (ref, monthStart) {
    return ref.watch(expenseRepositoryProvider).watchMonthlyComparison(
          referenceMonth: monthStart,
          monthsCount: 6,
        );
  },
);

/// Reactive provider computing the live DashboardSummary for the selected month.
final dashboardSummaryProvider = Provider<AsyncValue<DashboardSummary>>((ref) {
  final month = ref.watch(selectedMonthProvider);
  final prevMonth = DateTime(month.year, month.month - 1, 1);

  final settingsAsync = ref.watch(appSettingsProvider);
  final monthTotalAsync = ref.watch(_monthTotalProvider(month));
  final prevMonthTotalAsync = ref.watch(_monthTotalProvider(prevMonth));
  final categoryAsync = ref.watch(_monthCategorySpendingProvider(month));
  final comparisonAsync = ref.watch(_monthComparisonProvider(month));
  final transactionsAsync = ref.watch(_monthTransactionsProvider(month));
  final billsAsync = ref.watch(billsStreamProvider);

  if (settingsAsync.hasError) {
    return AsyncError(settingsAsync.error!, settingsAsync.stackTrace!);
  }
  if (monthTotalAsync.hasError) {
    return AsyncError(monthTotalAsync.error!, monthTotalAsync.stackTrace!);
  }
  if (prevMonthTotalAsync.hasError) {
    return AsyncError(
      prevMonthTotalAsync.error!,
      prevMonthTotalAsync.stackTrace!,
    );
  }
  if (categoryAsync.hasError) {
    return AsyncError(categoryAsync.error!, categoryAsync.stackTrace!);
  }
  if (comparisonAsync.hasError) {
    return AsyncError(comparisonAsync.error!, comparisonAsync.stackTrace!);
  }
  if (transactionsAsync.hasError) {
    return AsyncError(transactionsAsync.error!, transactionsAsync.stackTrace!);
  }
  if (billsAsync.hasError) {
    return AsyncError(billsAsync.error!, billsAsync.stackTrace!);
  }

  final isLoading = settingsAsync.isLoading ||
      monthTotalAsync.isLoading ||
      categoryAsync.isLoading ||
      comparisonAsync.isLoading ||
      transactionsAsync.isLoading ||
      billsAsync.isLoading;

  if (isLoading &&
      !monthTotalAsync.hasValue &&
      !transactionsAsync.hasValue) {
    return const AsyncLoading();
  }

  final settings = settingsAsync.value;
  final totalSpent = monthTotalAsync.value ?? 0;
  final prevSpent = prevMonthTotalAsync.value ?? 0;
  final categories = categoryAsync.value ?? const <CategorySpending>[];
  final comparison = comparisonAsync.value ?? const <MonthlySpending>[];
  final transactions =
      transactionsAsync.value ?? const <TransactionWithCategory>[];
  final allBills = billsAsync.value ?? const <RecurringBillView>[];

  final upcomingBills = allBills
      .where(
        (b) =>
            b.status == BillStatus.overdue ||
            b.status == BillStatus.dueToday ||
            b.status == BillStatus.upcoming,
      )
      .take(4)
      .toList(growable: false);

  return AsyncData(
    DashboardSummary(
      selectedMonth: month,
      totalSpentPaise: totalSpent,
      monthlyBudgetPaise: settings?.monthlyBudgetPaise ?? 0,
      previousMonthSpentPaise: prevSpent,
      categoryBreakdown: categories,
      monthlyComparison: comparison,
      recentTransactions: transactions.take(5).toList(growable: false),
      upcomingBills: upcomingBills,
      transactionCount: transactions.length,
    ),
  );
});

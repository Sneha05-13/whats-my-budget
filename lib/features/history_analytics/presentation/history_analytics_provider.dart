import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/monthly_spending.dart';
import '../../../shared/models/transaction_with_category.dart';
import '../../../shared/providers/core_providers.dart';
import '../domain/analytics_summary.dart';
import '../domain/expense_filter.dart';

class ExpenseFilterNotifier extends Notifier<ExpenseFilter> {
  @override
  ExpenseFilter build() => const ExpenseFilter();

  void setPreset(DateRangePreset preset) {
    state = state.copyWith(preset: preset);
  }

  void setCustomRange(DateTime start, DateTime end) {
    state = state.copyWith(
      preset: DateRangePreset.custom,
      customStart: start,
      customEnd: end,
    );
  }

  void setCategory(String? categoryId) {
    state = state.copyWith(
      categoryId: categoryId,
      clearCategory: categoryId == null,
    );
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void reset() {
    state = const ExpenseFilter();
  }
}

final expenseFilterProvider =
    NotifierProvider<ExpenseFilterNotifier, ExpenseFilter>(
  ExpenseFilterNotifier.new,
);

final filteredTransactionsProvider =
    StreamProvider<List<TransactionWithCategory>>((ref) {
  final filter = ref.watch(expenseFilterProvider);
  final bounds = filter.resolveBounds();
  return ref.watch(expenseRepositoryProvider).watchTransactions(
        startDate: bounds.start,
        endDateExclusive: bounds.endExclusive,
        categoryId: filter.categoryId,
        searchQuery: filter.searchQuery,
      );
});

final _sixMonthComparisonProvider =
    StreamProvider<List<MonthlySpending>>((ref) {
  final now = DateTime.now();
  return ref.watch(expenseRepositoryProvider).watchMonthlyComparison(
        referenceMonth: DateTime(now.year, now.month, 1),
        monthsCount: 6,
      );
});

final analyticsSummaryProvider = Provider<AsyncValue<AnalyticsSummary>>((ref) {
  final txAsync = ref.watch(filteredTransactionsProvider);
  final monthlyAsync = ref.watch(_sixMonthComparisonProvider);

  if (txAsync.hasError) {
    return AsyncError(txAsync.error!, txAsync.stackTrace!);
  }
  if (txAsync.isLoading && !txAsync.hasValue) {
    return const AsyncLoading();
  }

  final transactions = txAsync.value ?? const <TransactionWithCategory>[];
  final monthly = monthlyAsync.value ?? const <MonthlySpending>[];

  return AsyncData(
    AnalyticsCalculator.compute(
      transactions: transactions,
      monthlyComparison: monthly,
    ),
  );
});

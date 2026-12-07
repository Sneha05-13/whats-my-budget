import '../../../core/utils/date_utils.dart';
import '../../../shared/models/category_spending.dart';
import '../../../shared/models/monthly_spending.dart';
import '../../../shared/models/transaction_with_category.dart';
import '../../categories/domain/category.dart';

/// Daily spending point for trend line charts.
class DailySpendingPoint {
  const DailySpendingPoint({
    required this.date,
    required this.totalPaise,
  });

  final DateTime date;
  final int totalPaise;
}

/// Aggregated analytics metrics derived from filtered transactions.
class AnalyticsSummary {
  const AnalyticsSummary({
    required this.totalPaise,
    required this.transactionCount,
    required this.averagePerTransactionPaise,
    required this.highestTransactionPaise,
    required this.categoryBreakdown,
    required this.dailyTrend,
    required this.monthlyComparison,
  });

  final int totalPaise;
  final int transactionCount;
  final int averagePerTransactionPaise;
  final int highestTransactionPaise;
  final List<CategorySpending> categoryBreakdown;
  final List<DailySpendingPoint> dailyTrend;
  final List<MonthlySpending> monthlyComparison;
}

/// Pure analytics calculator so aggregation rules are deterministic and testable.
class AnalyticsCalculator {
  const AnalyticsCalculator._();

  static AnalyticsSummary compute({
    required List<TransactionWithCategory> transactions,
    required List<MonthlySpending> monthlyComparison,
  }) {
    if (transactions.isEmpty) {
      return AnalyticsSummary(
        totalPaise: 0,
        transactionCount: 0,
        averagePerTransactionPaise: 0,
        highestTransactionPaise: 0,
        categoryBreakdown: const <CategorySpending>[],
        dailyTrend: const <DailySpendingPoint>[],
        monthlyComparison: monthlyComparison,
      );
    }

    var totalPaise = 0;
    var highestPaise = 0;
    final categoryTotals = <String, int>{};
    final categoryCounts = <String, int>{};
    final categoryMap = <String, Category>{};
    final dailyTotals = <DateTime, int>{};

    for (final item in transactions) {
      final amount = item.expense.amountPaise;
      totalPaise += amount;
      if (amount > highestPaise) {
        highestPaise = amount;
      }

      final cat = item.category;
      categoryMap.putIfAbsent(cat.id, () => cat);
      categoryTotals.update(cat.id, (v) => v + amount, ifAbsent: () => amount);
      categoryCounts.update(cat.id, (v) => v + 1, ifAbsent: () => 1);

      final day = AppDateUtils.dateOnly(item.expense.transactionDate);
      dailyTotals.update(day, (v) => v + amount, ifAbsent: () => amount);
    }

    final categoryBreakdown = categoryTotals.entries.map((entry) {
      final catTotal = entry.value;
      return CategorySpending(
        category: categoryMap[entry.key]!,
        totalPaise: catTotal,
        transactionCount: categoryCounts[entry.key] ?? 0,
        percentage: totalPaise > 0 ? (catTotal / totalPaise) * 100.0 : 0.0,
      );
    }).toList(growable: false)
      ..sort((a, b) => b.totalPaise.compareTo(a.totalPaise));

    final sortedDays = dailyTotals.keys.toList()..sort();
    final dailyTrend = sortedDays
        .map(
          (day) => DailySpendingPoint(
            date: day,
            totalPaise: dailyTotals[day]!,
          ),
        )
        .toList(growable: false);

    return AnalyticsSummary(
      totalPaise: totalPaise,
      transactionCount: transactions.length,
      averagePerTransactionPaise: totalPaise ~/ transactions.length,
      highestTransactionPaise: highestPaise,
      categoryBreakdown: categoryBreakdown,
      dailyTrend: dailyTrend,
      monthlyComparison: monthlyComparison,
    );
  }
}

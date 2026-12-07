import '../../../shared/models/category_spending.dart';
import '../../../shared/models/monthly_spending.dart';
import '../../../shared/models/transaction_with_category.dart';
import '../../recurring_bills/domain/recurring_bill.dart';

/// Aggregated snapshot rendered by the Dashboard screen.
class DashboardSummary {
  const DashboardSummary({
    required this.selectedMonth,
    required this.totalSpentPaise,
    required this.monthlyBudgetPaise,
    required this.previousMonthSpentPaise,
    required this.categoryBreakdown,
    required this.monthlyComparison,
    required this.recentTransactions,
    required this.upcomingBills,
    required this.transactionCount,
  });

  final DateTime selectedMonth;
  final int totalSpentPaise;
  final int monthlyBudgetPaise;
  final int previousMonthSpentPaise;
  final List<CategorySpending> categoryBreakdown;
  final List<MonthlySpending> monthlyComparison;
  final List<TransactionWithCategory> recentTransactions;
  final List<RecurringBillView> upcomingBills;
  final int transactionCount;

  bool get hasBudget => monthlyBudgetPaise > 0;

  int? get remainingBudgetPaise =>
      hasBudget ? monthlyBudgetPaise - totalSpentPaise : null;

  double get budgetProgress =>
      hasBudget ? (totalSpentPaise / monthlyBudgetPaise).clamp(0.0, 1.5) : 0.0;

  bool get isOverBudget =>
      hasBudget && totalSpentPaise > monthlyBudgetPaise;

  int get dueBillsTotalPaise => upcomingBills
      .where((b) =>
          b.status == BillStatus.overdue ||
          b.status == BillStatus.dueToday ||
          b.status == BillStatus.upcoming)
      .fold<int>(0, (sum, b) => sum + b.bill.amountPaise);
}

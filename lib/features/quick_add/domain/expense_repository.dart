import '../../../shared/models/category_spending.dart';
import '../../../shared/models/monthly_spending.dart';
import '../../../shared/models/transaction_with_category.dart';
import 'expense.dart';

/// Repository contract for expenses and reactive spending aggregations.
abstract class ExpenseRepository {
  Stream<List<TransactionWithCategory>> watchTransactions({
    DateTime? startDate,
    DateTime? endDateExclusive,
    String? categoryId,
    String? searchQuery,
    int? limit,
  });

  Stream<int> watchMonthlyTotalPaise(int year, int month);

  Stream<List<CategorySpending>> watchCategorySpending({
    required DateTime startDate,
    required DateTime endDateExclusive,
  });

  Stream<List<MonthlySpending>> watchMonthlyComparison({
    required DateTime referenceMonth,
    int monthsCount = 6,
  });

  Future<Expense?> getExpenseById(String id);

  Future<void> addExpense(Expense expense);

  Future<void> updateExpense(Expense expense);

  Future<void> deleteExpense(String id);
}

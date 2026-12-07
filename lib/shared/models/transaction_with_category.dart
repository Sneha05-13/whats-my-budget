import '../../features/categories/domain/category.dart';
import '../../features/quick_add/domain/expense.dart';

/// Enriched expense paired with its category metadata for UI rendering.
class TransactionWithCategory {
  const TransactionWithCategory({
    required this.expense,
    required this.category,
  });

  final Expense expense;
  final Category category;
}

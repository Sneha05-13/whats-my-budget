import '../../features/categories/domain/category.dart';

/// Aggregated spending for a single category within a time window.
class CategorySpending {
  const CategorySpending({
    required this.category,
    required this.totalPaise,
    required this.transactionCount,
    required this.percentage,
  });

  final Category category;
  final int totalPaise;
  final int transactionCount;

  /// Share of total spend in [0.0, 100.0].
  final double percentage;
}

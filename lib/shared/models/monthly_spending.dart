/// Aggregated spending total for a calendar month.
class MonthlySpending {
  const MonthlySpending({
    required this.year,
    required this.month,
    required this.totalPaise,
    required this.transactionCount,
  });

  final int year;
  final int month;
  final int totalPaise;
  final int transactionCount;

  DateTime get monthStart => DateTime(year, month, 1);
}

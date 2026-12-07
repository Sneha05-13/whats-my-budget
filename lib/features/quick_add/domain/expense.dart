enum ExpenseType {
  quick('quick', 'Quick Add'),
  manual('manual', 'Manual'),
  recurringBill('recurring_bill', 'Recurring Bill');

  const ExpenseType(this.storageValue, this.label);

  final String storageValue;
  final String label;

  static ExpenseType fromStorage(String value) {
    return ExpenseType.values.firstWhere(
      (type) => type.storageValue == value,
      orElse: () => ExpenseType.quick,
    );
  }
}

/// Domain entity representing an expense record.
///
/// [amountPaise] is always stored in integer minor currency units (paise).
class Expense {
  const Expense({
    required this.id,
    required this.categoryId,
    required this.amountPaise,
    required this.transactionDate,
    this.description,
    required this.expenseType,
    this.recurringBillId,
    this.billingPeriod,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String categoryId;
  final int amountPaise;
  final DateTime transactionDate;
  final String? description;
  final ExpenseType expenseType;
  final String? recurringBillId;
  final String? billingPeriod;
  final DateTime createdAt;
  final DateTime updatedAt;

  Expense copyWith({
    String? id,
    String? categoryId,
    int? amountPaise,
    DateTime? transactionDate,
    String? description,
    bool clearDescription = false,
    ExpenseType? expenseType,
    String? recurringBillId,
    String? billingPeriod,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Expense(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      amountPaise: amountPaise ?? this.amountPaise,
      transactionDate: transactionDate ?? this.transactionDate,
      description:
          clearDescription ? null : (description ?? this.description),
      expenseType: expenseType ?? this.expenseType,
      recurringBillId: recurringBillId ?? this.recurringBillId,
      billingPeriod: billingPeriod ?? this.billingPeriod,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

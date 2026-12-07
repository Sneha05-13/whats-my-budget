import 'package:uuid/uuid.dart';

import '../../../core/errors/app_exception.dart';
import 'expense.dart';
import 'expense_repository.dart';

class AddExpenseParams {
  const AddExpenseParams({
    required this.categoryId,
    required this.amountPaise,
    required this.transactionDate,
    this.description,
    this.expenseType = ExpenseType.quick,
  });

  final String categoryId;
  final int amountPaise;
  final DateTime transactionDate;
  final String? description;
  final ExpenseType expenseType;
}

/// Validates and persists a new expense locally.
class AddExpenseUseCase {
  AddExpenseUseCase(this._repository, {Uuid? uuid})
      : _uuid = uuid ?? const Uuid();

  final ExpenseRepository _repository;
  final Uuid _uuid;

  Future<Expense> call(AddExpenseParams params) async {
    if (params.categoryId.trim().isEmpty) {
      throw const ValidationException('Please select a category.');
    }
    if (params.amountPaise <= 0) {
      throw const ValidationException('Amount must be greater than zero.');
    }

    final now = DateTime.now();
    final trimmedDescription = params.description?.trim();
    final expense = Expense(
      id: _uuid.v4(),
      categoryId: params.categoryId,
      amountPaise: params.amountPaise,
      transactionDate: params.transactionDate,
      description:
          (trimmedDescription == null || trimmedDescription.isEmpty)
              ? null
              : trimmedDescription,
      expenseType: params.expenseType,
      createdAt: now,
      updatedAt: now,
    );

    await _repository.addExpense(expense);
    return expense;
  }
}

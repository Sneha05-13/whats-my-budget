import '../../../core/errors/app_exception.dart';
import 'expense.dart';
import 'expense_repository.dart';

/// Validates and updates an existing expense.
class UpdateExpenseUseCase {
  const UpdateExpenseUseCase(this._repository);

  final ExpenseRepository _repository;

  Future<void> call(Expense expense) async {
    if (expense.categoryId.trim().isEmpty) {
      throw const ValidationException('Please select a category.');
    }
    if (expense.amountPaise <= 0) {
      throw const ValidationException('Amount must be greater than zero.');
    }

    final trimmedDescription = expense.description?.trim();
    final updated = expense.copyWith(
      description: trimmedDescription,
      clearDescription:
          trimmedDescription == null || trimmedDescription.isEmpty,
      updatedAt: DateTime.now(),
    );

    await _repository.updateExpense(updated);
  }
}

/// Deletes an expense by its stable ID.
class DeleteExpenseUseCase {
  const DeleteExpenseUseCase(this._repository);

  final ExpenseRepository _repository;

  Future<void> call(String id) async {
    if (id.trim().isEmpty) {
      throw const ValidationException('Invalid expense identifier.');
    }
    await _repository.deleteExpense(id);
  }
}

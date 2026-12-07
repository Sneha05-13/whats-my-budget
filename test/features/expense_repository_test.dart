import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whatsmybudget/core/database/app_database.dart';
import 'package:whatsmybudget/features/quick_add/data/expense_repository_impl.dart';
import 'package:whatsmybudget/features/quick_add/domain/add_expense_use_case.dart';
import 'package:whatsmybudget/features/quick_add/domain/update_expense_use_case.dart';

void main() {
  late AppDatabase db;
  late ExpenseRepositoryImpl repository;
  late AddExpenseUseCase addExpense;
  late UpdateExpenseUseCase updateExpense;
  late DeleteExpenseUseCase deleteExpense;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = ExpenseRepositoryImpl(db);
    addExpense = AddExpenseUseCase(repository);
    updateExpense = UpdateExpenseUseCase(repository);
    deleteExpense = DeleteExpenseUseCase(repository);
  });

  tearDown(() async {
    await db.close();
  });

  group('ExpenseRepository & UseCases', () {
    test('creates, updates, and deletes expenses while updating monthly totals',
        () async {
      final created = await addExpense(
        AddExpenseParams(
          categoryId: 'cat_food',
          amountPaise: 25000,
          transactionDate: DateTime(2026, 12, 1, 12, 30),
          description: 'Lunch',
        ),
      );

      expect(created.amountPaise, 25000);
      expect(
        await repository.watchMonthlyTotalPaise(2026, 12).first,
        25000,
      );

      await updateExpense(
        created.copyWith(amountPaise: 40000, description: 'Team lunch'),
      );

      expect(
        await repository.watchMonthlyTotalPaise(2026, 12).first,
        40000,
      );

      await deleteExpense(created.id);

      expect(
        await repository.watchMonthlyTotalPaise(2026, 12).first,
        0,
      );
    });

    test('aggregates category spending and filters by category and date range',
        () async {
      await addExpense(
        AddExpenseParams(
          categoryId: 'cat_food',
          amountPaise: 30000,
          transactionDate: DateTime(2026, 12, 2),
          description: 'Dinner',
        ),
      );
      await addExpense(
        AddExpenseParams(
          categoryId: 'cat_groceries',
          amountPaise: 70000,
          transactionDate: DateTime(2026, 12, 3),
          description: 'Vegetables',
        ),
      );
      await addExpense(
        AddExpenseParams(
          categoryId: 'cat_food',
          amountPaise: 50000,
          transactionDate: DateTime(2026, 11, 15),
          description: 'Old meal',
        ),
      );

      final decBreakdown = await repository
          .watchCategorySpending(
            startDate: DateTime(2026, 12, 1),
            endDateExclusive: DateTime(2027, 1, 1),
          )
          .first;

      expect(decBreakdown.length, 2);
      expect(decBreakdown.first.category.id, 'cat_groceries');
      expect(decBreakdown.first.totalPaise, 70000);
      expect(decBreakdown.first.percentage, closeTo(70.0, 0.01));
      expect(decBreakdown.last.category.id, 'cat_food');
      expect(decBreakdown.last.totalPaise, 30000);

      final foodFiltered = await repository
          .watchTransactions(
            startDate: DateTime(2026, 12, 1),
            endDateExclusive: DateTime(2027, 1, 1),
            categoryId: 'cat_food',
          )
          .first;

      expect(foodFiltered.length, 1);
      expect(foodFiltered.first.expense.description, 'Dinner');
    });

    test('computes multi-month comparison accurately', () async {
      await addExpense(
        AddExpenseParams(
          categoryId: 'cat_transport',
          amountPaise: 15000,
          transactionDate: DateTime(2026, 10, 10),
        ),
      );
      await addExpense(
        AddExpenseParams(
          categoryId: 'cat_transport',
          amountPaise: 25000,
          transactionDate: DateTime(2026, 12, 10),
        ),
      );

      final comparison = await repository
          .watchMonthlyComparison(
            referenceMonth: DateTime(2026, 12, 1),
            monthsCount: 3,
          )
          .first;

      expect(comparison.length, 3);
      expect(comparison[0].month, 10);
      expect(comparison[0].totalPaise, 15000);
      expect(comparison[1].month, 11);
      expect(comparison[1].totalPaise, 0);
      expect(comparison[2].month, 12);
      expect(comparison[2].totalPaise, 25000);
    });
  });
}

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/date_utils.dart';
import '../../../shared/models/category_spending.dart';
import '../../../shared/models/monthly_spending.dart';
import '../../../shared/models/transaction_with_category.dart';
import '../../categories/domain/category.dart';
import '../domain/expense.dart';
import '../domain/expense_repository.dart';

class ExpenseRepositoryImpl implements ExpenseRepository {
  ExpenseRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<TransactionWithCategory>> watchTransactions({
    DateTime? startDate,
    DateTime? endDateExclusive,
    String? categoryId,
    String? searchQuery,
    int? limit,
  }) {
    final query = _db.select(_db.expenses).join([
      innerJoin(
        _db.categories,
        _db.categories.id.equalsExp(_db.expenses.categoryId),
      ),
    ]);

    if (startDate != null) {
      query.where(
        _db.expenses.transactionDate.isBiggerOrEqualValue(startDate),
      );
    }
    if (endDateExclusive != null) {
      query.where(
        _db.expenses.transactionDate.isSmallerThanValue(endDateExclusive),
      );
    }
    if (categoryId != null && categoryId.isNotEmpty) {
      query.where(_db.expenses.categoryId.equals(categoryId));
    }

    query.orderBy([
      OrderingTerm.desc(_db.expenses.transactionDate),
      OrderingTerm.desc(_db.expenses.createdAt),
    ]);

    if (limit != null && limit > 0) {
      query.limit(limit);
    }

    final normalizedSearch = searchQuery?.trim().toLowerCase();

    return query.watch().map((rows) {
      final results = rows.map((row) {
        final expenseRow = row.readTable(_db.expenses);
        final categoryRow = row.readTable(_db.categories);
        return TransactionWithCategory(
          expense: _mapExpenseRow(expenseRow),
          category: _mapCategoryRow(categoryRow),
        );
      });

      if (normalizedSearch == null || normalizedSearch.isEmpty) {
        return results.toList(growable: false);
      }

      return results.where((item) {
        final desc = item.expense.description?.toLowerCase() ?? '';
        final catName = item.category.name.toLowerCase();
        return desc.contains(normalizedSearch) ||
            catName.contains(normalizedSearch);
      }).toList(growable: false);
    });
  }

  @override
  Stream<int> watchMonthlyTotalPaise(int year, int month) {
    final start = DateTime(year, month, 1);
    final end = AppDateUtils.endOfMonthExclusive(start);

    final query = _db.select(_db.expenses)
      ..where(
        (t) =>
            t.transactionDate.isBiggerOrEqualValue(start) &
            t.transactionDate.isSmallerThanValue(end),
      );

    return query.watch().map(
          (rows) => rows.fold<int>(0, (sum, row) => sum + row.amountPaise),
        );
  }

  @override
  Stream<List<CategorySpending>> watchCategorySpending({
    required DateTime startDate,
    required DateTime endDateExclusive,
  }) {
    final query = _db.select(_db.expenses).join([
      innerJoin(
        _db.categories,
        _db.categories.id.equalsExp(_db.expenses.categoryId),
      ),
    ])
      ..where(
        _db.expenses.transactionDate.isBiggerOrEqualValue(startDate) &
            _db.expenses.transactionDate.isSmallerThanValue(endDateExclusive),
      );

    return query.watch().map((rows) {
      if (rows.isEmpty) return const <CategorySpending>[];

      final totalsByCategory = <String, int>{};
      final countsByCategory = <String, int>{};
      final categoryById = <String, Category>{};
      var grandTotal = 0;

      for (final row in rows) {
        final expenseRow = row.readTable(_db.expenses);
        final categoryRow = row.readTable(_db.categories);

        grandTotal += expenseRow.amountPaise;
        categoryById.putIfAbsent(
          categoryRow.id,
          () => _mapCategoryRow(categoryRow),
        );
        totalsByCategory.update(
          categoryRow.id,
          (value) => value + expenseRow.amountPaise,
          ifAbsent: () => expenseRow.amountPaise,
        );
        countsByCategory.update(
          categoryRow.id,
          (value) => value + 1,
          ifAbsent: () => 1,
        );
      }

      final items = totalsByCategory.entries.map((entry) {
        final total = entry.value;
        final pct = grandTotal > 0 ? (total / grandTotal) * 100.0 : 0.0;
        return CategorySpending(
          category: categoryById[entry.key]!,
          totalPaise: total,
          transactionCount: countsByCategory[entry.key] ?? 0,
          percentage: pct,
        );
      }).toList(growable: false);

      items.sort((a, b) => b.totalPaise.compareTo(a.totalPaise));
      return items;
    });
  }

  @override
  Stream<List<MonthlySpending>> watchMonthlyComparison({
    required DateTime referenceMonth,
    int monthsCount = 6,
  }) {
    final end = AppDateUtils.endOfMonthExclusive(
      DateTime(referenceMonth.year, referenceMonth.month, 1),
    );
    final start = DateTime(
      referenceMonth.year,
      referenceMonth.month - (monthsCount - 1),
      1,
    );

    final query = _db.select(_db.expenses)
      ..where(
        (t) =>
            t.transactionDate.isBiggerOrEqualValue(start) &
            t.transactionDate.isSmallerThanValue(end),
      );

    return query.watch().map((rows) {
      final buckets = <(int, int), _MonthAccumulator>{};
      for (var i = 0; i < monthsCount; i++) {
        final monthDate = DateTime(
          start.year,
          start.month + i,
          1,
        );
        buckets[(monthDate.year, monthDate.month)] = _MonthAccumulator();
      }

      for (final row in rows) {
        final key = (row.transactionDate.year, row.transactionDate.month);
        final acc = buckets[key];
        if (acc != null) {
          acc.totalPaise += row.amountPaise;
          acc.count += 1;
        }
      }

      return buckets.entries
          .map(
            (e) => MonthlySpending(
              year: e.key.$1,
              month: e.key.$2,
              totalPaise: e.value.totalPaise,
              transactionCount: e.value.count,
            ),
          )
          .toList(growable: false);
    });
  }

  @override
  Future<Expense?> getExpenseById(String id) async {
    final row = await (_db.select(_db.expenses)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _mapExpenseRow(row);
  }

  @override
  Future<void> addExpense(Expense expense) async {
    await _db.into(_db.expenses).insert(
          ExpensesCompanion.insert(
            id: expense.id,
            categoryId: expense.categoryId,
            amountPaise: expense.amountPaise,
            transactionDate: expense.transactionDate,
            description: Value(expense.description),
            expenseType: Value(expense.expenseType.storageValue),
            recurringBillId: Value(expense.recurringBillId),
            billingPeriod: Value(expense.billingPeriod),
            createdAt: expense.createdAt,
            updatedAt: expense.updatedAt,
          ),
        );
  }

  @override
  Future<void> updateExpense(Expense expense) async {
    await (_db.update(_db.expenses)..where((t) => t.id.equals(expense.id)))
        .write(
      ExpensesCompanion(
        categoryId: Value(expense.categoryId),
        amountPaise: Value(expense.amountPaise),
        transactionDate: Value(expense.transactionDate),
        description: Value(expense.description),
        expenseType: Value(expense.expenseType.storageValue),
        updatedAt: Value(expense.updatedAt),
      ),
    );
  }

  @override
  Future<void> deleteExpense(String id) async {
    await _db.transaction(() async {
      final existing = await (_db.select(_db.expenses)
            ..where((t) => t.id.equals(id)))
          .getSingleOrNull();
      if (existing == null) return;

      await (_db.delete(_db.expenses)..where((t) => t.id.equals(id))).go();

      // Keep linked recurring bill status consistent if its current-period
      // payment expense was deleted.
      final billId = existing.recurringBillId;
      final period = existing.billingPeriod;
      if (billId != null && period != null) {
        final bill = await (_db.select(_db.recurringBills)
              ..where((t) => t.id.equals(billId)))
            .getSingleOrNull();
        if (bill != null && bill.lastPaidPeriod == period) {
          await (_db.update(_db.recurringBills)
                ..where((t) => t.id.equals(billId)))
              .write(const RecurringBillsCompanion(lastPaidPeriod: Value(null)));
        }
      }
    });
  }

  Expense _mapExpenseRow(ExpenseRow row) {
    return Expense(
      id: row.id,
      categoryId: row.categoryId,
      amountPaise: row.amountPaise,
      transactionDate: row.transactionDate,
      description: row.description,
      expenseType: ExpenseType.fromStorage(row.expenseType),
      recurringBillId: row.recurringBillId,
      billingPeriod: row.billingPeriod,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  Category _mapCategoryRow(CategoryRow row) {
    return Category(
      id: row.id,
      name: row.name,
      iconKey: row.iconKey,
      colorValue: row.colorValue,
      categoryType: CategoryType.fromStorage(row.categoryType),
      isDefault: row.isDefault,
      isActive: row.isActive,
      sortOrder: row.sortOrder,
    );
  }
}

class _MonthAccumulator {
  int totalPaise = 0;
  int count = 0;
}

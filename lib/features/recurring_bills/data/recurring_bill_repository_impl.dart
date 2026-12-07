import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/billing_period_utils.dart';
import '../../categories/domain/category.dart';
import '../../quick_add/domain/expense.dart';
import '../domain/bill_status_calculator.dart';
import '../domain/recurring_bill.dart';
import '../domain/recurring_bill_repository.dart';

class RecurringBillRepositoryImpl implements RecurringBillRepository {
  RecurringBillRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<List<RecurringBillView>> watchBills({DateTime? now}) {
    final query = _db.select(_db.recurringBills).join([
      innerJoin(
        _db.categories,
        _db.categories.id.equalsExp(_db.recurringBills.categoryId),
      ),
    ])
      ..orderBy([
        OrderingTerm.desc(_db.recurringBills.isActive),
        OrderingTerm.asc(_db.recurringBills.dueDay),
        OrderingTerm.asc(_db.recurringBills.title),
      ]);

    return query.watch().map((rows) {
      final evaluatedAt = now ?? DateTime.now();
      final views = rows.map((row) {
        final bill = _mapBillRow(row.readTable(_db.recurringBills));
        final category = _mapCategoryRow(row.readTable(_db.categories));
        return BillStatusCalculator.evaluate(
          bill: bill,
          category: category,
          now: evaluatedAt,
        );
      }).toList(growable: false);

      views.sort(_compareViews);
      return views;
    });
  }

  int _compareViews(RecurringBillView a, RecurringBillView b) {
    const priority = <BillStatus, int>{
      BillStatus.overdue: 0,
      BillStatus.dueToday: 1,
      BillStatus.upcoming: 2,
      BillStatus.paid: 3,
      BillStatus.inactive: 4,
    };
    final pCompare = priority[a.status]!.compareTo(priority[b.status]!);
    if (pCompare != 0) return pCompare;
    return a.currentDueDate.compareTo(b.currentDueDate);
  }

  @override
  Future<List<RecurringBill>> getActiveBills() async {
    final rows = await (_db.select(_db.recurringBills)
          ..where((t) => t.isActive.equals(true)))
        .get();
    return rows.map(_mapBillRow).toList(growable: false);
  }

  @override
  Future<RecurringBill?> getBillById(String id) async {
    final row = await (_db.select(_db.recurringBills)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _mapBillRow(row);
  }

  @override
  Future<void> addBill(RecurringBill bill) async {
    await _db.into(_db.recurringBills).insert(
          RecurringBillsCompanion.insert(
            id: bill.id,
            title: bill.title.trim(),
            amountPaise: bill.amountPaise,
            categoryId: bill.categoryId,
            dueDay: bill.dueDay,
            dueMonth: Value(bill.dueMonth),
            frequency: Value(bill.frequency.storageValue),
            reminderDaysBefore: Value(bill.reminderDaysBefore),
            isActive: Value(bill.isActive),
            lastPaidPeriod: Value(bill.lastPaidPeriod),
            createdAt: bill.createdAt,
            description: Value(bill.description),
          ),
        );
  }

  @override
  Future<void> updateBill(RecurringBill bill) async {
    await (_db.update(_db.recurringBills)
          ..where((t) => t.id.equals(bill.id)))
        .write(
      RecurringBillsCompanion(
        title: Value(bill.title.trim()),
        amountPaise: Value(bill.amountPaise),
        categoryId: Value(bill.categoryId),
        dueDay: Value(bill.dueDay),
        dueMonth: Value(bill.dueMonth),
        frequency: Value(bill.frequency.storageValue),
        reminderDaysBefore: Value(bill.reminderDaysBefore),
        isActive: Value(bill.isActive),
        lastPaidPeriod: Value(bill.lastPaidPeriod),
        description: Value(bill.description),
      ),
    );
  }

  @override
  Future<void> setBillActive(String id, bool isActive) async {
    await (_db.update(_db.recurringBills)..where((t) => t.id.equals(id))).write(
      RecurringBillsCompanion(isActive: Value(isActive)),
    );
  }

  @override
  Future<void> deleteBill(String id) async {
    await (_db.delete(_db.recurringBills)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<Expense> markBillPaidAtomically({
    required String billId,
    required String periodKey,
    required String expenseId,
    required DateTime paidAt,
  }) {
    return _db.transaction(() async {
      final billRow = await (_db.select(_db.recurringBills)
            ..where((t) => t.id.equals(billId)))
          .getSingleOrNull();

      if (billRow == null) {
        throw const NotFoundException('Recurring bill not found.');
      }
      if (!billRow.isActive) {
        throw const ValidationException(
          'Cannot mark an inactive bill as paid.',
        );
      }
      if (billRow.lastPaidPeriod == periodKey) {
        throw const DuplicateBillPaymentException();
      }

      final existingPayment = await (_db.select(_db.expenses)
            ..where(
              (t) =>
                  t.recurringBillId.equals(billId) &
                  t.billingPeriod.equals(periodKey),
            ))
          .getSingleOrNull();

      if (existingPayment != null) {
        throw const DuplicateBillPaymentException();
      }

      final expense = Expense(
        id: expenseId,
        categoryId: billRow.categoryId,
        amountPaise: billRow.amountPaise,
        transactionDate: paidAt,
        description: billRow.title,
        expenseType: ExpenseType.recurringBill,
        recurringBillId: billRow.id,
        billingPeriod: periodKey,
        createdAt: paidAt,
        updatedAt: paidAt,
      );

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

      await (_db.update(_db.recurringBills)
            ..where((t) => t.id.equals(billId)))
          .write(RecurringBillsCompanion(lastPaidPeriod: Value(periodKey)));

      return expense;
    });
  }

  RecurringBill _mapBillRow(RecurringBillRow row) {
    return RecurringBill(
      id: row.id,
      title: row.title,
      amountPaise: row.amountPaise,
      categoryId: row.categoryId,
      dueDay: row.dueDay,
      dueMonth: row.dueMonth,
      frequency: BillFrequency.fromStorage(row.frequency),
      reminderDaysBefore: row.reminderDaysBefore,
      isActive: row.isActive,
      lastPaidPeriod: row.lastPaidPeriod,
      createdAt: row.createdAt,
      description: row.description,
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

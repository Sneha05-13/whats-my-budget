import 'package:drift/drift.dart';

import 'categories_table.dart';
import 'recurring_bills_table.dart';

/// Drift table storing expenses. Monetary values are stored in integer paise.
@DataClassName('ExpenseRow')
class Expenses extends Table {
  TextColumn get id => text()();

  TextColumn get categoryId => text().references(Categories, #id)();

  /// Monetary amount stored strictly in integer minor units (paise).
  IntColumn get amountPaise => integer()();

  DateTimeColumn get transactionDate => dateTime()();

  TextColumn get description => text().nullable()();

  /// 'quick', 'manual', or 'recurring_bill'
  TextColumn get expenseType => text().withDefault(const Constant('quick'))();

  TextColumn get recurringBillId => text()
      .nullable()
      .references(RecurringBills, #id, onDelete: KeyAction.setNull)();

  /// Billing period key (e.g. '2026-12' or '2026') when created from a bill.
  TextColumn get billingPeriod => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

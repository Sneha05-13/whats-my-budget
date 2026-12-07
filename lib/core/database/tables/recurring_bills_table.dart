import 'package:drift/drift.dart';

import 'categories_table.dart';

/// Drift table storing recurring fixed bills. Monetary values are in paise.
@DataClassName('RecurringBillRow')
class RecurringBills extends Table {
  TextColumn get id => text()();

  TextColumn get title => text().withLength(min: 1, max: 80)();

  /// Monetary amount stored strictly in integer minor units (paise).
  IntColumn get amountPaise => integer()();

  TextColumn get categoryId => text().references(Categories, #id)();

  /// Day of month (1..31). Clamped to shorter months at runtime.
  IntColumn get dueDay => integer()();

  /// Month of year (1..12) used when [frequency] is 'yearly'.
  IntColumn get dueMonth => integer().nullable()();

  /// 'monthly' or 'yearly'
  TextColumn get frequency => text().withDefault(const Constant('monthly'))();

  /// Number of days prior to the due date to schedule a local reminder.
  /// Negative values disable reminders for this bill.
  IntColumn get reminderDaysBefore =>
      integer().withDefault(const Constant(1))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  /// Last billing period paid (e.g. '2026-12' for monthly, '2026' for yearly).
  TextColumn get lastPaidPeriod => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  TextColumn get description => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

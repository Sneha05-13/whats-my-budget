import 'package:drift/drift.dart';

/// Singleton settings table (row id = 1).
@DataClassName('SettingsRow')
class Settings extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();

  TextColumn get currencyCode => text().withDefault(const Constant('INR'))();

  TextColumn get currencySymbol => text().withDefault(const Constant('₹'))();

  /// Optional monthly spending target in paise (0 means unset).
  IntColumn get monthlyBudgetPaise => integer().withDefault(const Constant(0))();

  BoolColumn get notificationsEnabled =>
      boolean().withDefault(const Constant(true))();

  IntColumn get reminderHour => integer().withDefault(const Constant(9))();

  IntColumn get reminderMinute => integer().withDefault(const Constant(0))();

  BoolColumn get billRemindersEnabled =>
      boolean().withDefault(const Constant(true))();

  BoolColumn get budgetAlertsEnabled =>
      boolean().withDefault(const Constant(true))();

  BoolColumn get dailyReminderEnabled =>
      boolean().withDefault(const Constant(true))();

  IntColumn get dailyReminderHour =>
      integer().withDefault(const Constant(21))();

  IntColumn get dailyReminderMinute =>
      integer().withDefault(const Constant(0))();

  BoolColumn get weeklySummaryEnabled =>
      boolean().withDefault(const Constant(true))();

  /// ISO weekday (1 = Monday .. 7 = Sunday).
  IntColumn get weeklySummaryWeekday =>
      integer().withDefault(const Constant(7))();

  IntColumn get weeklySummaryHour =>
      integer().withDefault(const Constant(19))();

  IntColumn get weeklySummaryMinute =>
      integer().withDefault(const Constant(0))();

  /// 'light', 'dark', or 'system'
  TextColumn get themePreference =>
      text().withDefault(const Constant('light'))();

  BoolColumn get onboardingCompleted =>
      boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

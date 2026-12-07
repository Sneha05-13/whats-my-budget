import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._db);

  final AppDatabase _db;

  @override
  Stream<AppSettings> watchSettings() {
    return (_db.select(_db.settings)..where((t) => t.id.equals(1)))
        .watchSingleOrNull()
        .map((row) => row == null ? AppSettings.defaults() : _mapRow(row));
  }

  @override
  Future<AppSettings> getSettings() async {
    final row = await (_db.select(_db.settings)..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    return row == null ? AppSettings.defaults() : _mapRow(row);
  }

  @override
  Future<void> updateSettings(AppSettings settings) async {
    await _db.into(_db.settings).insertOnConflictUpdate(
          SettingsCompanion(
            id: const Value(1),
            currencyCode: Value(settings.currencyCode),
            currencySymbol: Value(settings.currencySymbol),
            monthlyBudgetPaise: Value(settings.monthlyBudgetPaise),
            notificationsEnabled: Value(settings.notificationsEnabled),
            reminderHour: Value(settings.reminderHour),
            reminderMinute: Value(settings.reminderMinute),
            billRemindersEnabled: Value(settings.billRemindersEnabled),
            budgetAlertsEnabled: Value(settings.budgetAlertsEnabled),
            dailyReminderEnabled: Value(settings.dailyReminderEnabled),
            dailyReminderHour: Value(settings.dailyReminderHour),
            dailyReminderMinute: Value(settings.dailyReminderMinute),
            weeklySummaryEnabled: Value(settings.weeklySummaryEnabled),
            weeklySummaryWeekday: Value(settings.weeklySummaryWeekday),
            weeklySummaryHour: Value(settings.weeklySummaryHour),
            weeklySummaryMinute: Value(settings.weeklySummaryMinute),
            themePreference: Value(settings.themePreference.storageValue),
            onboardingCompleted: Value(settings.onboardingCompleted),
          ),
        );
  }

  AppSettings _mapRow(SettingsRow row) {
    return AppSettings(
      currencyCode: row.currencyCode,
      currencySymbol: row.currencySymbol,
      monthlyBudgetPaise: row.monthlyBudgetPaise,
      notificationsEnabled: row.notificationsEnabled,
      reminderHour: row.reminderHour,
      reminderMinute: row.reminderMinute,
      billRemindersEnabled: row.billRemindersEnabled,
      budgetAlertsEnabled: row.budgetAlertsEnabled,
      dailyReminderEnabled: row.dailyReminderEnabled,
      dailyReminderHour: row.dailyReminderHour,
      dailyReminderMinute: row.dailyReminderMinute,
      weeklySummaryEnabled: row.weeklySummaryEnabled,
      weeklySummaryWeekday: row.weeklySummaryWeekday,
      weeklySummaryHour: row.weeklySummaryHour,
      weeklySummaryMinute: row.weeklySummaryMinute,
      themePreference: AppThemePreference.fromStorage(row.themePreference),
      onboardingCompleted: row.onboardingCompleted,
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/core_providers.dart';
import '../domain/app_settings.dart';

final notificationPermissionStatusProvider = FutureProvider<bool>((ref) async {
  return ref.watch(notificationServiceProvider).areNotificationsEnabled();
});

class SettingsController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> updateCurrency({
    required String code,
    required String symbol,
  }) async {
    final current = await ref.read(settingsRepositoryProvider).getSettings();
    await ref.read(settingsRepositoryProvider).updateSettings(
          current.copyWith(currencyCode: code, currencySymbol: symbol),
        );
    await ref.read(appNotificationSchedulerProvider).syncAllNotifications();
  }

  Future<void> updateMonthlyBudget(int budgetPaise) async {
    final current = await ref.read(settingsRepositoryProvider).getSettings();
    await ref.read(settingsRepositoryProvider).updateSettings(
          current.copyWith(monthlyBudgetPaise: budgetPaise),
        );
  }

  Future<void> updateThemePreference(AppThemePreference preference) async {
    final current = await ref.read(settingsRepositoryProvider).getSettings();
    await ref.read(settingsRepositoryProvider).updateSettings(
          current.copyWith(themePreference: preference),
        );
  }

  Future<void> toggleNotifications(bool enabled) async {
    final current = await ref.read(settingsRepositoryProvider).getSettings();
    await ref.read(settingsRepositoryProvider).updateSettings(
          current.copyWith(notificationsEnabled: enabled),
        );
    await ref.read(appNotificationSchedulerProvider).syncAllNotifications();
    ref.invalidate(notificationPermissionStatusProvider);
  }

  Future<void> toggleBillReminders(bool enabled) async {
    final current = await ref.read(settingsRepositoryProvider).getSettings();
    await ref.read(settingsRepositoryProvider).updateSettings(
          current.copyWith(billRemindersEnabled: enabled),
        );
    await ref.read(billReminderCoordinatorProvider).syncAllReminders();
  }

  Future<void> toggleBudgetAlerts(bool enabled) async {
    final current = await ref.read(settingsRepositoryProvider).getSettings();
    await ref.read(settingsRepositoryProvider).updateSettings(
          current.copyWith(budgetAlertsEnabled: enabled),
        );
  }

  Future<void> toggleDailyReminder(bool enabled) async {
    final current = await ref.read(settingsRepositoryProvider).getSettings();
    final updated = current.copyWith(dailyReminderEnabled: enabled);
    await ref.read(settingsRepositoryProvider).updateSettings(updated);
    await ref.read(appNotificationSchedulerProvider).syncDailyReminder(updated);
  }

  Future<void> updateDailyReminderTime({
    required int hour,
    required int minute,
  }) async {
    final current = await ref.read(settingsRepositoryProvider).getSettings();
    final updated = current.copyWith(
      dailyReminderHour: hour,
      dailyReminderMinute: minute,
    );
    await ref.read(settingsRepositoryProvider).updateSettings(updated);
    await ref.read(appNotificationSchedulerProvider).syncDailyReminder(updated);
  }

  Future<void> toggleWeeklySummary(bool enabled) async {
    final current = await ref.read(settingsRepositoryProvider).getSettings();
    final updated = current.copyWith(weeklySummaryEnabled: enabled);
    await ref.read(settingsRepositoryProvider).updateSettings(updated);
    await ref.read(appNotificationSchedulerProvider).syncWeeklySummary(updated);
  }

  Future<void> updateWeeklySummarySchedule({
    required int weekday,
    required int hour,
    required int minute,
  }) async {
    final current = await ref.read(settingsRepositoryProvider).getSettings();
    final updated = current.copyWith(
      weeklySummaryWeekday: weekday,
      weeklySummaryHour: hour,
      weeklySummaryMinute: minute,
    );
    await ref.read(settingsRepositoryProvider).updateSettings(updated);
    await ref.read(appNotificationSchedulerProvider).syncWeeklySummary(updated);
  }

  Future<void> updateReminderTime({
    required int hour,
    required int minute,
  }) async {
    final current = await ref.read(settingsRepositoryProvider).getSettings();
    await ref.read(settingsRepositoryProvider).updateSettings(
          current.copyWith(reminderHour: hour, reminderMinute: minute),
        );
    await ref.read(billReminderCoordinatorProvider).syncAllReminders();
  }

  Future<void> sendTestNotification() async {
    await ref.read(appNotificationSchedulerProvider).sendTestNotification();
  }
}

final settingsControllerProvider =
    NotifierProvider<SettingsController, AsyncValue<void>>(
  SettingsController.new,
);

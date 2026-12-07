import '../../features/quick_add/domain/expense_repository.dart';
import '../../features/recurring_bills/domain/mark_bill_paid_use_case.dart';
import '../../features/settings/domain/app_settings.dart';
import '../../features/settings/domain/settings_repository.dart';
import '../constants/app_constants.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_utils.dart';
import 'notification_service.dart';

/// Coordinates all local notification schedules:
/// Bill Reminders, Daily Expense Reminders, and Weekly Financial Summaries.
class AppNotificationScheduler {
  const AppNotificationScheduler({
    required this.notificationService,
    required this.settingsRepository,
    required this.expenseRepository,
    required this.billReminderCoordinator,
  });

  final NotificationService notificationService;
  final SettingsRepository settingsRepository;
  final ExpenseRepository expenseRepository;
  final BillReminderCoordinator billReminderCoordinator;

  static const billChannel = NotificationChannelSpec(
    id: AppConstants.billReminderChannelId,
    name: AppConstants.billReminderChannelName,
    description: AppConstants.billReminderChannelDescription,
    highImportance: true,
  );

  static const budgetChannel = NotificationChannelSpec(
    id: AppConstants.budgetAlertChannelId,
    name: AppConstants.budgetAlertChannelName,
    description: AppConstants.budgetAlertChannelDescription,
    highImportance: true,
  );

  static const dailyChannel = NotificationChannelSpec(
    id: AppConstants.dailyReminderChannelId,
    name: AppConstants.dailyReminderChannelName,
    description: AppConstants.dailyReminderChannelDescription,
    highImportance: false,
  );

  static const weeklyChannel = NotificationChannelSpec(
    id: AppConstants.weeklySummaryChannelId,
    name: AppConstants.weeklySummaryChannelName,
    description: AppConstants.weeklySummaryChannelDescription,
    highImportance: false,
  );

  /// Synchronizes all scheduled notifications with current persisted settings
  /// and real database data.
  Future<void> syncAllNotifications() async {
    final settings = await settingsRepository.getSettings();
    if (!settings.notificationsEnabled) {
      await notificationService.cancelAll();
      return;
    }

    await billReminderCoordinator.syncAllReminders();
    await syncDailyReminder(settings);
    await syncWeeklySummary(settings);
  }

  Future<void> syncDailyReminder(AppSettings settings) async {
    if (!settings.notificationsEnabled || !settings.dailyReminderEnabled) {
      await notificationService.cancelNotification(
        AppConstants.dailyReminderNotificationId,
      );
      return;
    }

    final now = DateTime.now();
    var nextRun = DateTime(
      now.year,
      now.month,
      now.day,
      settings.dailyReminderHour,
      settings.dailyReminderMinute,
    );
    if (!nextRun.isAfter(now)) {
      nextRun = nextRun.add(const Duration(days: 1));
    }

    await notificationService.scheduleNotification(
      id: AppConstants.dailyReminderNotificationId,
      channel: dailyChannel,
      title: 'Daily Expense Check-in',
      body: "Don't forget to record today's expenses!",
      scheduledDate: nextRun,
      repeat: NotificationRepeatInterval.daily,
      payload: 'daily_reminder',
    );
  }

  Future<void> syncWeeklySummary(AppSettings settings, {DateTime? now}) async {
    if (!settings.notificationsEnabled || !settings.weeklySummaryEnabled) {
      await notificationService.cancelNotification(
        AppConstants.weeklySummaryNotificationId,
      );
      return;
    }

    final ref = now ?? DateTime.now();
    final body = await buildWeeklySummaryMessage(settings: settings, now: ref);
    final nextRun = nextWeeklySummaryDateTime(
      now: ref,
      weekday: settings.weeklySummaryWeekday,
      hour: settings.weeklySummaryHour,
      minute: settings.weeklySummaryMinute,
    );

    await notificationService.scheduleNotification(
      id: AppConstants.weeklySummaryNotificationId,
      channel: weeklyChannel,
      title: 'Weekly Financial Summary',
      body: body,
      scheduledDate: nextRun,
      repeat: NotificationRepeatInterval.weekly,
      payload: 'weekly_summary',
    );
  }

  /// Builds a factual summary string from the last 7 days of real DB records.
  Future<String> buildWeeklySummaryMessage({
    required AppSettings settings,
    DateTime? now,
  }) async {
    final ref = now ?? DateTime.now();
    final endExclusive = AppDateUtils.dateOnly(ref).add(const Duration(days: 1));
    final start = endExclusive.subtract(const Duration(days: 7));

    final txs = await expenseRepository
        .watchTransactions(startDate: start, endDateExclusive: endExclusive)
        .first;

    if (txs.isEmpty) {
      return 'No expenses recorded in the past 7 days. Tap to review your budget.';
    }

    var totalPaise = 0;
    final categoryTotals = <String, int>{};
    for (final tx in txs) {
      totalPaise += tx.expense.amountPaise;
      categoryTotals.update(
        tx.category.name,
        (v) => v + tx.expense.amountPaise,
        ifAbsent: () => tx.expense.amountPaise,
      );
    }

    final topEntry = categoryTotals.entries.reduce(
      (a, b) => a.value >= b.value ? a : b,
    );

    final formattedTotal = CurrencyFormatter.formatPaise(
      totalPaise,
      symbol: settings.currencySymbol,
      locale: settings.locale,
    );

    return 'You spent $formattedTotal across ${txs.length} '
        '${txs.length == 1 ? 'expense' : 'expenses'} this week. '
        'Top category: ${topEntry.key}.';
  }

  Future<void> sendTestNotification() async {
    await notificationService.showNotification(
      id: AppConstants.testNotificationId,
      channel: billChannel,
      title: 'WhatsMyBudget Notifications Active',
      body: 'Bill reminders, budget alerts, and summaries are ready on this device.',
      payload: 'test_notification',
    );
  }

  static DateTime nextWeeklySummaryDateTime({
    required DateTime now,
    required int weekday,
    required int hour,
    required int minute,
  }) {
    final targetDay = weekday.clamp(1, 7);
    var daysUntil = (targetDay - now.weekday) % 7;
    var candidate = DateTime(
      now.year,
      now.month,
      now.day + daysUntil,
      hour,
      minute,
    );
    if (!candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 7));
    }
    return candidate;
  }
}

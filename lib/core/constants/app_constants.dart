/// Application-wide constants and default seed configurations.
class AppConstants {
  const AppConstants._();

  static const String appName = 'WhatsMyBudget';
  static const String databaseName = 'whatsmybudget_db';

  /// Predefined quick-add amounts in major currency units (e.g. Rupees).
  static const List<int> quickAddMajorAmounts = <int>[
    50,
    100,
    200,
    500,
    1000,
    2000,
  ];

  static const String defaultCurrencyCode = 'INR';
  static const String defaultCurrencySymbol = '₹';

  /// Supported currency presets users can pick in Settings.
  static const List<CurrencyPreset> currencyPresets = <CurrencyPreset>[
    CurrencyPreset(code: 'INR', symbol: '₹', name: 'Indian Rupee', locale: 'en_IN'),
    CurrencyPreset(code: 'USD', symbol: '\$', name: 'US Dollar', locale: 'en_US'),
    CurrencyPreset(code: 'EUR', symbol: '€', name: 'Euro', locale: 'en_IE'),
    CurrencyPreset(code: 'GBP', symbol: '£', name: 'British Pound', locale: 'en_GB'),
  ];

  // Android Notification Channels
  static const String billReminderChannelId = 'whatsmybudget_bill_reminders';
  static const String billReminderChannelName = 'Bill Reminders';
  static const String billReminderChannelDescription =
      'Local reminders before and on recurring bill due dates.';

  static const String budgetAlertChannelId = 'whatsmybudget_budget_alerts';
  static const String budgetAlertChannelName = 'Budget Alerts';
  static const String budgetAlertChannelDescription =
      'Alerts when monthly or category budgets reach 80% or 100%.';

  static const String dailyReminderChannelId = 'whatsmybudget_daily_reminders';
  static const String dailyReminderChannelName = 'Daily Expense Reminders';
  static const String dailyReminderChannelDescription =
      'Daily reminder to log your day\'s expenses.';

  static const String weeklySummaryChannelId = 'whatsmybudget_weekly_summary';
  static const String weeklySummaryChannelName = 'Weekly Financial Summary';
  static const String weeklySummaryChannelDescription =
      'Weekly spending summary based on your recorded expenses.';

  // Deterministic notification IDs for standing schedules
  static const int dailyReminderNotificationId = 100001;
  static const int weeklySummaryNotificationId = 100002;
  static const int testNotificationId = 100003;

  // Default reminder times
  static const int defaultReminderHour = 9;
  static const int defaultReminderMinute = 0;

  static const int defaultDailyReminderHour = 21; // 9:00 PM
  static const int defaultDailyReminderMinute = 0;

  static const int defaultWeeklySummaryWeekday = DateTime.sunday;
  static const int defaultWeeklySummaryHour = 19; // 7:00 PM
  static const int defaultWeeklySummaryMinute = 0;

  static String localeForCurrency(String currencyCode) {
    for (final preset in currencyPresets) {
      if (preset.code == currencyCode) {
        return preset.locale;
      }
    }
    return 'en_IN';
  }
}

/// Currency metadata preset.
class CurrencyPreset {
  const CurrencyPreset({
    required this.code,
    required this.symbol,
    required this.name,
    required this.locale,
  });

  final String code;
  final String symbol;
  final String name;
  final String locale;
}

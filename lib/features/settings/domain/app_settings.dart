import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';

enum AppThemePreference {
  light('light', 'Light', ThemeMode.light),
  dark('dark', 'Dark', ThemeMode.dark),
  system('system', 'System', ThemeMode.system);

  const AppThemePreference(this.storageValue, this.label, this.themeMode);

  final String storageValue;
  final String label;
  final ThemeMode themeMode;

  static AppThemePreference fromStorage(String value) {
    return AppThemePreference.values.firstWhere(
      (pref) => pref.storageValue == value,
      orElse: () => AppThemePreference.light,
    );
  }
}

/// Domain entity representing user preferences stored locally.
class AppSettings {
  const AppSettings({
    required this.currencyCode,
    required this.currencySymbol,
    required this.monthlyBudgetPaise,
    required this.notificationsEnabled,
    required this.reminderHour,
    required this.reminderMinute,
    required this.billRemindersEnabled,
    required this.budgetAlertsEnabled,
    required this.dailyReminderEnabled,
    required this.dailyReminderHour,
    required this.dailyReminderMinute,
    required this.weeklySummaryEnabled,
    required this.weeklySummaryWeekday,
    required this.weeklySummaryHour,
    required this.weeklySummaryMinute,
    required this.themePreference,
    required this.onboardingCompleted,
  });

  factory AppSettings.defaults() => const AppSettings(
        currencyCode: AppConstants.defaultCurrencyCode,
        currencySymbol: AppConstants.defaultCurrencySymbol,
        monthlyBudgetPaise: 0,
        notificationsEnabled: true,
        reminderHour: AppConstants.defaultReminderHour,
        reminderMinute: AppConstants.defaultReminderMinute,
        billRemindersEnabled: true,
        budgetAlertsEnabled: true,
        dailyReminderEnabled: true,
        dailyReminderHour: AppConstants.defaultDailyReminderHour,
        dailyReminderMinute: AppConstants.defaultDailyReminderMinute,
        weeklySummaryEnabled: true,
        weeklySummaryWeekday: AppConstants.defaultWeeklySummaryWeekday,
        weeklySummaryHour: AppConstants.defaultWeeklySummaryHour,
        weeklySummaryMinute: AppConstants.defaultWeeklySummaryMinute,
        themePreference: AppThemePreference.light,
        onboardingCompleted: true,
      );

  final String currencyCode;
  final String currencySymbol;

  /// Optional monthly spending target in paise (`0` = unset).
  final int monthlyBudgetPaise;
  final bool notificationsEnabled;
  final int reminderHour;
  final int reminderMinute;
  final bool billRemindersEnabled;
  final bool budgetAlertsEnabled;
  final bool dailyReminderEnabled;
  final int dailyReminderHour;
  final int dailyReminderMinute;
  final bool weeklySummaryEnabled;
  final int weeklySummaryWeekday;
  final int weeklySummaryHour;
  final int weeklySummaryMinute;
  final AppThemePreference themePreference;
  final bool onboardingCompleted;

  String get locale => AppConstants.localeForCurrency(currencyCode);

  AppSettings copyWith({
    String? currencyCode,
    String? currencySymbol,
    int? monthlyBudgetPaise,
    bool? notificationsEnabled,
    int? reminderHour,
    int? reminderMinute,
    bool? billRemindersEnabled,
    bool? budgetAlertsEnabled,
    bool? dailyReminderEnabled,
    int? dailyReminderHour,
    int? dailyReminderMinute,
    bool? weeklySummaryEnabled,
    int? weeklySummaryWeekday,
    int? weeklySummaryHour,
    int? weeklySummaryMinute,
    AppThemePreference? themePreference,
    bool? onboardingCompleted,
  }) {
    return AppSettings(
      currencyCode: currencyCode ?? this.currencyCode,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      monthlyBudgetPaise: monthlyBudgetPaise ?? this.monthlyBudgetPaise,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
      billRemindersEnabled: billRemindersEnabled ?? this.billRemindersEnabled,
      budgetAlertsEnabled: budgetAlertsEnabled ?? this.budgetAlertsEnabled,
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      dailyReminderHour: dailyReminderHour ?? this.dailyReminderHour,
      dailyReminderMinute: dailyReminderMinute ?? this.dailyReminderMinute,
      weeklySummaryEnabled: weeklySummaryEnabled ?? this.weeklySummaryEnabled,
      weeklySummaryWeekday: weeklySummaryWeekday ?? this.weeklySummaryWeekday,
      weeklySummaryHour: weeklySummaryHour ?? this.weeklySummaryHour,
      weeklySummaryMinute: weeklySummaryMinute ?? this.weeklySummaryMinute,
      themePreference: themePreference ?? this.themePreference,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }
}

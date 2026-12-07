import 'date_utils.dart';

/// Supported billing frequencies for recurring bills.
enum BillFrequency {
  monthly('monthly', 'Monthly'),
  yearly('yearly', 'Yearly');

  const BillFrequency(this.storageValue, this.label);

  final String storageValue;
  final String label;

  static BillFrequency fromStorage(String value) {
    return BillFrequency.values.firstWhere(
      (f) => f.storageValue == value,
      orElse: () => BillFrequency.monthly,
    );
  }
}

/// Pure calendar calculations for billing periods, due dates, and reminders.
class BillingPeriodUtils {
  const BillingPeriodUtils._();

  /// Returns a stable period identifier:
  /// - monthly: `'YYYY-MM'` (e.g. `'2026-12'`)
  /// - yearly: `'YYYY'` (e.g. `'2026'`)
  static String periodKeyForDate(DateTime date, BillFrequency frequency) {
    final year = date.year.toString().padLeft(4, '0');
    if (frequency == BillFrequency.yearly) {
      return year;
    }
    final month = date.month.toString().padLeft(2, '0');
    return '$year-$month';
  }

  /// Computes the calendar due date for the period containing [referenceDate].
  static DateTime dueDateForCurrentPeriod({
    required DateTime referenceDate,
    required BillFrequency frequency,
    required int dueDay,
    int? dueMonth,
  }) {
    final targetMonth = frequency == BillFrequency.yearly
        ? (dueMonth ?? referenceDate.month).clamp(1, 12)
        : referenceDate.month;
    return AppDateUtils.clampDayInMonth(
      referenceDate.year,
      targetMonth,
      dueDay,
    );
  }

  /// Computes the due date for the next unpaid billing period after [referenceDate].
  static DateTime nextDueDate({
    required DateTime referenceDate,
    required BillFrequency frequency,
    required int dueDay,
    int? dueMonth,
    String? lastPaidPeriod,
  }) {
    final today = AppDateUtils.dateOnly(referenceDate);
    final currentPeriod = periodKeyForDate(today, frequency);
    final currentDue = dueDateForCurrentPeriod(
      referenceDate: today,
      frequency: frequency,
      dueDay: dueDay,
      dueMonth: dueMonth,
    );

    if (lastPaidPeriod != currentPeriod && !currentDue.isBefore(today)) {
      return currentDue;
    }

    if (frequency == BillFrequency.yearly) {
      return AppDateUtils.clampDayInMonth(
        today.year + 1,
        (dueMonth ?? today.month).clamp(1, 12),
        dueDay,
      );
    }

    final nextMonthDate = DateTime(today.year, today.month + 1, 1);
    return AppDateUtils.clampDayInMonth(
      nextMonthDate.year,
      nextMonthDate.month,
      dueDay,
    );
  }

  /// Computes the scheduled local reminder DateTime for a bill.
  ///
  /// Returns `null` if reminders are disabled (`reminderDaysBefore < 0`) or if
  /// the resulting notification timestamp would still be in the past after
  /// advancing to the current/next period.
  static DateTime? nextReminderDateTime({
    required DateTime now,
    required BillFrequency frequency,
    required int dueDay,
    int? dueMonth,
    required int reminderDaysBefore,
    required int reminderHour,
    required int reminderMinute,
    String? lastPaidPeriod,
  }) {
    if (reminderDaysBefore < 0) return null;

    var due = nextDueDate(
      referenceDate: now,
      frequency: frequency,
      dueDay: dueDay,
      dueMonth: dueMonth,
      lastPaidPeriod: lastPaidPeriod,
    );

    var reminderDay = due.subtract(Duration(days: reminderDaysBefore));
    var scheduled = DateTime(
      reminderDay.year,
      reminderDay.month,
      reminderDay.day,
      reminderHour,
      reminderMinute,
    );

    // If the reminder window for the current unpaid due date already passed
    // today, try reminding on the due date itself if still in the future;
    // otherwise schedule for the following period.
    if (!scheduled.isAfter(now)) {
      final onDueDay = DateTime(
        due.year,
        due.month,
        due.day,
        reminderHour,
        reminderMinute,
      );
      if (onDueDay.isAfter(now)) {
        return onDueDay;
      }

      if (frequency == BillFrequency.yearly) {
        due = AppDateUtils.clampDayInMonth(
          due.year + 1,
          (dueMonth ?? due.month).clamp(1, 12),
          dueDay,
        );
      } else {
        final followingMonth = DateTime(due.year, due.month + 1, 1);
        due = AppDateUtils.clampDayInMonth(
          followingMonth.year,
          followingMonth.month,
          dueDay,
        );
      }

      reminderDay = due.subtract(Duration(days: reminderDaysBefore));
      scheduled = DateTime(
        reminderDay.year,
        reminderDay.month,
        reminderDay.day,
        reminderHour,
        reminderMinute,
      );
    }

    return scheduled.isAfter(now) ? scheduled : null;
  }
}

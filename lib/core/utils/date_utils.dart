import 'package:intl/intl.dart';

/// Date and calendar helpers used across dashboard, bills, and analytics.
class AppDateUtils {
  const AppDateUtils._();

  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime startOfMonth(DateTime date) =>
      DateTime(date.year, date.month, 1);

  static DateTime endOfMonthExclusive(DateTime date) =>
      DateTime(date.year, date.month + 1, 1);

  static int daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  static DateTime clampDayInMonth(int year, int month, int desiredDay) {
    final maxDay = daysInMonth(year, month);
    final clamped = desiredDay.clamp(1, maxDay);
    return DateTime(year, month, clamped);
  }

  static String formatMonthYear(DateTime date) =>
      DateFormat('MMMM yyyy').format(date);

  static String formatShortMonth(DateTime date) =>
      DateFormat('MMM').format(date);

  static String formatShortDate(DateTime date) =>
      DateFormat('d MMM yyyy').format(date);

  static String formatFriendlyDate(DateTime date, {DateTime? now}) {
    final reference = dateOnly(now ?? DateTime.now());
    final target = dateOnly(date);
    final diffDays = reference.difference(target).inDays;

    if (diffDays == 0) return 'Today';
    if (diffDays == 1) return 'Yesterday';
    if (diffDays == -1) return 'Tomorrow';
    if (target.year == reference.year) {
      return DateFormat('EEE, d MMM').format(target);
    }
    return DateFormat('d MMM yyyy').format(target);
  }

  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

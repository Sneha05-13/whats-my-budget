import '../../../core/utils/date_utils.dart';

enum DateRangePreset {
  thisMonth('This Month'),
  lastMonth('Last Month'),
  last3Months('Last 3 Months'),
  thisYear('This Year'),
  allTime('All Time'),
  custom('Custom');

  const DateRangePreset(this.label);

  final String label;
}

/// Filter specification for History & Analytics.
class ExpenseFilter {
  const ExpenseFilter({
    this.preset = DateRangePreset.thisMonth,
    this.customStart,
    this.customEnd,
    this.categoryId,
    this.searchQuery = '',
  });

  final DateRangePreset preset;
  final DateTime? customStart;
  final DateTime? customEnd;
  final String? categoryId;
  final String searchQuery;

  /// Resolves inclusive start date and exclusive end date for queries.
  ({DateTime? start, DateTime? endExclusive}) resolveBounds({DateTime? now}) {
    final ref = now ?? DateTime.now();
    switch (preset) {
      case DateRangePreset.thisMonth:
        final start = DateTime(ref.year, ref.month, 1);
        return (start: start, endExclusive: AppDateUtils.endOfMonthExclusive(start));
      case DateRangePreset.lastMonth:
        final start = DateTime(ref.year, ref.month - 1, 1);
        return (start: start, endExclusive: AppDateUtils.endOfMonthExclusive(start));
      case DateRangePreset.last3Months:
        final start = DateTime(ref.year, ref.month - 2, 1);
        final end = AppDateUtils.endOfMonthExclusive(
          DateTime(ref.year, ref.month, 1),
        );
        return (start: start, endExclusive: end);
      case DateRangePreset.thisYear:
        return (
          start: DateTime(ref.year, 1, 1),
          endExclusive: DateTime(ref.year + 1, 1, 1),
        );
      case DateRangePreset.allTime:
        return (start: null, endExclusive: null);
      case DateRangePreset.custom:
        final s = customStart != null ? AppDateUtils.dateOnly(customStart!) : null;
        final e = customEnd != null
            ? AppDateUtils.dateOnly(customEnd!).add(const Duration(days: 1))
            : null;
        return (start: s, endExclusive: e);
    }
  }

  ExpenseFilter copyWith({
    DateRangePreset? preset,
    DateTime? customStart,
    DateTime? customEnd,
    String? categoryId,
    bool clearCategory = false,
    String? searchQuery,
  }) {
    return ExpenseFilter(
      preset: preset ?? this.preset,
      customStart: customStart ?? this.customStart,
      customEnd: customEnd ?? this.customEnd,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

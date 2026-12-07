import '../../../core/utils/billing_period_utils.dart';
import '../../categories/domain/category.dart';

enum BillStatus {
  overdue('Overdue'),
  dueToday('Due Today'),
  upcoming('Upcoming'),
  paid('Paid'),
  inactive('Inactive');

  const BillStatus(this.label);

  final String label;
}

/// Domain entity representing a recurring fixed bill.
///
/// [amountPaise] is always stored in integer minor currency units (paise).
class RecurringBill {
  const RecurringBill({
    required this.id,
    required this.title,
    required this.amountPaise,
    required this.categoryId,
    required this.dueDay,
    this.dueMonth,
    required this.frequency,
    required this.reminderDaysBefore,
    required this.isActive,
    this.lastPaidPeriod,
    required this.createdAt,
    this.description,
  });

  final String id;
  final String title;
  final int amountPaise;
  final String categoryId;
  final int dueDay;
  final int? dueMonth;
  final BillFrequency frequency;
  final int reminderDaysBefore;
  final bool isActive;
  final String? lastPaidPeriod;
  final DateTime createdAt;
  final String? description;

  RecurringBill copyWith({
    String? id,
    String? title,
    int? amountPaise,
    String? categoryId,
    int? dueDay,
    int? dueMonth,
    bool clearDueMonth = false,
    BillFrequency? frequency,
    int? reminderDaysBefore,
    bool? isActive,
    String? lastPaidPeriod,
    bool clearLastPaidPeriod = false,
    DateTime? createdAt,
    String? description,
    bool clearDescription = false,
  }) {
    return RecurringBill(
      id: id ?? this.id,
      title: title ?? this.title,
      amountPaise: amountPaise ?? this.amountPaise,
      categoryId: categoryId ?? this.categoryId,
      dueDay: dueDay ?? this.dueDay,
      dueMonth: clearDueMonth ? null : (dueMonth ?? this.dueMonth),
      frequency: frequency ?? this.frequency,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
      isActive: isActive ?? this.isActive,
      lastPaidPeriod: clearLastPaidPeriod
          ? null
          : (lastPaidPeriod ?? this.lastPaidPeriod),
      createdAt: createdAt ?? this.createdAt,
      description:
          clearDescription ? null : (description ?? this.description),
    );
  }
}

/// Recurring bill enriched with category details and evaluated status.
class RecurringBillView {
  const RecurringBillView({
    required this.bill,
    required this.category,
    required this.status,
    required this.currentPeriodKey,
    required this.currentDueDate,
    required this.daysDeltaFromToday,
  });

  final RecurringBill bill;
  final Category category;
  final BillStatus status;
  final String currentPeriodKey;
  final DateTime currentDueDate;

  /// Negative means overdue by N days, 0 means today, positive means days left.
  final int daysDeltaFromToday;

  bool get isPaidThisPeriod => status == BillStatus.paid;
}

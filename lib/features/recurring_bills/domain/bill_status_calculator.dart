import '../../../core/utils/billing_period_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../categories/domain/category.dart';
import 'recurring_bill.dart';

/// Pure calculator for evaluating recurring bill status and due dates.
class BillStatusCalculator {
  const BillStatusCalculator._();

  static RecurringBillView evaluate({
    required RecurringBill bill,
    required Category category,
    DateTime? now,
  }) {
    final reference = AppDateUtils.dateOnly(now ?? DateTime.now());
    final periodKey = BillingPeriodUtils.periodKeyForDate(
      reference,
      bill.frequency,
    );
    final dueDate = BillingPeriodUtils.dueDateForCurrentPeriod(
      referenceDate: reference,
      frequency: bill.frequency,
      dueDay: bill.dueDay,
      dueMonth: bill.dueMonth ?? bill.createdAt.month,
    );

    final daysDelta = dueDate.difference(reference).inDays;
    final BillStatus status;

    if (!bill.isActive) {
      status = BillStatus.inactive;
    } else if (bill.lastPaidPeriod == periodKey) {
      status = BillStatus.paid;
    } else if (daysDelta < 0) {
      status = BillStatus.overdue;
    } else if (daysDelta == 0) {
      status = BillStatus.dueToday;
    } else {
      status = BillStatus.upcoming;
    }

    return RecurringBillView(
      bill: bill,
      category: category,
      status: status,
      currentPeriodKey: periodKey,
      currentDueDate: dueDate,
      daysDeltaFromToday: daysDelta,
    );
  }
}

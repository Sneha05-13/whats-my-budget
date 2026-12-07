import 'package:flutter_test/flutter_test.dart';
import 'package:whatsmybudget/core/utils/billing_period_utils.dart';
import 'package:whatsmybudget/features/categories/domain/category.dart';
import 'package:whatsmybudget/features/recurring_bills/domain/bill_status_calculator.dart';
import 'package:whatsmybudget/features/recurring_bills/domain/recurring_bill.dart';

void main() {
  const billCategory = Category(
    id: 'cat_bills',
    name: 'Bills',
    iconKey: 'receipt_long',
    colorValue: 0xFFE9A45B,
    categoryType: CategoryType.both,
    isDefault: true,
    isActive: true,
    sortOrder: 5,
  );

  group('BillingPeriodUtils & BillStatusCalculator', () {
    test('clamps day 31 safely for shorter months and non-leap February', () {
      final febDue = BillingPeriodUtils.dueDateForCurrentPeriod(
        referenceDate: DateTime(2026, 2, 10),
        frequency: BillFrequency.monthly,
        dueDay: 31,
      );
      expect(febDue, DateTime(2026, 2, 28));

      final leapFebDue = BillingPeriodUtils.dueDateForCurrentPeriod(
        referenceDate: DateTime(2024, 2, 10),
        frequency: BillFrequency.monthly,
        dueDay: 31,
      );
      expect(leapFebDue, DateTime(2024, 2, 29));

      final aprDue = BillingPeriodUtils.dueDateForCurrentPeriod(
        referenceDate: DateTime(2026, 4, 5),
        frequency: BillFrequency.monthly,
        dueDay: 31,
      );
      expect(aprDue, DateTime(2026, 4, 30));
    });

    test('generates stable monthly and yearly period keys', () {
      expect(
        BillingPeriodUtils.periodKeyForDate(
          DateTime(2026, 12, 1),
          BillFrequency.monthly,
        ),
        '2026-12',
      );
      expect(
        BillingPeriodUtils.periodKeyForDate(
          DateTime(2026, 12, 1),
          BillFrequency.yearly,
        ),
        '2026',
      );
    });

    test('classifies overdue, dueToday, upcoming, paid, and inactive bills', () {
      final base = RecurringBill(
        id: 'bill_1',
        title: 'Internet',
        amountPaise: 99900,
        categoryId: 'cat_bills',
        dueDay: 10,
        frequency: BillFrequency.monthly,
        reminderDaysBefore: 1,
        isActive: true,
        createdAt: DateTime(2026, 1, 1),
      );

      final overdue = BillStatusCalculator.evaluate(
        bill: base,
        category: billCategory,
        now: DateTime(2026, 12, 12),
      );
      expect(overdue.status, BillStatus.overdue);

      final dueToday = BillStatusCalculator.evaluate(
        bill: base,
        category: billCategory,
        now: DateTime(2026, 12, 10),
      );
      expect(dueToday.status, BillStatus.dueToday);

      final upcoming = BillStatusCalculator.evaluate(
        bill: base,
        category: billCategory,
        now: DateTime(2026, 12, 5),
      );
      expect(upcoming.status, BillStatus.upcoming);

      final paid = BillStatusCalculator.evaluate(
        bill: base.copyWith(lastPaidPeriod: '2026-12'),
        category: billCategory,
        now: DateTime(2026, 12, 12),
      );
      expect(paid.status, BillStatus.paid);

      final inactive = BillStatusCalculator.evaluate(
        bill: base.copyWith(isActive: false),
        category: billCategory,
        now: DateTime(2026, 12, 12),
      );
      expect(inactive.status, BillStatus.inactive);
    });

    test('advances reminder date to next period once current period is paid', () {
      final scheduled = BillingPeriodUtils.nextReminderDateTime(
        now: DateTime(2026, 12, 5, 8, 0),
        frequency: BillFrequency.monthly,
        dueDay: 10,
        reminderDaysBefore: 2,
        reminderHour: 9,
        reminderMinute: 0,
        lastPaidPeriod: '2026-12',
      );
      expect(scheduled, DateTime(2027, 1, 8, 9, 0));
    });
  });
}

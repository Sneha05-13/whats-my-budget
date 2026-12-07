import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whatsmybudget/core/database/app_database.dart';
import 'package:whatsmybudget/core/errors/app_exception.dart';
import 'package:whatsmybudget/core/notifications/notification_service.dart';
import 'package:whatsmybudget/core/utils/billing_period_utils.dart';
import 'package:whatsmybudget/features/quick_add/data/expense_repository_impl.dart';
import 'package:whatsmybudget/features/quick_add/domain/expense.dart';
import 'package:whatsmybudget/features/recurring_bills/data/recurring_bill_repository_impl.dart';
import 'package:whatsmybudget/features/recurring_bills/domain/mark_bill_paid_use_case.dart';
import 'package:whatsmybudget/features/recurring_bills/domain/recurring_bill.dart';
import 'package:whatsmybudget/features/settings/data/settings_repository_impl.dart';

class MockNotificationService extends Mock implements NotificationService {}

void main() {
  late AppDatabase db;
  late RecurringBillRepositoryImpl billRepo;
  late ExpenseRepositoryImpl expenseRepo;
  late SettingsRepositoryImpl settingsRepo;
  late MockNotificationService mockNotifications;
  late BillReminderCoordinator coordinator;
  late MarkBillPaidUseCase markBillPaid;

  setUpAll(() {
    registerFallbackValue(
      const NotificationChannelSpec(
        id: 'fallback',
        name: 'Fallback',
        description: 'Fallback',
      ),
    );
    registerFallbackValue(NotificationRepeatInterval.none);
  });

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    billRepo = RecurringBillRepositoryImpl(db);
    expenseRepo = ExpenseRepositoryImpl(db);
    settingsRepo = SettingsRepositoryImpl(db);
    mockNotifications = MockNotificationService();

    when(
      () => mockNotifications.scheduleNotification(
        id: any(named: 'id'),
        channel: any(named: 'channel'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        repeat: any(named: 'repeat'),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockNotifications.cancelNotification(any()))
        .thenAnswer((_) async {});
    when(() => mockNotifications.cancelAll()).thenAnswer((_) async {});

    coordinator = BillReminderCoordinator(
      notificationService: mockNotifications,
      billRepository: billRepo,
      settingsRepository: settingsRepo,
    );
    markBillPaid = MarkBillPaidUseCase(
      billRepository: billRepo,
      reminderCoordinator: coordinator,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Recurring Bills & Atomic Payment', () {
    test(
        'pending bills are not counted as expenses until explicitly marked paid',
        () async {
      final bill = RecurringBill(
        id: 'bill_rent',
        title: 'Apartment Rent',
        amountPaise: 1500000,
        categoryId: 'cat_bills',
        dueDay: 5,
        frequency: BillFrequency.monthly,
        reminderDaysBefore: 2,
        isActive: true,
        createdAt: DateTime(2026, 12, 1),
      );
      await billRepo.addBill(bill);

      // Unpaid bill must not appear in expenses
      expect(await expenseRepo.watchMonthlyTotalPaise(2026, 12).first, 0);

      // Marking bill paid creates linked expense atomically
      await markBillPaid(bill, paidAt: DateTime(2026, 12, 5, 10, 0));

      expect(
        await expenseRepo.watchMonthlyTotalPaise(2026, 12).first,
        1500000,
      );

      final txs = await expenseRepo.watchTransactions().first;
      expect(txs.length, 1);
      expect(txs.first.expense.expenseType, ExpenseType.recurringBill);
      expect(txs.first.expense.recurringBillId, 'bill_rent');
      expect(txs.first.expense.billingPeriod, '2026-12');

      final updatedBill = await billRepo.getBillById('bill_rent');
      expect(updatedBill?.lastPaidPeriod, '2026-12');
    });

    test('prevents duplicate bill payment for the same billing period',
        () async {
      final bill = RecurringBill(
        id: 'bill_wifi',
        title: 'Fiber Internet',
        amountPaise: 79900,
        categoryId: 'cat_bills',
        dueDay: 10,
        frequency: BillFrequency.monthly,
        reminderDaysBefore: 1,
        isActive: true,
        createdAt: DateTime(2026, 12, 1),
      );
      await billRepo.addBill(bill);

      await markBillPaid(bill, paidAt: DateTime(2026, 12, 10));

      final paidBill = (await billRepo.getBillById('bill_wifi'))!;
      await expectLater(
        () => markBillPaid(paidBill, paidAt: DateTime(2026, 12, 11)),
        throwsA(isA<DuplicateBillPaymentException>()),
      );

      // Even if caller passes stale bill entity without lastPaidPeriod, DB
      // transaction + unique index still blocks duplicate payment.
      await expectLater(
        () => markBillPaid(bill, paidAt: DateTime(2026, 12, 11)),
        throwsA(isA<DuplicateBillPaymentException>()),
      );

      expect(
        await expenseRepo.watchMonthlyTotalPaise(2026, 12).first,
        79900,
      );
    });
  });
}

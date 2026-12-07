import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whatsmybudget/core/constants/app_constants.dart';
import 'package:whatsmybudget/core/database/app_database.dart';
import 'package:whatsmybudget/core/notifications/app_notification_scheduler.dart';
import 'package:whatsmybudget/core/notifications/notification_service.dart';
import 'package:whatsmybudget/core/utils/billing_period_utils.dart';
import 'package:whatsmybudget/features/quick_add/data/expense_repository_impl.dart';
import 'package:whatsmybudget/features/quick_add/domain/add_expense_use_case.dart';
import 'package:whatsmybudget/features/recurring_bills/data/recurring_bill_repository_impl.dart';
import 'package:whatsmybudget/features/recurring_bills/domain/mark_bill_paid_use_case.dart';
import 'package:whatsmybudget/features/recurring_bills/domain/recurring_bill.dart';
import 'package:whatsmybudget/features/settings/data/settings_repository_impl.dart';

class _MockNotificationService extends Mock implements NotificationService {}

void main() {
  late AppDatabase db;
  late _MockNotificationService mockNotifications;
  late SettingsRepositoryImpl settingsRepo;
  late ExpenseRepositoryImpl expenseRepo;
  late RecurringBillRepositoryImpl billRepo;
  late BillReminderCoordinator billCoordinator;
  late AppNotificationScheduler scheduler;

  setUpAll(() {
    registerFallbackValue(
      const NotificationChannelSpec(
        id: 'test',
        name: 'Test',
        description: 'Test',
      ),
    );
    registerFallbackValue(NotificationRepeatInterval.none);
  });

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    mockNotifications = _MockNotificationService();
    settingsRepo = SettingsRepositoryImpl(db);
    expenseRepo = ExpenseRepositoryImpl(db);
    billRepo = RecurringBillRepositoryImpl(db);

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

    billCoordinator = BillReminderCoordinator(
      notificationService: mockNotifications,
      billRepository: billRepo,
      settingsRepository: settingsRepo,
    );
    scheduler = AppNotificationScheduler(
      notificationService: mockNotifications,
      settingsRepository: settingsRepo,
      expenseRepository: expenseRepo,
      billReminderCoordinator: billCoordinator,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('AppNotificationScheduler & BillReminderCoordinator', () {
    test('builds weekly summary strictly from real database records',
        () async {
      final settings = await settingsRepo.getSettings();
      final now = DateTime(2026, 12, 2, 18, 0);

      final emptyMsg = await scheduler.buildWeeklySummaryMessage(
        settings: settings,
        now: now,
      );
      expect(emptyMsg, contains('No expenses recorded'));

      final addExpense = AddExpenseUseCase(expenseRepo);
      await addExpense(
        AddExpenseParams(
          categoryId: 'cat_food',
          amountPaise: 45000,
          transactionDate: DateTime(2026, 12, 1, 13, 0),
          description: 'Lunch',
        ),
      );
      await addExpense(
        AddExpenseParams(
          categoryId: 'cat_groceries',
          amountPaise: 120000,
          transactionDate: DateTime(2026, 12, 2, 10, 0),
          description: 'Market',
        ),
      );

      final msg = await scheduler.buildWeeklySummaryMessage(
        settings: settings,
        now: now,
      );
      expect(msg, contains('₹1,650'));
      expect(msg, contains('2 expenses'));
      expect(msg, contains('Top category: Groceries'));
    });

    test('schedules and cancels daily reminder at 9:00 PM based on settings',
        () async {
      final defaults = await settingsRepo.getSettings();
      expect(defaults.dailyReminderHour, 21);
      expect(defaults.dailyReminderMinute, 0);

      await scheduler.syncDailyReminder(defaults);
      verify(
        () => mockNotifications.scheduleNotification(
          id: AppConstants.dailyReminderNotificationId,
          channel: any(named: 'channel'),
          title: 'Daily Expense Check-in',
          body: "Don't forget to record today's expenses!",
          scheduledDate: any(named: 'scheduledDate'),
          repeat: NotificationRepeatInterval.daily,
          payload: 'daily_reminder',
        ),
      ).called(1);

      await scheduler.syncDailyReminder(
        defaults.copyWith(dailyReminderEnabled: false),
      );
      verify(
        () => mockNotifications.cancelNotification(
          AppConstants.dailyReminderNotificationId,
        ),
      ).called(1);
    });

    test('schedules both advance and due-date reminders for unpaid bills',
        () async {
      final futureDate = DateTime.now().add(const Duration(days: 5));
      final bill = RecurringBill(
        id: 'bill_power',
        title: 'Electricity',
        amountPaise: 185000,
        categoryId: 'cat_bills',
        dueDay: futureDate.day,
        frequency: BillFrequency.monthly,
        reminderDaysBefore: 1,
        isActive: true,
        createdAt: DateTime.now(),
      );

      await billCoordinator.syncBillReminder(bill);

      verify(
        () => mockNotifications.scheduleNotification(
          id: NotificationService.dueBillNotificationId('bill_power'),
          channel: any(named: 'channel'),
          title: 'Bill Due Today: Electricity',
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          repeat: NotificationRepeatInterval.none,
          payload: 'bill:bill_power',
        ),
      ).called(1);

      verify(
        () => mockNotifications.scheduleNotification(
          id: NotificationService.advanceBillNotificationId('bill_power'),
          channel: any(named: 'channel'),
          title: 'Upcoming Bill: Electricity',
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          repeat: NotificationRepeatInterval.none,
          payload: 'bill:bill_power',
        ),
      ).called(1);
    });
  });
}

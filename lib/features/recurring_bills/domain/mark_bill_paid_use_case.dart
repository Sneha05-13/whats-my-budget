import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/utils/billing_period_utils.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../settings/domain/app_settings.dart';
import '../../settings/domain/settings_repository.dart';
import '../domain/recurring_bill.dart';
import '../domain/recurring_bill_repository.dart';

/// Coordinates local notification scheduling, updates, and restoration
/// for recurring bills (both advance reminder and due-date reminder).
class BillReminderCoordinator {
  const BillReminderCoordinator({
    required this.notificationService,
    required this.billRepository,
    required this.settingsRepository,
  });

  final NotificationService notificationService;
  final RecurringBillRepository billRepository;
  final SettingsRepository settingsRepository;

  static const _billChannel = NotificationChannelSpec(
    id: AppConstants.billReminderChannelId,
    name: AppConstants.billReminderChannelName,
    description: AppConstants.billReminderChannelDescription,
    highImportance: true,
  );

  Future<void> syncBillReminder(RecurringBill bill) async {
    final settings = await settingsRepository.getSettings();
    await _syncSingleBill(bill, settings);
  }

  Future<void> cancelBillReminder(String billId) async {
    await notificationService.cancelNotification(
      NotificationService.advanceBillNotificationId(billId),
    );
    await notificationService.cancelNotification(
      NotificationService.dueBillNotificationId(billId),
    );
  }

  /// Cancels or reschedules reminders for all active bills (used on app
  /// launch, reboot restore, or settings updates).
  Future<void> syncAllReminders() async {
    final settings = await settingsRepository.getSettings();
    final bills = await billRepository.getActiveBills();
    for (final bill in bills) {
      await _syncSingleBill(bill, settings);
    }
  }

  Future<void> _syncSingleBill(
    RecurringBill bill,
    AppSettings settings,
  ) async {
    final advanceId = NotificationService.advanceBillNotificationId(bill.id);
    final dueId = NotificationService.dueBillNotificationId(bill.id);

    if (!settings.notificationsEnabled ||
        !settings.billRemindersEnabled ||
        !bill.isActive ||
        bill.reminderDaysBefore < 0) {
      await cancelBillReminder(bill.id);
      return;
    }

    final now = DateTime.now();
    final nextUnpaidDueDate = BillingPeriodUtils.nextDueDate(
      referenceDate: now,
      frequency: bill.frequency,
      dueDay: bill.dueDay,
      dueMonth: bill.dueMonth ?? bill.createdAt.month,
      lastPaidPeriod: bill.lastPaidPeriod,
    );

    final amountLabel = CurrencyFormatter.formatPaise(
      bill.amountPaise,
      symbol: settings.currencySymbol,
      locale: settings.locale,
    );

    // 1. Schedule due-date reminder on the actual due date.
    final dueTimestamp = DateTime(
      nextUnpaidDueDate.year,
      nextUnpaidDueDate.month,
      nextUnpaidDueDate.day,
      settings.reminderHour,
      settings.reminderMinute,
    );
    if (dueTimestamp.isAfter(now)) {
      await notificationService.scheduleNotification(
        id: dueId,
        channel: _billChannel,
        title: 'Bill Due Today: ${bill.title}',
        body: '$amountLabel is due today. Tap to mark paid once settled.',
        scheduledDate: dueTimestamp,
        payload: 'bill:${bill.id}',
      );
    } else {
      await notificationService.cancelNotification(dueId);
    }

    // 2. Schedule advance reminder (e.g., 1 day before) if configured.
    if (bill.reminderDaysBefore > 0) {
      final advanceDay = nextUnpaidDueDate.subtract(
        Duration(days: bill.reminderDaysBefore),
      );
      final advanceTimestamp = DateTime(
        advanceDay.year,
        advanceDay.month,
        advanceDay.day,
        settings.reminderHour,
        settings.reminderMinute,
      );

      if (advanceTimestamp.isAfter(now)) {
        final whenText = bill.reminderDaysBefore == 1
            ? 'due tomorrow'
            : 'due in ${bill.reminderDaysBefore} days';
        await notificationService.scheduleNotification(
          id: advanceId,
          channel: _billChannel,
          title: 'Upcoming Bill: ${bill.title}',
          body: '$amountLabel is $whenText.',
          scheduledDate: advanceTimestamp,
          payload: 'bill:${bill.id}',
        );
      } else {
        await notificationService.cancelNotification(advanceId);
      }
    } else {
      await notificationService.cancelNotification(advanceId);
    }
  }
}

/// Validates and executes an atomic bill payment, preventing duplicate
/// payments for the same billing period and refreshing the next reminder.
class MarkBillPaidUseCase {
  MarkBillPaidUseCase({
    required this.billRepository,
    required this.reminderCoordinator,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  final RecurringBillRepository billRepository;
  final BillReminderCoordinator reminderCoordinator;
  final Uuid _uuid;

  Future<void> call(RecurringBill bill, {DateTime? paidAt}) async {
    if (!bill.isActive) {
      throw const ValidationException(
        'Inactive bills cannot be marked as paid.',
      );
    }

    final now = paidAt ?? DateTime.now();
    final periodKey = BillingPeriodUtils.periodKeyForDate(
      now,
      bill.frequency,
    );

    if (bill.lastPaidPeriod == periodKey) {
      throw const DuplicateBillPaymentException();
    }

    await billRepository.markBillPaidAtomically(
      billId: bill.id,
      periodKey: periodKey,
      expenseId: _uuid.v4(),
      paidAt: now,
    );

    final updated = await billRepository.getBillById(bill.id);
    if (updated != null) {
      await reminderCoordinator.syncBillReminder(updated);
    }
  }
}

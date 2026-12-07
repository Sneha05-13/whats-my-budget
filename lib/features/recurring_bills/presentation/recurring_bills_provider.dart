import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/billing_period_utils.dart';
import '../../../shared/providers/core_providers.dart';
import '../domain/recurring_bill.dart';

final billsStreamProvider = StreamProvider<List<RecurringBillView>>((ref) {
  return ref.watch(recurringBillRepositoryProvider).watchBills();
});

class RecurringBillsController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> saveBill({
    String? existingId,
    required String title,
    required int amountPaise,
    required String categoryId,
    required int dueDay,
    int? dueMonth,
    required BillFrequency frequency,
    required int reminderDaysBefore,
    String? description,
    String? existingLastPaidPeriod,
    DateTime? existingCreatedAt,
    bool isActive = true,
  }) async {
    if (title.trim().isEmpty) {
      throw const ValidationException('Bill title is required.');
    }
    if (amountPaise <= 0) {
      throw const ValidationException('Amount must be greater than zero.');
    }

    final repo = ref.read(recurringBillRepositoryProvider);
    final coordinator = ref.read(billReminderCoordinatorProvider);
    final now = DateTime.now();
    final trimmedDesc = description?.trim();

    final bill = RecurringBill(
      id: existingId ?? const Uuid().v4(),
      title: title.trim(),
      amountPaise: amountPaise,
      categoryId: categoryId,
      dueDay: dueDay.clamp(1, 31),
      dueMonth: frequency == BillFrequency.yearly
          ? (dueMonth ?? now.month).clamp(1, 12)
          : null,
      frequency: frequency,
      reminderDaysBefore: reminderDaysBefore,
      isActive: isActive,
      lastPaidPeriod: existingLastPaidPeriod,
      createdAt: existingCreatedAt ?? now,
      description:
          (trimmedDesc == null || trimmedDesc.isEmpty) ? null : trimmedDesc,
    );

    if (existingId == null) {
      await repo.addBill(bill);
    } else {
      await repo.updateBill(bill);
    }

    await coordinator.syncBillReminder(bill);
  }

  Future<void> toggleBillActive(RecurringBill bill, bool isActive) async {
    final repo = ref.read(recurringBillRepositoryProvider);
    final coordinator = ref.read(billReminderCoordinatorProvider);

    await repo.setBillActive(bill.id, isActive);
    await coordinator.syncBillReminder(bill.copyWith(isActive: isActive));
  }

  Future<void> deleteBill(String billId) async {
    final repo = ref.read(recurringBillRepositoryProvider);
    final coordinator = ref.read(billReminderCoordinatorProvider);

    await repo.deleteBill(billId);
    await coordinator.cancelBillReminder(billId);
  }

  Future<void> markAsPaid(RecurringBill bill) async {
    await ref.read(markBillPaidUseCaseProvider)(bill);
  }
}

final recurringBillsControllerProvider =
    NotifierProvider<RecurringBillsController, AsyncValue<void>>(
  RecurringBillsController.new,
);

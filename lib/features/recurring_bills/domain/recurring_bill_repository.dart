import '../../quick_add/domain/expense.dart';
import 'recurring_bill.dart';

/// Repository contract for managing recurring fixed bills and atomic payments.
abstract class RecurringBillRepository {
  Stream<List<RecurringBillView>> watchBills({DateTime? now});

  Future<List<RecurringBill>> getActiveBills();

  Future<RecurringBill?> getBillById(String id);

  Future<void> addBill(RecurringBill bill);

  Future<void> updateBill(RecurringBill bill);

  Future<void> setBillActive(String id, bool isActive);

  Future<void> deleteBill(String id);

  /// Atomically marks [billId] paid for [periodKey] and creates its linked
  /// expense record inside a single database transaction.
  Future<Expense> markBillPaidAtomically({
    required String billId,
    required String periodKey,
    required String expenseId,
    required DateTime paidAt,
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/notifications/app_notification_scheduler.dart';
import '../../core/notifications/local_notification_service.dart';
import '../../core/notifications/notification_service.dart';
import '../../features/categories/data/category_repository_impl.dart';
import '../../features/categories/domain/category.dart';
import '../../features/categories/domain/category_repository.dart';
import '../../features/categories/domain/get_categories_use_case.dart';
import '../../features/quick_add/data/expense_repository_impl.dart';
import '../../features/quick_add/domain/add_expense_use_case.dart';
import '../../features/quick_add/domain/expense_repository.dart';
import '../../features/quick_add/domain/update_expense_use_case.dart';
import '../../features/recurring_bills/data/recurring_bill_repository_impl.dart';
import '../../features/recurring_bills/domain/mark_bill_paid_use_case.dart';
import '../../features/recurring_bills/domain/recurring_bill_repository.dart';
import '../../features/settings/data/settings_repository_impl.dart';
import '../../features/settings/domain/app_settings.dart';
import '../../features/settings/domain/settings_repository.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Verifies the local Drift/SQLite database opens and executes queries cleanly
/// without deleting or resetting existing user records.
final databaseReadyProvider = FutureProvider<void>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  await db.customSelect('SELECT 1').get();
  await ref.read(settingsRepositoryProvider).getSettings();
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return LocalNotificationService();
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepositoryImpl(ref.watch(appDatabaseProvider));
});

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepositoryImpl(ref.watch(appDatabaseProvider));
});

final recurringBillRepositoryProvider =
    Provider<RecurringBillRepository>((ref) {
  return RecurringBillRepositoryImpl(ref.watch(appDatabaseProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl(ref.watch(appDatabaseProvider));
});

final billReminderCoordinatorProvider =
    Provider<BillReminderCoordinator>((ref) {
  return BillReminderCoordinator(
    notificationService: ref.watch(notificationServiceProvider),
    billRepository: ref.watch(recurringBillRepositoryProvider),
    settingsRepository: ref.watch(settingsRepositoryProvider),
  );
});

final appNotificationSchedulerProvider =
    Provider<AppNotificationScheduler>((ref) {
  return AppNotificationScheduler(
    notificationService: ref.watch(notificationServiceProvider),
    settingsRepository: ref.watch(settingsRepositoryProvider),
    expenseRepository: ref.watch(expenseRepositoryProvider),
    billReminderCoordinator: ref.watch(billReminderCoordinatorProvider),
  );
});

final getCategoriesUseCaseProvider = Provider<GetCategoriesUseCase>((ref) {
  return GetCategoriesUseCase(ref.watch(categoryRepositoryProvider));
});

final addExpenseUseCaseProvider = Provider<AddExpenseUseCase>((ref) {
  return AddExpenseUseCase(ref.watch(expenseRepositoryProvider));
});

final updateExpenseUseCaseProvider = Provider<UpdateExpenseUseCase>((ref) {
  return UpdateExpenseUseCase(ref.watch(expenseRepositoryProvider));
});

final deleteExpenseUseCaseProvider = Provider<DeleteExpenseUseCase>((ref) {
  return DeleteExpenseUseCase(ref.watch(expenseRepositoryProvider));
});

final markBillPaidUseCaseProvider = Provider<MarkBillPaidUseCase>((ref) {
  return MarkBillPaidUseCase(
    billRepository: ref.watch(recurringBillRepositoryProvider),
    reminderCoordinator: ref.watch(billReminderCoordinatorProvider),
  );
});

final appSettingsProvider = StreamProvider<AppSettings>((ref) {
  return ref.watch(settingsRepositoryProvider).watchSettings();
});

final activeCategoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(getCategoriesUseCaseProvider).watchActive();
});

final allCategoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(getCategoriesUseCaseProvider).watchAll();
});

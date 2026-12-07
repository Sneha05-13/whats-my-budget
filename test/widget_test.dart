import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whatsmybudget/app.dart';
import 'package:whatsmybudget/core/database/app_database.dart';
import 'package:whatsmybudget/core/notifications/notification_service.dart';
import 'package:whatsmybudget/shared/providers/core_providers.dart';

class _FakeNotificationService implements NotificationService {
  @override
  Future<bool> areNotificationsEnabled() async => true;

  @override
  Future<void> cancelAll() async {}

  @override
  Future<void> cancelNotification(int id) async {}

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> scheduleNotification({
    required int id,
    required NotificationChannelSpec channel,
    required String title,
    required String body,
    required DateTime scheduledDate,
    NotificationRepeatInterval repeat = NotificationRepeatInterval.none,
    String? payload,
  }) async {}

  @override
  Future<void> showNotification({
    required int id,
    required NotificationChannelSpec channel,
    required String title,
    required String body,
    String? payload,
  }) async {}
}

void main() {
  testWidgets('3-tap Quick Add persists expense and updates Dashboard',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase.forTesting(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(
            _FakeNotificationService(),
          ),
        ],
        child: const WhatsMyBudgetApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Verify 4 persistent bottom navigation destinations exist.
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Quick Add'), findsOneWidget);
    expect(find.text('Bills'), findsOneWidget);
    expect(find.text('Insights'), findsOneWidget);

    // Navigate to Quick Add
    await tester.tap(find.text('Quick Add'));
    await tester.pumpAndSettle();

    // Tap 1: Select category (Food)
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();

    // Tap 2: Select predefined amount (₹200)
    await tester.ensureVisible(find.text('₹200'));
    await tester.tap(find.text('₹200'));
    await tester.pumpAndSettle();

    // Tap 3: Save Expense
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();

    // Return Home and confirm Dashboard reflects ₹200
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(find.text('₹200'), findsWidgets);

    // Unmount widget tree cleanly, then close the in-memory database.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.runAsync(db.close);
  });

  testWidgets('Dashboard renders cleanly on wide desktop/web viewport',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase.forTesting(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(
            _FakeNotificationService(),
          ),
        ],
        child: const WhatsMyBudgetApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('WhatsMyBudget'), findsOneWidget);
    expect(find.text('Monthly Spending'), findsOneWidget);
    expect(find.text('3-Tap Quick Add'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.runAsync(db.close);
  });

  testWidgets(
      'Shows error UI with Retry on database init failure and recovers to Dashboard',
      (WidgetTester tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    var shouldFail = true;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(
            _FakeNotificationService(),
          ),
          databaseReadyProvider.overrideWith((ref) async {
            if (shouldFail) {
              throw Exception('Simulated DB failure');
            }
          }),
        ],
        child: const WhatsMyBudgetApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.textContaining('Simulated DB failure'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();

    expect(find.text('WhatsMyBudget'), findsOneWidget);
    expect(find.text('Monthly Spending'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.runAsync(db.close);
  });
}

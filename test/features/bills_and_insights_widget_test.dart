import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whatsmybudget/app.dart';
import 'package:whatsmybudget/core/database/app_database.dart';
import 'package:whatsmybudget/core/notifications/notification_service.dart';
import 'package:whatsmybudget/shared/providers/core_providers.dart';

class _FakeNotificationService implements NotificationService {
  int scheduleCalls = 0;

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
  }) async {
    scheduleCalls += 1;
  }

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
  testWidgets(
      'Bills add -> mark paid -> updates Insights & Dashboard + Settings',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final fakeNotifications = _FakeNotificationService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(fakeNotifications),
        ],
        child: const WhatsMyBudgetApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Bills tab
    await tester.tap(find.text('Bills'));
    await tester.pumpAndSettle();
    expect(find.text('No recurring bills yet'), findsOneWidget);

    // Open Add Bill modal
    await tester.tap(find.text('Add First Bill'));
    await tester.pumpAndSettle();

    // Enter bill title & amount
    await tester.enterText(
      find.widgetWithText(TextField, 'Bill Title'),
      'City Water',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Amount'),
      '450',
    );
    await tester.tap(find.text('Add Bill').last);
    await tester.pumpAndSettle();

    expect(find.text('City Water'), findsOneWidget);
    expect(find.text('₹450'), findsWidgets);

    // Mark bill as Paid
    await tester.tap(find.text('Mark Paid'));
    await tester.pumpAndSettle();

    // Verify Mark Paid button disappears once paid
    expect(find.text('Mark Paid'), findsNothing);

    // Verify Insights shows the linked ₹450 transaction in History
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('City Water'), findsOneWidget);

    // Verify Settings screen opens from Home
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Monthly Budget'), findsOneWidget);
    expect(find.text('Manage Categories'), findsOneWidget);
    expect(find.text('Notification Settings'), findsOneWidget);

    await tester.tap(find.text('Notification Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Bill Reminders'), findsOneWidget);
    expect(find.text('Budget Alerts'), findsOneWidget);
    expect(find.text('Daily Expense Reminder'), findsOneWidget);
    expect(find.text('Weekly Financial Summary'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.runAsync(db.close);
  });
}

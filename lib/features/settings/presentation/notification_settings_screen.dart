import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/notification_permission_helper.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/wb_card.dart';
import '../../../core/widgets/wb_error_state.dart';
import '../../../core/widgets/wb_loading_state.dart';
import '../../../shared/providers/core_providers.dart';
import '../domain/app_settings.dart';
import 'settings_provider.dart';

class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  static const _weekdays = <({int value, String label})>[
    (value: DateTime.monday, label: 'Monday'),
    (value: DateTime.tuesday, label: 'Tuesday'),
    (value: DateTime.wednesday, label: 'Wednesday'),
    (value: DateTime.thursday, label: 'Thursday'),
    (value: DateTime.friday, label: 'Friday'),
    (value: DateTime.saturday, label: 'Saturday'),
    (value: DateTime.sunday, label: 'Sunday'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(appSettingsProvider);
    final permissionAsync = ref.watch(notificationPermissionStatusProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
      ),
      body: WbResponsiveBody(
        child: settingsAsync.when(
          loading: () => const WbLoadingState(),
          error: (err, _) => WbErrorState(message: err.toString()),
          data: (settings) {
            final osGranted = permissionAsync.value ?? true;
            final controller = ref.read(settingsControllerProvider.notifier);

            final billTime = TimeOfDay(
              hour: settings.reminderHour,
              minute: settings.reminderMinute,
            ).format(context);

            final dailyTime = TimeOfDay(
              hour: settings.dailyReminderHour,
              minute: settings.dailyReminderMinute,
            ).format(context);

            final weeklyTime = TimeOfDay(
              hour: settings.weeklySummaryHour,
              minute: settings.weeklySummaryMinute,
            ).format(context);

            final weekdayLabel = _weekdays
                .firstWhere(
                  (w) => w.value == settings.weeklySummaryWeekday,
                  orElse: () => _weekdays.last,
                )
                .label;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (!osGranted) ...[
                  _PermissionBanner(
                    onAllowTap: () async {
                      final granted = await NotificationPermissionHelper
                          .ensureWithRationale(context, ref);
                      ref.invalidate(notificationPermissionStatusProvider);
                      if (granted) {
                        await ref
                            .read(appNotificationSchedulerProvider)
                            .syncAllNotifications();
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                WbCard(
                  padding: EdgeInsets.zero,
                  child: SwitchListTile(
                    secondary: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.notifications_active_outlined,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                    title: const Text('Enable Notifications'),
                    subtitle: const Text(
                      'Master switch for all local WhatsMyBudget reminders',
                    ),
                    value: settings.notificationsEnabled,
                    onChanged: (enabled) async {
                      if (enabled) {
                        await NotificationPermissionHelper.ensureWithRationale(
                          context,
                          ref,
                        );
                      }
                      await controller.toggleNotifications(enabled);
                    },
                  ),
                ),
                const SizedBox(height: 20),
                Text('Notification Categories', style: theme.textTheme.titleSmall),
                const SizedBox(height: 10),
                WbCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: const Icon(Icons.receipt_long_outlined),
                        title: const Text('Bill Reminders'),
                        subtitle: const Text(
                          '1 day before & on due dates for unpaid bills',
                        ),
                        value: settings.notificationsEnabled &&
                            settings.billRemindersEnabled,
                        onChanged: settings.notificationsEnabled
                            ? (val) => controller.toggleBillReminders(val)
                            : null,
                      ),
                      ListTile(
                        enabled: settings.notificationsEnabled &&
                            settings.billRemindersEnabled,
                        leading: const SizedBox(width: 24),
                        title: const Text('Bill Reminder Time'),
                        subtitle: Text('$billTime (configurable per bill too)'),
                        trailing: const Icon(Icons.schedule_rounded),
                        onTap: settings.notificationsEnabled &&
                                settings.billRemindersEnabled
                            ? () => _pickBillTime(context, ref, settings)
                            : null,
                      ),
                      const Divider(indent: 16, endIndent: 16),
                      SwitchListTile(
                        secondary: const Icon(Icons.pie_chart_outline_rounded),
                        title: const Text('Budget Alerts'),
                        subtitle: const Text(
                          'Warn at 80% and 100% of monthly or category budgets',
                        ),
                        value: settings.notificationsEnabled &&
                            settings.budgetAlertsEnabled,
                        onChanged: settings.notificationsEnabled
                            ? (val) => controller.toggleBudgetAlerts(val)
                            : null,
                      ),
                      const Divider(indent: 16, endIndent: 16),
                      SwitchListTile(
                        secondary: const Icon(Icons.today_rounded),
                        title: const Text('Daily Expense Reminder'),
                        subtitle: const Text(
                          "\"Don't forget to record today's expenses!\"",
                        ),
                        value: settings.notificationsEnabled &&
                            settings.dailyReminderEnabled,
                        onChanged: settings.notificationsEnabled
                            ? (val) => controller.toggleDailyReminder(val)
                            : null,
                      ),
                      ListTile(
                        enabled: settings.notificationsEnabled &&
                            settings.dailyReminderEnabled,
                        leading: const SizedBox(width: 24),
                        title: const Text('Daily Reminder Time'),
                        subtitle: Text(dailyTime),
                        trailing: const Icon(Icons.schedule_rounded),
                        onTap: settings.notificationsEnabled &&
                                settings.dailyReminderEnabled
                            ? () => _pickDailyTime(context, ref, settings)
                            : null,
                      ),
                      const Divider(indent: 16, endIndent: 16),
                      SwitchListTile(
                        secondary: const Icon(Icons.insights_rounded),
                        title: const Text('Weekly Financial Summary'),
                        subtitle: Text(
                          'Every $weekdayLabel at $weeklyTime from real expense records',
                        ),
                        value: settings.notificationsEnabled &&
                            settings.weeklySummaryEnabled,
                        onChanged: settings.notificationsEnabled
                            ? (val) => controller.toggleWeeklySummary(val)
                            : null,
                      ),
                      ListTile(
                        enabled: settings.notificationsEnabled &&
                            settings.weeklySummaryEnabled,
                        leading: const SizedBox(width: 24),
                        title: const Text('Summary Schedule'),
                        subtitle: Text('$weekdayLabel • $weeklyTime'),
                        trailing: const Icon(Icons.edit_calendar_rounded),
                        onTap: settings.notificationsEnabled &&
                                settings.weeklySummaryEnabled
                            ? () =>
                                _pickWeeklySchedule(context, ref, settings)
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                WbCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verify on This Device',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Send an immediate local notification through Android to verify delivery.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final granted = await NotificationPermissionHelper
                              .ensureWithRationale(context, ref);
                          ref.invalidate(notificationPermissionStatusProvider);
                          if (!granted) return;
                          await controller.sendTestNotification();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Test notification sent!'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.notifications_outlined),
                        label: const Text('Send Test Notification'),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _pickBillTime(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.reminderHour,
        minute: settings.reminderMinute,
      ),
    );
    if (picked != null) {
      await ref
          .read(settingsControllerProvider.notifier)
          .updateReminderTime(hour: picked.hour, minute: picked.minute);
    }
  }

  Future<void> _pickDailyTime(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.dailyReminderHour,
        minute: settings.dailyReminderMinute,
      ),
    );
    if (picked != null) {
      await ref
          .read(settingsControllerProvider.notifier)
          .updateDailyReminderTime(hour: picked.hour, minute: picked.minute);
    }
  }

  Future<void> _pickWeeklySchedule(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    var selectedWeekday = settings.weeklySummaryWeekday;
    var selectedTime = TimeOfDay(
      hour: settings.weeklySummaryHour,
      minute: settings.weeklySummaryMinute,
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Weekly Summary Schedule'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: selectedWeekday,
                decoration: const InputDecoration(labelText: 'Day of Week'),
                items: _weekdays
                    .map(
                      (w) => DropdownMenuItem(
                        value: w.value,
                        child: Text(w.label),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => selectedWeekday = val);
                },
              ),
              const SizedBox(height: 14),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Time'),
                subtitle: Text(selectedTime.format(ctx)),
                trailing: const Icon(Icons.schedule_rounded),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: ctx,
                    initialTime: selectedTime,
                  );
                  if (picked != null) {
                    setState(() => selectedTime = picked);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      await ref
          .read(settingsControllerProvider.notifier)
          .updateWeeklySummarySchedule(
            weekday: selectedWeekday,
            hour: selectedTime.hour,
            minute: selectedTime.minute,
          );
    }
  }
}

class _PermissionBanner extends StatelessWidget {
  const _PermissionBanner({required this.onAllowTap});

  final VoidCallback onAllowTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return WbCard(
      color: AppColors.warningSurface,
      borderColor: AppColors.warning.withValues(alpha: 0.4),
      hasShadow: false,
      child: Row(
        children: [
          const Icon(
            Icons.notifications_off_outlined,
            color: AppColors.warning,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notifications disabled',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppColors.primaryText,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Grant notification permission to receive bill and budget reminders.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.primaryText),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: onAllowTap,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: const Text('Allow'),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/core_providers.dart';

/// Requests Android 13+ notification permission after explaining why
/// WhatsMyBudget uses local notifications. Handles denial gracefully.
class NotificationPermissionHelper {
  const NotificationPermissionHelper._();

  static Future<bool> ensureWithRationale(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final service = ref.read(notificationServiceProvider);
    final alreadyEnabled = await service.areNotificationsEnabled();
    if (alreadyEnabled) return true;
    if (!context.mounted) return false;

    final shouldAsk = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.notifications_active_outlined,
          color: Theme.of(ctx).colorScheme.primary,
          size: 32,
        ),
        title: const Text('Stay on Top of Bills & Budgets'),
        content: const Text(
          'WhatsMyBudget sends 100% offline local notifications for:\n\n'
          '• Bill reminders (1 day before & on due dates)\n'
          '• Budget alerts (80% & 100% thresholds)\n'
          '• Optional daily expense check-ins\n'
          '• Weekly spending summaries\n\n'
          'Your financial data never leaves your phone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Not Now'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Allow'),
          ),
        ],
      ),
    );

    if (shouldAsk != true) return false;
    final granted = await service.requestPermissions();

    if (!granted && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Notifications were not enabled. You can allow them anytime in Android App Settings.',
            ),
          ),
        );
    }

    return granted;
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/wb_card.dart';
import '../../../core/widgets/wb_error_state.dart';
import '../../../core/widgets/wb_loading_state.dart';
import '../../../shared/providers/core_providers.dart';
import '../domain/app_settings.dart';
import 'settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(appSettingsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: WbResponsiveBody(
        child: settingsAsync.when(
        loading: () => const WbLoadingState(),
        error: (err, _) => WbErrorState(message: err.toString()),
        data: (settings) {
          final budgetLabel = settings.monthlyBudgetPaise > 0
              ? CurrencyFormatter.formatPaise(
                  settings.monthlyBudgetPaise,
                  symbol: settings.currencySymbol,
                  locale: settings.locale,
                )
              : 'Not set';

          final activeChannels = [
            settings.billRemindersEnabled,
            settings.budgetAlertsEnabled,
            settings.dailyReminderEnabled,
            settings.weeklySummaryEnabled,
          ].where((e) => e).length;

          final notificationStatus = settings.notificationsEnabled
              ? '$activeChannels of 4 alert types active'
              : 'Paused';

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Text('Preferences', style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              WbCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.currency_exchange_rounded),
                      title: const Text('Currency'),
                      subtitle: Text(
                        '${settings.currencyCode} (${settings.currencySymbol})',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _pickCurrency(context, ref, settings),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      leading: const Icon(Icons.account_balance_wallet_outlined),
                      title: const Text('Monthly Budget'),
                      subtitle: Text(budgetLabel),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _editBudget(context, ref, settings),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      leading: const Icon(Icons.palette_outlined),
                      title: const Text('Theme'),
                      subtitle: Text(settings.themePreference.label),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _pickTheme(context, ref, settings),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      leading: const Icon(Icons.category_outlined),
                      title: const Text('Manage Categories'),
                      subtitle: const Text('Add or toggle expense categories'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/categories'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text('Notifications', style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              WbCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Notification Settings'),
                  subtitle: Text(notificationStatus),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/settings/notifications'),
                ),
              ),
              const SizedBox(height: 22),
              Text('About', style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              const WbCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WhatsMyBudget',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '100% offline-first personal expense & fixed bill tracker. '
                      'All financial data stays securely on your device.',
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

  Future<void> _pickCurrency(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Select Currency',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              for (final preset in AppConstants.currencyPresets)
                ListTile(
                  leading: CircleAvatar(child: Text(preset.symbol)),
                  title: Text(preset.name),
                  subtitle: Text(preset.code),
                  trailing: preset.code == settings.currencyCode
                      ? const Icon(Icons.check_circle_rounded)
                      : null,
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    await ref
                        .read(settingsControllerProvider.notifier)
                        .updateCurrency(
                          code: preset.code,
                          symbol: preset.symbol,
                        );
                  },
                ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Future<void> _editBudget(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final controller = TextEditingController(
      text: settings.monthlyBudgetPaise > 0
          ? CurrencyFormatter.toEditableMajor(settings.monthlyBudgetPaise)
          : '',
    );

    final result = await showDialog<int?>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Monthly Budget'),
          content: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              prefixText: '${settings.currencySymbol} ',
              hintText: 'e.g. 25000 (leave empty to clear)',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(0),
              child: const Text('Clear'),
            ),
            FilledButton(
              onPressed: () {
                final raw = controller.text.trim();
                if (raw.isEmpty) {
                  Navigator.of(ctx).pop(0);
                  return;
                }
                final parsed = CurrencyFormatter.parseMajorToPaise(
                  raw,
                  allowZero: true,
                );
                if (parsed == null) return;
                Navigator.of(ctx).pop(parsed);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      await ref
          .read(settingsControllerProvider.notifier)
          .updateMonthlyBudget(result);
    }
  }

  Future<void> _pickTheme(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final pref in AppThemePreference.values)
                ListTile(
                  title: Text(pref.label),
                  trailing: pref == settings.themePreference
                      ? const Icon(Icons.check_circle_rounded)
                      : null,
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    await ref
                        .read(settingsControllerProvider.notifier)
                        .updateThemePreference(pref);
                  },
                ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }
}

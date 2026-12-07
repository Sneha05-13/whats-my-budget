import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/wb_error_state.dart';
import 'core/widgets/wb_loading_state.dart';
import 'shared/navigation/app_router.dart';
import 'shared/providers/core_providers.dart';

class WhatsMyBudgetApp extends ConsumerStatefulWidget {
  const WhatsMyBudgetApp({super.key});

  @override
  ConsumerState<WhatsMyBudgetApp> createState() => _WhatsMyBudgetAppState();
}

class _WhatsMyBudgetAppState extends ConsumerState<WhatsMyBudgetApp> {
  bool _didBootstrapNotifications = false;

  void _scheduleNotificationBootstrap() {
    if (_didBootstrapNotifications) return;
    _didBootstrapNotifications = true;
    Future.microtask(_bootstrapNotifications);
  }

  Future<void> _bootstrapNotifications() async {
    try {
      await ref.read(notificationServiceProvider).initialize();
      await ref.read(appNotificationSchedulerProvider).syncAllNotifications();
    } catch (e) {
      debugPrint('Notification bootstrap skipped: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final dbReadyAsync = ref.watch(databaseReadyProvider);
    final settings = ref.watch(appSettingsProvider).value;
    final themeMode = settings?.themePreference.themeMode ?? ThemeMode.light;

    return dbReadyAsync.when(
      loading: () => MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.light,
        home: const Scaffold(
          body: WbLoadingState(message: 'Opening local database...'),
        ),
      ),
      error: (err, _) => MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.light,
        home: Scaffold(
          body: WbErrorState(
            message: 'Unable to initialize your local database: $err',
            onRetry: () {
              ref.invalidate(appDatabaseProvider);
              ref.invalidate(databaseReadyProvider);
            },
          ),
        ),
      ),
      data: (_) {
        _scheduleNotificationBootstrap();
        final router = ref.watch(appRouterProvider);
        return MaterialApp.router(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          routerConfig: router,
        );
      },
    );
  }
}

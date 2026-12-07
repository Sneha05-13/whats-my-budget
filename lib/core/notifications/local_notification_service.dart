import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../constants/app_constants.dart';
import 'notification_service.dart';

/// Cross-platform implementation of [NotificationService] backed by
/// `flutter_local_notifications` and `timezone`.
class LocalNotificationService implements NotificationService {
  LocalNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const List<NotificationChannelSpec> _channels =
      <NotificationChannelSpec>[
    NotificationChannelSpec(
      id: AppConstants.billReminderChannelId,
      name: AppConstants.billReminderChannelName,
      description: AppConstants.billReminderChannelDescription,
      highImportance: true,
    ),
    NotificationChannelSpec(
      id: AppConstants.budgetAlertChannelId,
      name: AppConstants.budgetAlertChannelName,
      description: AppConstants.budgetAlertChannelDescription,
      highImportance: true,
    ),
    NotificationChannelSpec(
      id: AppConstants.dailyReminderChannelId,
      name: AppConstants.dailyReminderChannelName,
      description: AppConstants.dailyReminderChannelDescription,
      highImportance: false,
    ),
    NotificationChannelSpec(
      id: AppConstants.weeklySummaryChannelId,
      name: AppConstants.weeklySummaryChannelName,
      description: AppConstants.weeklySummaryChannelDescription,
      highImportance: false,
    ),
  ];

  @override
  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    _configureLocalTimezone();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const linuxSettings = LinuxInitializationSettings(
      defaultActionName: 'Open WhatsMyBudget',
    );
    const windowsSettings = WindowsInitializationSettings(
      appName: AppConstants.appName,
      appUserModelId: 'com.whatsmybudget.whatsmybudget',
      guid: '8f1c3d94-41d2-4e7a-9b2f-2c91a4e87011',
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
      linux: linuxSettings,
      windows: windowsSettings,
    );

    try {
      await _plugin.initialize(settings: initSettings);
      await _createAndroidNotificationChannels();
      _initialized = true;
    } catch (e) {
      debugPrint('Notification initialization skipped or failed: $e');
    }
  }

  Future<void> _createAndroidNotificationChannels() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return;

    for (final spec in _channels) {
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          spec.id,
          spec.name,
          description: spec.description,
          importance:
              spec.highImportance ? Importance.high : Importance.defaultImportance,
        ),
      );
    }
  }

  @override
  Future<bool> areNotificationsEnabled() async {
    await initialize();
    if (kIsWeb) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return await androidPlugin?.areNotificationsEnabled() ?? false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestPermissions() async {
    await initialize();
    if (kIsWeb) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        if (androidPlugin == null) return false;

        // Only request POST_NOTIFICATIONS (no unnecessary exact-alarm prompt).
        return await androidPlugin.requestNotificationsPermission() ?? false;
      }

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        return await iosPlugin?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }

      if (defaultTargetPlatform == TargetPlatform.macOS) {
        final macPlugin = _plugin.resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin>();
        return await macPlugin?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
    } catch (e) {
      debugPrint('Permission request error: $e');
      return false;
    }

    return true;
  }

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
    await initialize();
    if (!_initialized || kIsWeb) return;
    if (defaultTargetPlatform == TargetPlatform.linux) return;

    final now = DateTime.now();
    if (!scheduledDate.isAfter(now)) return;

    final tzDate = tz.TZDateTime.fromMillisecondsSinceEpoch(
      tz.local,
      scheduledDate.millisecondsSinceEpoch,
    );

    final matchComponents = switch (repeat) {
      NotificationRepeatInterval.none => null,
      NotificationRepeatInterval.daily => DateTimeComponents.time,
      NotificationRepeatInterval.weekly =>
        DateTimeComponents.dayOfWeekAndTime,
    };

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzDate,
        notificationDetails: _buildDetails(channel),
        // Reliable scheduling on Android 13/14+ without requiring exact alarms.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: matchComponents,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Notification scheduling failed (id=$id): $e');
    }
  }

  @override
  Future<void> showNotification({
    required int id,
    required NotificationChannelSpec channel,
    required String title,
    required String body,
    String? payload,
  }) async {
    await initialize();
    if (!_initialized || kIsWeb) return;
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _buildDetails(channel),
        payload: payload,
      );
    } catch (e) {
      debugPrint('Show notification failed (id=$id): $e');
    }
  }

  NotificationDetails _buildDetails(NotificationChannelSpec channel) {
    final androidDetails = AndroidNotificationDetails(
      channel.id,
      channel.name,
      channelDescription: channel.description,
      importance:
          channel.highImportance ? Importance.high : Importance.defaultImportance,
      priority: channel.highImportance ? Priority.high : Priority.defaultPriority,
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const windowsDetails = WindowsNotificationDetails(
      scenario: WindowsNotificationScenario.reminder,
    );

    return NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
      windows: windowsDetails,
    );
  }

  @override
  Future<void> cancelNotification(int id) async {
    if (!_initialized || kIsWeb) return;
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('Failed to cancel notification $id: $e');
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!_initialized || kIsWeb) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('Failed to cancel all notifications: $e');
    }
  }

  void _configureLocalTimezone() {
    try {
      final now = DateTime.now();
      final offsetMs = now.timeZoneOffset.inMilliseconds;
      for (final location in tz.timeZoneDatabase.locations.values) {
        final tzNow = tz.TZDateTime.fromMillisecondsSinceEpoch(
          location,
          now.millisecondsSinceEpoch,
        );
        if (tzNow.timeZoneOffset.inMilliseconds == offsetMs) {
          tz.setLocalLocation(location);
          return;
        }
      }
    } catch (_) {
      // Fall back to UTC; TZDateTime.fromMillisecondsSinceEpoch preserves epoch.
    }
  }
}

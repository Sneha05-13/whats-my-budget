/// Abstract notification service interface so platform implementations
/// (Android/iOS/macOS/Windows/Web) stay decoupled from business logic.
enum NotificationRepeatInterval {
  none,
  daily,
  weekly,
}

class NotificationChannelSpec {
  const NotificationChannelSpec({
    required this.id,
    required this.name,
    required this.description,
    this.highImportance = true,
  });

  final String id;
  final String name;
  final String description;
  final bool highImportance;
}

abstract class NotificationService {
  Future<void> initialize();

  /// Checks whether system notifications are currently permitted without
  /// triggering a system prompt.
  Future<bool> areNotificationsEnabled();

  /// Requests OS notification permission (`POST_NOTIFICATIONS` on Android 13+).
  Future<bool> requestPermissions();

  /// Schedules a local notification using the given [channel] and [id].
  Future<void> scheduleNotification({
    required int id,
    required NotificationChannelSpec channel,
    required String title,
    required String body,
    required DateTime scheduledDate,
    NotificationRepeatInterval repeat = NotificationRepeatInterval.none,
    String? payload,
  });

  /// Displays an immediate local notification (used for threshold alerts or tests).
  Future<void> showNotification({
    required int id,
    required NotificationChannelSpec channel,
    required String title,
    required String body,
    String? payload,
  });

  /// Cancels a scheduled or active notification by integer [id].
  Future<void> cancelNotification(int id);

  /// Cancels all scheduled notifications.
  Future<void> cancelAll();

  /// Deterministic 32-bit positive notification ID from any stable key.
  static int notificationIdForKey(String key) {
    var hash = 0x811c9dc5;
    for (final codeUnit in key.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  static int advanceBillNotificationId(String billId) =>
      notificationIdForKey('bill:$billId:advance');

  static int dueBillNotificationId(String billId) =>
      notificationIdForKey('bill:$billId:due');
}

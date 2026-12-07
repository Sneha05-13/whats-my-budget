import 'app_settings.dart';

/// Repository contract for persisted user preferences.
abstract class SettingsRepository {
  Stream<AppSettings> watchSettings();

  Future<AppSettings> getSettings();

  Future<void> updateSettings(AppSettings settings);
}

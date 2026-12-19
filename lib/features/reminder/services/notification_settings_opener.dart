import 'package:app_settings/app_settings.dart';

/// Kontrak untuk membuka halaman Notification Settings aplikasi.
///
/// Dibuat sebagai interface agar kartu izin bisa dites tanpa memanggil
/// plugin platform.
abstract class NotificationSettingsOpener {
  Future<void> openNotificationSettings();
}

class AppSettingsNotificationOpener implements NotificationSettingsOpener {
  const AppSettingsNotificationOpener();

  @override
  Future<void> openNotificationSettings() {
    return AppSettings.openAppSettings(type: AppSettingsType.notification);
  }
}

import 'package:app_settings/app_settings.dart';

// Kontrak untuk membuka halaman pengaturan notifikasi milik aplikasi.
// Sengaja dipisahkan menjadi kelas abstrak supaya kartu izin bisa diuji tanpa harus memanggil plugin platform.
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

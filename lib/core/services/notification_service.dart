import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  NotificationService._();

  static final instance = NotificationService._();

  // Menyimpan data notifikasi yang terakhir diketuk pengguna agar HomeScreen tahu harus berpindah tab.
  final ValueNotifier<String?> tappedPayload = ValueNotifier<String?>(null);

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        tappedPayload.value = response.payload;
      },
    );

    // Bagian ini menangani kondisi ketika aplikasi sedang tertutup lalu dibuka langsung dari ketukan notifikasi.
    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      tappedPayload.value = launchDetails?.notificationResponse?.payload;
    }

    _initialized = true;
  }

  Future<bool> requestPermission() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      // Kalau plugin platform belum tersedia, misalnya saat pengujian berjalan, kita anggap izinnya belum aktif.
      return false;
    }
  }

  // Memeriksa status izin notifikasi saat ini tanpa memunculkan dialog sistem, dan mengembalikan false kalau belum diizinkan.
  Future<bool> areNotificationsEnabled() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.areNotificationsEnabled() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> showLimitExceeded({
    required int id,
    required String appName,
    required int usageMinutes,
    required int limitMinutes,
  }) async {
    final overMinutes = usageMinutes - limitMinutes;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'screen_time_limit',
        'Screen time reminders',
        channelDescription: 'Peringatan ketika batas screen time terlewati.',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    await _plugin.show(
      id: id,
      title: 'Waktunya berhenti scrolling',
      body:
          '$appName sudah dipakai $usageMinutes menit, lewat $overMinutes '
          'menit dari batas $limitMinutes menit.',
      notificationDetails: details,
      payload: appName,
    );
  }
}

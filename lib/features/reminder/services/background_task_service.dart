import 'package:scrollless/core/bootstrap/app_bootstrap.dart';
import 'package:workmanager/workmanager.dart';

class BackgroundTaskService {
  const BackgroundTaskService._();

  static Future<void> registerLimitCheck() {
    return Workmanager().registerPeriodicTask(
      'scrollless-periodic-limit-check',
      backgroundLimitCheckTask,
      frequency: const Duration(minutes: 15),
      // Kita memilih kebijakan keep supaya membuka aplikasi tidak mengulang jadwal dan menunda pemeriksaan.
      // Kalau memakai update, setiap kali aplikasi dibuka jadwalnya selalu mundur lima belas menit lagi.
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  }
}

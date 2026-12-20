import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/services/notification_service.dart';
import 'package:scrollless/features/punishment/services/punishment_reminder_bridge.dart';
import 'package:scrollless/features/reminder/services/limit_evaluator.dart';
import 'package:scrollless/features/reminder/services/notification_settings_opener.dart';
import 'package:scrollless/features/reminder/services/reminder_history_store.dart';
import 'package:scrollless/features/reminder/services/reminder_outcome_recorder.dart';

// Provider penyimpanan riwayat pengingat yang bisa diganti saat menjalankan pengujian atau simulasi demo.
final reminderHistoryStoreProvider = FutureProvider<ReminderHistoryStore>(
  (ref) => ReminderHistoryStore.open(),
);

// Daftar riwayat pengingat yang sudah diurutkan dari waktu paling baru, dan bisa dimuat ulang lewat ref.invalidate.
final historyListProvider = FutureProvider<List<ReminderRecord>>((ref) async {
  final store = await ref.watch(reminderHistoryStoreProvider.future);
  return store.listDesc();
});

// Menyimpan waktu pemeriksaan latar belakang terakhir yang dicatat oleh dispatcher, atau bernilai null kalau belum pernah berjalan.
final lastCheckedProvider = FutureProvider<DateTime?>((ref) async {
  final meta = await Hive.openBox(reminderMetaBoxName);
  final iso = meta.get(lastCheckedKey) as String?;
  return iso == null ? null : DateTime.tryParse(iso);
});

// Controller ini memegang status izin notifikasi sekaligus aksi untuk memintanya,
// menggunakan pola yang sama seperti UsagePermissionController di modul tracking.
class NotificationPermissionController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() {
    return NotificationService.instance.areNotificationsEnabled();
  }

  Future<void> request() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      NotificationService.instance.requestPermission,
    );
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      NotificationService.instance.areNotificationsEnabled,
    );
  }
}

final notificationPermissionProvider =
    AsyncNotifierProvider<NotificationPermissionController, bool>(
      NotificationPermissionController.new,
    );

// Dipakai oleh pemanggil dialog batas waktu untuk mencatat pilihan yang ditekan pengguna.
final reminderOutcomeRecorderProvider = Provider<ReminderOutcomeRecorder>(
  (ref) => ReminderOutcomeRecorder(
    onRecorded: (record) async {
      await handleRecordedReminderOutcome(record);
      ref.invalidate(historyListProvider);
    },
  ),
);

// Membuka halaman pengaturan notifikasi milik aplikasi ketika izin sempat ditolak oleh pengguna.
final notificationSettingsOpenerProvider = Provider<NotificationSettingsOpener>(
  (ref) => const AppSettingsNotificationOpener(),
);

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/services/notification_service.dart';
import 'package:scrollless/features/punishment/services/punishment_reminder_bridge.dart';
import 'package:scrollless/features/reminder/services/limit_evaluator.dart';
import 'package:scrollless/features/reminder/services/notification_settings_opener.dart';
import 'package:scrollless/features/reminder/services/reminder_history_store.dart';
import 'package:scrollless/features/reminder/services/reminder_outcome_recorder.dart';

/// Store history (bisa di-override di test/demo).
final reminderHistoryStoreProvider = FutureProvider<ReminderHistoryStore>(
  (ref) => ReminderHistoryStore.open(),
);

/// History terurut terbaru-dulu. Refresh via `ref.invalidate`.
final historyListProvider = FutureProvider<List<ReminderRecord>>((ref) async {
  final store = await ref.watch(reminderHistoryStoreProvider.future);
  return store.listDesc();
});

/// Waktu evaluasi terakhir yang dicatat dispatcher (null = belum pernah).
final lastCheckedProvider = FutureProvider<DateTime?>((ref) async {
  final meta = await Hive.openBox(reminderMetaBoxName);
  final iso = meta.get(lastCheckedKey) as String?;
  return iso == null ? null : DateTime.tryParse(iso);
});

/// Status izin notifikasi + aksi minta izin. Cerminan
/// UsagePermissionController milik tracking (pola yang sama).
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

/// Dipakai pemanggil dialog over-limit untuk mencatat pilihan pengguna.
final reminderOutcomeRecorderProvider = Provider<ReminderOutcomeRecorder>(
  (ref) => ReminderOutcomeRecorder(
    onRecorded: (record) async {
      await handleRecordedReminderOutcome(record);
      ref.invalidate(historyListProvider);
    },
  ),
);

/// Membuka Notification Settings aplikasi saat izin ditolak.
final notificationSettingsOpenerProvider = Provider<NotificationSettingsOpener>(
  (ref) => const AppSettingsNotificationOpener(),
);

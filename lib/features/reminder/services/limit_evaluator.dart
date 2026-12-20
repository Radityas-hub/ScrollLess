import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
import 'package:scrollless/core/services/notification_service.dart';
import 'package:scrollless/features/reminder/services/reminder_history_store.dart';

// Nama box dan kunci metadata pengingat untuk menyimpan waktu pemeriksaan terakhir sebagai teks tanggal ISO.
const reminderMetaBoxName = 'reminder_meta';
const lastCheckedKey = 'lastCheckedIso';

// Satu kandidat pengingat untuk aplikasi yang durasi pemakaiannya sudah terbukti melewati batas harian.
class PendingReminder {
  const PendingReminder({
    required this.packageName,
    required this.appName,
    required this.usageMinutes,
    required this.limitMinutes,
  });

  final String packageName;
  final String appName;
  final int usageMinutes;
  final int limitMinutes;
}

// Fungsi murni ini menyaring aturan aplikasi yang durasi pemakaiannya sudah benar-benar melewati batas harian.
// Aturan yang sedang dimatikan atau belum memiliki data pemakaian kita lewati, dan durasi yang tepat sama dengan batas belum dihitung melanggar.
List<PendingReminder> findOverLimits({
  required List<LimitRule> rules,
  required List<UsageSnapshot> usage,
}) {
  final usageByPackage = <String, UsageSnapshot>{
    for (final snapshot in usage) snapshot.packageName: snapshot,
  };
  final pending = <PendingReminder>[];
  for (final rule in rules) {
    if (!rule.enabled) continue;
    final snapshot = usageByPackage[rule.packageName];
    if (snapshot == null) continue;
    final usedMinutes = snapshot.foregroundDuration.inMinutes;
    if (usedMinutes > rule.dailyLimitMinutes) {
      pending.add(
        PendingReminder(
          packageName: rule.packageName,
          appName: rule.appName,
          usageMinutes: usedMinutes,
          limitMinutes: rule.dailyLimitMinutes,
        ),
      );
    }
  }
  return pending;
}

// Bentuk fungsi pengirim notifikasi yang disamakan persis dengan NotificationService.showLimitExceeded supaya bisa langsung dijadikan bawaan.
typedef NotifyLimitExceeded = Future<void> Function({
  required int id,
  required String appName,
  required int usageMinutes,
  required int limitMinutes,
});

// Menjalankan satu putaran pemeriksaan batas harian di latar belakang.
// Kita mencatat riwayat terlebih dahulu sebelum mengirim notifikasi supaya aman kalau dijalankan ulang,
// lalu mengulang pengingat hanya pada kelipatan batas harian dalam satu hari.
// Kalau izin notifikasi sedang dimatikan atau plugin gagal dibaca, kita tidak mencatat pengingat baru
// supaya tidak menghalangi pengiriman saat izin dinyalakan lagi pada hari yang sama.
Future<void> runBackgroundLimitCheck({
  required UsageRepository usageRepository,
  required LimitRuleRepository limitRuleRepository,
  required ReminderHistoryStore history,
  required DateTime now,
  NotifyLimitExceeded? notify,
  ReminderOutcome outcome = ReminderOutcome.shown,
  bool notificationsEnabled = true,
}) async {
  final rules = await limitRuleRepository.getAll();
  if (rules.isEmpty) return;

  if (!notificationsEnabled) {
    // Kita tetap mencatat bahwa pemeriksaan sudah berjalan, tetapi tanpa membuat catatan pengingat baru.
    final meta = await Hive.openBox(reminderMetaBoxName);
    await meta.put(lastCheckedKey, now.toIso8601String());
    return;
  }

  final startOfDay = DateTime(now.year, now.month, now.day);
  late final List<UsageSnapshot> snapshots;
  try {
    snapshots = await usageRepository.getUsage(start: startOfDay, end: now);
  } catch (_) {
    return;
  }

  final sendNotification =
      notify ?? NotificationService.instance.showLimitExceeded;
  for (final pending in findOverLimits(rules: rules, usage: snapshots)) {
    // Notifikasi dikirim ulang hanya setiap kali kelipatan batas harian tercapai, misalnya pada batas tiga puluh menit,
    // level pertama muncul setelah tiga puluh menit, level kedua di enam puluh menit, dan level ketiga di sembilan puluh menit.
    final level = pending.limitMinutes <= 0
        ? 1
        : pending.usageMinutes ~/ pending.limitMinutes;
    final lastLevel = history.latestLevelForDate(
      packageName: pending.packageName,
      date: now,
    );
    if (level <= lastLevel) continue;

    final id = ReminderRecord.idForLevel(
      packageName: pending.packageName,
      date: now,
      level: level,
    );

    await history.save(
      ReminderRecord(
        id: id,
        packageName: pending.packageName,
        notifiedAt: now,
        usageMinutes: pending.usageMinutes,
        limitMinutes: pending.limitMinutes,
        outcome: outcome,
      ),
    );
    try {
      // Setiap level memakai ID notifikasi berbeda sambil tetap dijaga catatan di atas supaya tidak mengirim ulang.
      await sendNotification(
        id: id.hashCode & 0x7fffffff,
        appName: pending.appName,
        usageMinutes: pending.usageMinutes,
        limitMinutes: pending.limitMinutes,
      );
    } catch (_) {
      // Catatan sudah tersimpan lebih dulu, jadi percobaan ulang berikutnya tidak akan memicu spam notifikasi.
    }
  }

  final meta = await Hive.openBox(reminderMetaBoxName);
  await meta.put(lastCheckedKey, now.toIso8601String());
}

import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/limit_rule.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/usage_snapshot.dart';
import 'package:scrollless/core/repositories/limit_rule_repository.dart';
import 'package:scrollless/core/repositories/usage_repository.dart';
import 'package:scrollless/core/services/notification_service.dart';
import 'package:scrollless/features/reminder/services/reminder_history_store.dart';

/// Nama Box + key metadata reminder (lastChecked). Box untyped:
/// hanya String ISO-8601, tanpa adapter.
const reminderMetaBoxName = 'reminder_meta';
const lastCheckedKey = 'lastCheckedIso';

/// Satu kandidat pengingat: rule yang terbukti terlampaui.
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

/// Fungsi murni: saring rule yang usage-nya MELEBIHI limit.
///
/// - Rule `enabled=false` dilewati.
/// - Package tanpa snapshot dilewati.
/// - Tepat sama dengan limit (`==`) bukan pelanggaran (strict `>`).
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

/// Signature sama persis dengan `NotificationService.showLimitExceeded`
/// agar tear-off-nya bisa jadi default.
typedef NotifyLimitExceeded = Future<void> Function({
  required int id,
  required String appName,
  required int usageMinutes,
  required int limitMinutes,
});

/// Satu putaran background check.
///
/// - Baca via interface repository (komposisi concrete ada di dispatcher).
/// - Record-before-notify: catat dulu ke store, BARU notify → aman di-run ulang.
/// - Notif diulang setiap kelipatan limit tercapai (limit, 2x, 3x, ...) dalam
///   satu hari; level tertinggi yang sudah dikirim dibaca dari history.
/// - Kegagalan baca usage (mis. plugin tak tersedia di background isolate)
///   = skip diam-diam, bukan error.
/// - Bila izin notifikasi sedang mati, jangan catat reminder: pengguna tidak
///   melihat apa pun, dan record akan menghalangi pengiriman saat izin
///   dinyalakan kembali di hari yang sama.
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
    // Tetap tandai pengecekan berjalan, tapi tanpa record "shown".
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
    // Notif lagi setiap kelipatan limit tercapai: limit, 2x, 3x, dst.
    // Contoh limit 30: level 1 saat >30, level 2 saat 60, level 3 saat 90.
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
      // ID notifikasi berbeda per level; pengaman ganda anti-notif-berulang
      // tetap dijamin record di atas.
      await sendNotification(
        id: id.hashCode & 0x7fffffff,
        appName: pending.appName,
        usageMinutes: pending.usageMinutes,
        limitMinutes: pending.limitMinutes,
      );
    } catch (_) {
      // Record sudah tersimpan → retry tidak akan spam.
    }
  }

  final meta = await Hive.openBox(reminderMetaBoxName);
  await meta.put(lastCheckedKey, now.toIso8601String());
}

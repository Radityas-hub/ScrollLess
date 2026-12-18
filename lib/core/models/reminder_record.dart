import 'package:hive_ce/hive.dart';

part 'reminder_record.g.dart';

/// Outcome dialog reminder.
@HiveType(typeId: 3)
enum ReminderOutcome {
  @HiveField(0)
  shown,

  @HiveField(1)
  takenBreak,

  @HiveField(2)
  continued,

  /// Khusus simulasi DEMO_MODE. BUKAN pelanggaran nyata (Bab 9.1).
  @HiveField(3)
  demoSimulated,
}

/// Satu kejadian notifikasi reminder yang terkirim (owned modul reminder).
///
/// Beda dari `Violation`: ini BUKAN pelanggaran berpoin, hanya catatan
/// "pengguna sudah diingatkan pada ...". Penalty tetap milik alur punishment.
@HiveType(typeId: 2)
class ReminderRecord {
  const ReminderRecord({
    required this.id,
    required this.packageName,
    required this.notifiedAt,
    required this.usageMinutes,
    required this.limitMinutes,
    this.outcome = ReminderOutcome.shown,
  });

  /// ID deterministik agar pengiriman idempotent: `{packageName}:{yyyy-MM-dd}`.
  static String idFor({required String packageName, required DateTime date}) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$packageName:$y-$m-$d';
  }

  /// ID untuk kelipatan limit ke-[level] pada hari tersebut.
  ///
  /// Level 1 memakai [idFor] agar record lama tetap kompatibel; level
  /// berikutnya memakai `{packageName}:{yyyy-MM-dd}:{level}`.
  static String idForLevel({
    required String packageName,
    required DateTime date,
    required int level,
  }) {
    final base = idFor(packageName: packageName, date: date);
    return level <= 1 ? base : '$base:$level';
  }

  /// Kebalikan [idForLevel]: 1 untuk ID dasar, level untuk ID ber-suffix,
  /// dan 0 bila ID bukan milik package + tanggal tersebut.
  static int levelFromId({
    required String id,
    required String packageName,
    required DateTime date,
  }) {
    final base = idFor(packageName: packageName, date: date);
    if (id == base) return 1;
    final prefix = '$base:';
    if (!id.startsWith(prefix)) return 0;
    final parsed = int.tryParse(id.substring(prefix.length));
    return (parsed == null || parsed < 2) ? 0 : parsed;
  }

  /// Salinan dengan outcome baru (dipakai saat pengguna memilih tombol dialog).
  ReminderRecord copyWith({ReminderOutcome? outcome}) {
    return ReminderRecord(
      id: id,
      packageName: packageName,
      notifiedAt: notifiedAt,
      usageMinutes: usageMinutes,
      limitMinutes: limitMinutes,
      outcome: outcome ?? this.outcome,
    );
  }

  @HiveField(0)
  final String id;

  @HiveField(1)
  final String packageName;

  @HiveField(2)
  final DateTime notifiedAt;

  @HiveField(3)
  final int usageMinutes;

  @HiveField(4)
  final int limitMinutes;

  @HiveField(5)
  final ReminderOutcome outcome;
}

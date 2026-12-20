import 'package:hive_ce/hive.dart';

part 'reminder_record.g.dart';

// Pilihan hasil tanggapan pengguna saat dialog pengingat muncul di layar.
@HiveType(typeId: 3)
enum ReminderOutcome {
  @HiveField(0)
  shown,

  @HiveField(1)
  takenBreak,

  @HiveField(2)
  continued,

  // Nilai ini khusus dipakai untuk simulasi mode demo, jadi bukan pelanggaran yang sebenarnya.
  @HiveField(3)
  demoSimulated,
}

// Model ini mencatat setiap pengingat yang pernah dikirim oleh modul reminder.
// Berbeda dari Violation, catatan ini bukan pelanggaran berpoin melainkan sekadar bukti bahwa
// pengguna sudah diingatkan pada waktu tertentu, sedangkan pemberian poin tetap diurus modul punishment.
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

  // Kita buat ID yang konsisten berdasarkan nama paket dan tanggal supaya pengingat yang sama tidak tercatat dua kali.
  static String idFor({required String packageName, required DateTime date}) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$packageName:$y-$m-$d';
  }

  // Untuk pengingat kelipatan batas harian pada hari yang sama, level pertama tetap memakai format dasar
  // supaya data lama tetap terbaca, sedangkan level berikutnya diberi tambahan angka level di belakangnya.
  static String idForLevel({
    required String packageName,
    required DateTime date,
    required int level,
  }) {
    final base = idFor(packageName: packageName, date: date);
    return level <= 1 ? base : '$base:$level';
  }

  // Kebalikan dari idForLevel untuk membaca angka level dari sebuah ID catatan.
  // Hasilnya satu untuk format dasar, angka level untuk format bertingkat, atau nol kalau tidak cocok.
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

  // Membuat salinan catatan dengan status tanggapan baru setelah pengguna menekan tombol pada dialog.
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

import 'package:scrollless/core/models/reminder_record.dart';

/// Mencari reminder hari ini yang sudah terkirim tetapi belum dipilih
/// pengguna (`outcome` masih `shown`).
///
/// `records` diharapkan terurut terbaru-dulu (lihat `listDesc`). Hanya record
/// terbaru per aplikasi hari ini yang dipertimbangkan, sehingga record
/// milestone lama yang sudah digantikan record lebih baru tidak memunculkan
/// dialog basi. Record aplikasi lain menyusul pada resume berikutnya.
ReminderRecord? pendingOutcomeRecord({
  required List<ReminderRecord> records,
  required DateTime now,
}) {
  final seenPackages = <String>{};
  for (final record in records) {
    if (!_isSameDay(record.notifiedAt, now)) continue;
    if (!seenPackages.add(record.packageName)) continue;
    if (record.outcome != ReminderOutcome.shown) continue;
    return record;
  }
  return null;
}

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

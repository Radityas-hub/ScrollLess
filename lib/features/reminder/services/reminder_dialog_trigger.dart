import 'package:scrollless/core/models/reminder_record.dart';

/// Mencari reminder hari ini yang sudah terkirim tetapi belum dipilih
/// pengguna (`outcome` masih `shown`).
///
/// `records` diharapkan terurut terbaru-dulu (lihat `listDesc`). Dialog hanya
/// ditampilkan untuk satu record; record lain menyusul pada resume berikutnya.
ReminderRecord? pendingOutcomeRecord({
  required List<ReminderRecord> records,
  required DateTime now,
}) {
  for (final record in records) {
    if (record.outcome != ReminderOutcome.shown) continue;
    final todayId = ReminderRecord.idFor(
      packageName: record.packageName,
      date: now,
    );
    if (record.id != todayId) continue;
    return record;
  }
  return null;
}

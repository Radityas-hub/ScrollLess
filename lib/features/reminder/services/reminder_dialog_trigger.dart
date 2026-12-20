import 'package:scrollless/core/models/reminder_record.dart';

// Mencari catatan pengingat hari ini yang sudah dikirim tetapi belum mendapat pilihan dari pengguna.
// Daftar catatan diharapkan sudah terurut dari yang terbaru dan kita hanya memeriksa catatan paling baru
// untuk setiap aplikasi supaya catatan lama yang sudah tergantikan tidak memunculkan dialog yang sudah lewat.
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

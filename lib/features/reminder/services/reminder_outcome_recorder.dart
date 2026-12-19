import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/features/reminder/services/reminder_history_store.dart';

/// Mencatat pilihan pengguna pada dialog over-limit
/// (`takenBreak` / `continued`) ke history reminder.
///
/// Ini BUKAN pelanggaran berpoin. Penalty dan streak milik modul punishment
/// (lihat `docs/architecture.md`), jadi tidak ada yang ditulis ke `Violation`
/// di sini.
class ReminderOutcomeRecorder {
  const ReminderOutcomeRecorder();

  /// false bila record yang dituju tidak ditemukan.
  ///
  /// Bila [recordId] diberikan, record itulah yang diubah (dipakai dialog
  /// untuk reminder milestone mana pun). Tanpa [recordId], fallback ke ID
  /// tanggal level 1 untuk pemanggil lama.
  Future<bool> record({
    String? recordId,
    required String packageName,
    required ReminderOutcome outcome,
    DateTime? now,
  }) async {
    final history = await ReminderHistoryStore.open();
    if (recordId != null) {
      return history.updateOutcome(recordId, outcome);
    }
    return history.updateOutcomeForDate(
      packageName: packageName,
      date: now ?? DateTime.now(),
      outcome: outcome,
    );
  }
}

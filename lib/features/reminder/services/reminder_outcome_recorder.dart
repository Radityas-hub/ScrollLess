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

  /// false bila reminder hari itu belum pernah tercatat.
  Future<bool> record({
    required String packageName,
    required ReminderOutcome outcome,
    DateTime? now,
  }) async {
    final history = await ReminderHistoryStore.open();
    return history.updateOutcomeForDate(
      packageName: packageName,
      date: now ?? DateTime.now(),
      outcome: outcome,
    );
  }
}

import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/features/reminder/services/reminder_history_store.dart';

typedef ReminderOutcomeHook = Future<void> Function(ReminderRecord updated);

/// Mencatat pilihan pengguna pada dialog over-limit
/// (`takenBreak` / `continued`) ke history reminder.
///
/// Bila [onRecorded] diberikan, hasil record yang diperbarui diteruskan ke
/// modul lain (mis. pencatatan penalty Dev 3 saat `continued`) tanpa
/// mencampur penyimpanan `Violation` secara langsung di sini.
class ReminderOutcomeRecorder {
  const ReminderOutcomeRecorder({this.onRecorded});

  final ReminderOutcomeHook? onRecorded;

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
    final targetId =
        recordId ??
        ReminderRecord.idFor(
          packageName: packageName,
          date: now ?? DateTime.now(),
        );
    final updated = await history.updateOutcome(targetId, outcome);
    if (!updated) return false;

    final hook = onRecorded;
    if (hook != null) {
      final saved = history.getById(targetId);
      if (saved != null) {
        await hook(saved);
      }
    }
    return true;
  }
}

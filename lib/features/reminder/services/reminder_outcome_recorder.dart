import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/features/reminder/services/reminder_history_store.dart';

typedef ReminderOutcomeHook = Future<void> Function(ReminderRecord updated);

// Mencatat pilihan pengguna pada dialog batas waktu, baik Take a Break maupun Continue Anyway, ke riwayat pengingat.
// Kalau callback onRecorded diberikan, catatan yang sudah diperbarui diteruskan ke modul lain,
// misalnya pencatatan penalti saat pengguna memilih lanjut, tanpa mencampur penyimpanan Violation langsung di sini.
class ReminderOutcomeRecorder {
  const ReminderOutcomeRecorder({this.onRecorded});

  final ReminderOutcomeHook? onRecorded;

  // Mengembalikan false kalau catatan yang dicari tidak ada.
  // Apabila recordId disertakan, catatan itulah yang diubah; kalau tidak, kita kembali ke format ID level pertama untuk pemanggil lama.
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

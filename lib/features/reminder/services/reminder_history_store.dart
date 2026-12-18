import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/reminder_record.dart';

/// Penyimpanan history pengingat (Box `reminder_history`).
///
/// Ditulis SEBELUM notifikasi dikirim (record-before-notify) agar
/// background check Android aman di-run ulang.
class ReminderHistoryStore {
  ReminderHistoryStore(this._box);

  final Box<ReminderRecord> _box;

  static Future<ReminderHistoryStore> open() async {
    final box = await Hive.openBox<ReminderRecord>('reminder_history');
    return ReminderHistoryStore(box);
  }

  /// Idempotent: id sama = overwrite, tidak duplikat.
  Future<void> save(ReminderRecord record) => _box.put(record.id, record);

  /// Terurut notifiedAt desc (terbaru dulu).
  List<ReminderRecord> listDesc() {
    final records = _box.values.toList()
      ..sort((a, b) => b.notifiedAt.compareTo(a.notifiedAt));
    return records;
  }

  /// null bila belum pernah dikirim (dipakai guard idempotent R2).
  ReminderRecord? getById(String id) => _box.get(id);

  /// Level kelipatan limit tertinggi yang sudah dicatat untuk package pada
  /// tanggal tersebut (0 bila belum ada). Record lama tanpa suffix = level 1.
  int latestLevelForDate({
    required String packageName,
    required DateTime date,
  }) {
    var latest = 0;
    for (final record in _box.values) {
      final level = ReminderRecord.levelFromId(
        id: record.id,
        packageName: packageName,
        date: date,
      );
      if (level > latest) latest = level;
    }
    return latest;
  }

  /// Ubah outcome record yang sudah ada. false bila record tidak ditemukan,
  /// sehingga pilihan dialog tidak pernah membuat record baru.
  Future<bool> updateOutcome(String id, ReminderOutcome outcome) async {
    final existing = _box.get(id);
    if (existing == null) return false;
    await _box.put(id, existing.copyWith(outcome: outcome));
    return true;
  }

  /// Fallback berbasis package + tanggal (level 1) untuk pemanggil lama.
  /// Dialog kini memakai [updateOutcome] dengan id record yang ditampilkan.
  Future<bool> updateOutcomeForDate({
    required String packageName,
    required DateTime date,
    required ReminderOutcome outcome,
  }) {
    return updateOutcome(
      ReminderRecord.idFor(packageName: packageName, date: date),
      outcome,
    );
  }

  /// Untuk testing/dev reset. Jangan dipakai di jalur produksi.
  Future<void> clear() => _box.clear();
}

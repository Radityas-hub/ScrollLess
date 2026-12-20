import 'package:hive_ce/hive.dart';
import 'package:scrollless/core/models/reminder_record.dart';

// Penyimpanan lokal riwayat pengingat pada box reminder_history.
// Catatan selalu kita tulis sebelum notifikasi dikirim supaya pemeriksaan latar belakang Android aman kalau dijalankan ulang.
class ReminderHistoryStore {
  ReminderHistoryStore(this._box);

  final Box<ReminderRecord> _box;

  static Future<ReminderHistoryStore> open() async {
    final box = await Hive.openBox<ReminderRecord>('reminder_history');
    return ReminderHistoryStore(box);
  }

  // Menyimpan catatan berdasarkan ID sehingga ID yang sama akan menimpa catatan lama tanpa membuat duplikat.
  Future<void> save(ReminderRecord record) => _box.put(record.id, record);

  // Mengembalikan seluruh riwayat dengan urutan dari waktu notifikasi terbaru ke paling lama.
  List<ReminderRecord> listDesc() {
    final records = _box.values.toList()
      ..sort((a, b) => b.notifiedAt.compareTo(a.notifiedAt));
    return records;
  }

  // Mengembalikan null kalau pengingat dengan ID tersebut belum pernah dikirim sebelumnya.
  ReminderRecord? getById(String id) => _box.get(id);

  // Mencari level kelipatan batas tertinggi yang sudah tercatat untuk sebuah aplikasi pada tanggal tertentu,
  // atau nol kalau belum ada sama sekali; format lama tanpa tambahan level dianggap level satu.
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

  // Memperbarui tanggapan pada catatan yang sudah ada, dan mengembalikan false kalau tidak ketemu
  // supaya pilihan dari dialog tidak pernah menciptakan catatan baru secara tidak sengaja.
  Future<bool> updateOutcome(String id, ReminderOutcome outcome) async {
    final existing = _box.get(id);
    if (existing == null) return false;
    await _box.put(id, existing.copyWith(outcome: outcome));
    return true;
  }

  // Cadangan untuk pemanggil lama berdasarkan nama paket dan tanggal level pertama,
  // sedangkan dialog sekarang langsung memakai updateOutcome dengan ID catatan yang tampil.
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

  // Khusus dipakai untuk mengosongkan data saat pengujian atau pengembangan, jangan dipakai pada alur produksi.
  Future<void> clear() => _box.clear();
}

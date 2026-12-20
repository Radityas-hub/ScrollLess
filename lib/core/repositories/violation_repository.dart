import 'package:scrollless/core/models/violation.dart';

// Kontrak penyimpanan pelanggaran berpoin yang dipakai bersama antar modul.
// Setiap implementasi harus memastikan ID pelanggaran yang sama tidak disimpan ganda dan
// daftarnya selalu dikembalikan dari waktu kejadian paling baru ke paling lama.
abstract interface class ViolationRepository {
  Future<List<Violation>> getAll();

  Future<Violation?> getById(String id);

  Future<void> save(Violation violation);

  Future<void> clear();
}

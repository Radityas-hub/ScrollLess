import 'package:scrollless/core/models/violation.dart';

/// Kontrak penyimpanan pelanggaran berpoin (penalty) lintas feature.
///
/// Implementasi wajib idempotent terhadap [Violation.id] dan mengembalikan
/// daftar terurut terbaru lebih dulu (`occurredAt` descending).
abstract interface class ViolationRepository {
  Future<List<Violation>> getAll();

  Future<Violation?> getById(String id);

  Future<void> save(Violation violation);

  Future<void> clear();
}

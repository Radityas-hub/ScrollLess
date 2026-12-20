import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/repositories/violation_repository.dart';

// Aturan pemberian poin penalti yang adil dan aman terhadap pencatatan ganda.
// Pelanggaran pertama hanya berupa pengingat biasa, sedangkan tambahan sepuluh poin baru dicatat
// ketika pengguna secara sadar memilih Continue Anyway atau ketika pelanggaran lanjutan tercatat dengan ID yang sama.
class PenaltyService {
  const PenaltyService(this._repository);

  static const pointsPerViolation = 10;

  final ViolationRepository _repository;

  // Kita bentuk ID yang konsisten supaya satu catatan pengingat tidak pernah memicu penambahan poin dua kali.
  static String violationIdForRecord(String recordId) => 'penalty:$recordId';

  static int totalPoints(Iterable<Violation> violations) {
    var sum = 0;
    for (final violation in violations) {
      sum += violation.penaltyPoints;
    }
    return sum;
  }

  static List<Violation> forDate(
    Iterable<Violation> violations,
    DateTime date,
  ) {
    return violations
        .where(
          (v) =>
              v.occurredAt.year == date.year &&
              v.occurredAt.month == date.month &&
              v.occurredAt.day == date.day,
        )
        .toList(growable: false);
  }

  // Mencatat pelanggaran berdasarkan pilihan pengguna pada dialog atau overlay pengingat.
  // Fungsi ini mengembalikan Violation baru apabila poin benar-benar ditambahkan, atau null kalau
  // pilihannya bukan Continue Anyway maupun catatan tersebut sudah pernah diproses sebelumnya.
  Future<Violation?> recordFromReminderOutcome({
    required String recordId,
    required String packageName,
    required ReminderOutcome outcome,
    int usageMinutes = 0,
    int limitMinutes = 0,
    DateTime? occurredAt,
  }) async {
    if (outcome != ReminderOutcome.continued) return null;

    final id = violationIdForRecord(recordId);
    final existing = await _repository.getById(id);
    if (existing != null) return null;

    final overLimit = usageMinutes > limitMinutes
        ? usageMinutes - limitMinutes
        : 0;
    final violation = Violation(
      id: id,
      packageName: packageName,
      occurredAt: occurredAt ?? DateTime.now(),
      overLimitMinutes: overLimit,
      penaltyPoints: pointsPerViolation,
    );
    await _repository.save(violation);
    return violation;
  }

  // Mencatat pelanggaran terkonfirmasi secara langsung, misalnya dari skenario simulasi demo atau aturan lanjutan.
  // Pencatatan tetap aman dari duplikasi berdasarkan ID pelanggaran yang diberikan.
  Future<Violation?> recordConfirmedViolation({
    required String id,
    required String packageName,
    required int overLimitMinutes,
    int penaltyPoints = pointsPerViolation,
    DateTime? occurredAt,
  }) async {
    if (penaltyPoints <= 0) return null;
    final existing = await _repository.getById(id);
    if (existing != null) return null;

    final violation = Violation(
      id: id,
      packageName: packageName,
      occurredAt: occurredAt ?? DateTime.now(),
      overLimitMinutes: overLimitMinutes < 0 ? 0 : overLimitMinutes,
      penaltyPoints: penaltyPoints,
    );
    await _repository.save(violation);
    return violation;
  }
}

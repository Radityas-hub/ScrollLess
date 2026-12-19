import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/models/violation.dart';
import 'package:scrollless/core/repositories/violation_repository.dart';

/// Aturan pemberian penalty points yang adil dan idempotent.
///
/// Pelanggaran pertama hanya berupa reminder. Penalty (+10 poin) baru dicatat
/// ketika pengguna secara sadar memilih `Continue Anyway` ([ReminderOutcome.continued])
/// atau saat pelanggaran terkonfirmasi tercatat dengan ID deterministik.
class PenaltyService {
  const PenaltyService(this._repository);

  static const pointsPerViolation = 10;

  final ViolationRepository _repository;

  /// ID deterministik agar satu record reminder tidak pernah memicu penalty ganda.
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

  /// Mencatat violation dari hasil pilihan dialog/overlay reminder.
  ///
  /// Mengembalikan [Violation] baru bila penalty benar-benar ditambahkan,
  /// atau `null` bila outcome bukan `continued` atau violation untuk record
  /// tersebut sudah pernah dicatat sebelumnya.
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

  /// Mencatat pelanggaran terkonfirmasi secara langsung (mis. dari skenario demo
  /// atau aturan pelanggaran lanjutan). Tetap idempotent berdasarkan [id].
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

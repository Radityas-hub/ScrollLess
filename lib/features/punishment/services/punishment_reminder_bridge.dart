import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/repositories/violation_repository.dart';
import 'package:scrollless/features/punishment/services/hive_violation_repository.dart';
import 'package:scrollless/features/punishment/services/penalty_service.dart';

/// Jembatan antara hasil pilihan dialog/overlay reminder dengan pencatatan
/// penalty Dev 3.
///
/// Hanya mencatat [Violation] (+10 poin) saat outcome adalah
/// [ReminderOutcome.continued]. Pilihan `takenBreak` tidak pernah memicu
/// penalty. Idempotent berdasarkan `record.id`.
Future<void> handleRecordedReminderOutcome(
  ReminderRecord record, {
  ViolationRepository violationRepository = const HiveViolationRepository(),
  DateTime Function() clock = DateTime.now,
}) async {
  if (record.outcome != ReminderOutcome.continued) return;
  try {
    final service = PenaltyService(violationRepository);
    await service.recordFromReminderOutcome(
      recordId: record.id,
      packageName: record.packageName,
      outcome: record.outcome,
      usageMinutes: record.usageMinutes,
      limitMinutes: record.limitMinutes,
      occurredAt: clock(),
    );
  } catch (_) {
    // Hindari kegagalan pencatatan outcome reminder bila box violation belum siap.
  }
}

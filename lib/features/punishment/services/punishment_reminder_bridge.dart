import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/repositories/violation_repository.dart';
import 'package:scrollless/features/punishment/services/hive_violation_repository.dart';
import 'package:scrollless/features/punishment/services/penalty_service.dart';

// Penghubung antara hasil pilihan pengguna pada dialog pengingat dengan pencatatan poin di modul punishment.
// Fungsi ini hanya mencatat tambahan sepuluh poin saat pengguna memilih Continue Anyway;
// memilih Take a Break tidak pernah memberi penalti, dan hasilnya aman terhadap panggilan berulang.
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
    // Kalau box penyimpanan pelanggaran belum siap, kita tangani diam-diam supaya pencatatan pengingat tetap berjalan lancar.
  }
}
